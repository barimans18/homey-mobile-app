-- ==============================================================================
-- HOMEY: MIGRATION - JOINT INCOME (SUAMI + ISTRI) & ANON PAIRING ACCESS
--
-- 1. Menambahkan kolom pendapatan Istri pada public.income_settings sehingga
--    gaji_thp & gaji_lebih otomatis menghitung Joint Income (Suami + Istri).
-- 2. Menambahkan GRANT & RLS Policy untuk role `anon` pada tabel-tabel
--    Budget Planner agar selaras dengan alur login Kode Keluarga + PIN 6 digit
--    di Homey (selain tetap mempertahankan policy ketat untuk `authenticated`).
-- ==============================================================================

-- ==============================================================================
-- 1. EKSTENSI JOINT INCOME PADA PUBLIC.INCOME_SETTINGS
-- ==============================================================================
alter table public.income_settings
    add column if not exists hari_kerja_istri integer not null default 22,
    add column if not exists gaji_pokok_istri numeric(14, 2) not null default 0,
    add column if not exists tunjangan_harian_istri numeric(14, 2) not null default 0,
    add column if not exists lembur_istri numeric(14, 2) not null default 0,
    add column if not exists gaji_estimasi_istri numeric(14, 2) not null default 0;

do $$
begin
    if not exists (
        select 1 from pg_constraint
        where conname = 'chk_income_hari_kerja_istri'
          and conrelid = 'public.income_settings'::regclass
    ) then
        alter table public.income_settings
            add constraint chk_income_hari_kerja_istri
            check (hari_kerja_istri >= 0 and hari_kerja_istri <= 31);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'chk_income_gaji_pokok_istri'
          and conrelid = 'public.income_settings'::regclass
    ) then
        alter table public.income_settings
            add constraint chk_income_gaji_pokok_istri
            check (gaji_pokok_istri >= 0);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'chk_income_tunjangan_harian_istri'
          and conrelid = 'public.income_settings'::regclass
    ) then
        alter table public.income_settings
            add constraint chk_income_tunjangan_harian_istri
            check (tunjangan_harian_istri >= 0);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'chk_income_lembur_istri'
          and conrelid = 'public.income_settings'::regclass
    ) then
        alter table public.income_settings
            add constraint chk_income_lembur_istri
            check (lembur_istri >= 0);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'chk_income_gaji_estimasi_istri'
          and conrelid = 'public.income_settings'::regclass
    ) then
        alter table public.income_settings
            add constraint chk_income_gaji_estimasi_istri
            check (gaji_estimasi_istri >= 0);
    end if;
end $$;

-- Perbarui generated columns agar menghitung Joint Income (Suami + Istri + Lainnya)
alter table public.income_settings
    drop column if exists gaji_thp_suami,
    drop column if exists gaji_thp_istri,
    drop column if exists gaji_thp,
    drop column if exists gaji_lebih;

alter table public.income_settings
    add column gaji_thp_suami numeric(14, 2) generated always as (
        gaji_pokok + (hari_kerja_bulan_ini * tunjangan_harian) + lembur
    ) stored,
    add column gaji_thp_istri numeric(14, 2) generated always as (
        gaji_pokok_istri + (hari_kerja_istri * tunjangan_harian_istri) + lembur_istri
    ) stored,
    add column gaji_thp numeric(14, 2) generated always as (
        gaji_pokok + (hari_kerja_bulan_ini * tunjangan_harian) + lembur
        + gaji_pokok_istri + (hari_kerja_istri * tunjangan_harian_istri) + lembur_istri
        + pemasukan_lain
    ) stored,
    add column gaji_lebih numeric(14, 2) generated always as (
        (
            gaji_pokok + (hari_kerja_bulan_ini * tunjangan_harian) + lembur
            + gaji_pokok_istri + (hari_kerja_istri * tunjangan_harian_istri) + lembur_istri
            + pemasukan_lain
        ) - (gaji_estimasi + gaji_estimasi_istri)
    ) stored;

-- ==============================================================================
-- 2. EXPLICIT TABLE GRANTS & RLS POLICY UNTUK MODE PAIRING KODE KELUARGA + PIN
-- Homey menggunakan login Kode Keluarga + PIN tanpa Supabase Email Auth,
-- sehingga klien beroperasi menggunakan role `anon`. Policy di bawah memvalidasi
-- bahwa family_id memang terdaftar di public.families, sambil mempertahankan
-- policy ketat berbasis get_current_family_id() untuk role `authenticated`.
-- ==============================================================================
grant select, insert, update, delete on public.income_settings to anon, authenticated, service_role;
grant select, insert, update, delete on public.pockets to anon, authenticated, service_role;
grant select, insert, update, delete on public.budget_items to anon, authenticated, service_role;
grant select, insert, update, delete on public.recurring_checklists to anon, authenticated, service_role;
grant select, insert, update, delete on public.shopping_items to anon, authenticated, service_role;
grant select, insert, update, delete on public.transactions to anon, authenticated, service_role;
grant select, insert, update on public.profiles to anon, authenticated, service_role;

-- Pastikan update nama / avatar / tanggal lahir profil di mode pairing PIN tersimpan ke DB
drop policy if exists "Anon pairing select profiles" on public.profiles;
create policy "Anon pairing select profiles"
    on public.profiles
    for select
    to anon
    using (family_id is null or exists (select 1 from public.families f where f.id = family_id));

drop policy if exists "Anon pairing insert profiles" on public.profiles;
create policy "Anon pairing insert profiles"
    on public.profiles
    for insert
    to anon
    with check (family_id is null or exists (select 1 from public.families f where f.id = family_id));

drop policy if exists "Anon pairing update profiles" on public.profiles;
create policy "Anon pairing update profiles"
    on public.profiles
    for update
    to anon
    using (family_id is null or exists (select 1 from public.families f where f.id = family_id))
    with check (family_id is null or exists (select 1 from public.families f where f.id = family_id));

do $$
declare
    tbl text;
begin
    foreach tbl in array array[
        'income_settings',
        'pockets',
        'budget_items',
        'recurring_checklists',
        'shopping_items'
    ]
    loop
        execute format('drop policy if exists "Anon pairing select %1$s" on public.%1$I', tbl);
        execute format(
            'create policy "Anon pairing select %1$s" on public.%1$I for select to anon using (exists (select 1 from public.families f where f.id = family_id))',
            tbl
        );

        execute format('drop policy if exists "Anon pairing insert %1$s" on public.%1$I', tbl);
        execute format(
            'create policy "Anon pairing insert %1$s" on public.%1$I for insert to anon with check (exists (select 1 from public.families f where f.id = family_id))',
            tbl
        );

        execute format('drop policy if exists "Anon pairing update %1$s" on public.%1$I', tbl);
        execute format(
            'create policy "Anon pairing update %1$s" on public.%1$I for update to anon using (exists (select 1 from public.families f where f.id = family_id)) with check (exists (select 1 from public.families f where f.id = family_id))',
            tbl
        );

        execute format('drop policy if exists "Anon pairing delete %1$s" on public.%1$I', tbl);
        execute format(
            'create policy "Anon pairing delete %1$s" on public.%1$I for delete to anon using (exists (select 1 from public.families f where f.id = family_id))',
            tbl
        );
    end loop;
end $$;
