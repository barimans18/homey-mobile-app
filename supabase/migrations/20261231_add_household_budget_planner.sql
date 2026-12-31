-- ==============================================================================
-- HOMEY: STAGE 2 MIGRATION - HOUSEHOLD BUDGET PLANNER ("BARIMAN x ANDHITA 2027")
-- Fitur:
--   1. Kalkulator Pendapatan Dinamis & Daily Safe-to-Spend (income_settings)
--   2. Sistem Pockets (Pot Budget) & Pemisahan Tunai vs. Cashless (pockets)
--   3. Itemized Budget Qty x Harga Satuan (budget_items)
--   4. Rutinitas Gajian / Auto-Checklist Money Routing (recurring_checklists)
--   5. Daftar Belanja Terpisah terhubung Pos Anak/Gamila (shopping_items)
--   6. Ekstensi kolom payment_method & pocket_id pada public.transactions
--
-- Standar Wajib (skills.md Bagian 6 & Supabase Postgres Best Practices):
--   - RLS aktif pada seluruh tabel baru
--   - Explicit Table Grants untuk authenticated & service_role
--   - RLS Policies ketat berbasis family_id via (select public.get_current_family_id())
--   - Indexing FK & Composite Period Index + Trigger updated_at
--   - Supabase Realtime Publication aktif pada seluruh tabel relevan
-- ==============================================================================

-- ==============================================================================
-- 1. TABEL: INCOME_SETTINGS
-- Parameter pendapatan bulanan per keluarga untuk kalkulasi Gaji THP,
-- Gaji Estimasi, Gaji Lebih, dan pembagi Daily Safe-to-Spend.
-- ==============================================================================
create table if not exists public.income_settings (
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families(id) on delete cascade,
    period_month date not null check (extract(day from period_month) = 1),
    hari_kerja_bulan_ini integer not null default 22
        check (hari_kerja_bulan_ini >= 0 and hari_kerja_bulan_ini <= 31),
    gaji_pokok numeric(14, 2) not null default 0 check (gaji_pokok >= 0),
    tunjangan_harian numeric(14, 2) not null default 0 check (tunjangan_harian >= 0),
    lembur numeric(14, 2) not null default 0 check (lembur >= 0),
    pemasukan_lain numeric(14, 2) not null default 0 check (pemasukan_lain >= 0),
    gaji_estimasi numeric(14, 2) not null default 0 check (gaji_estimasi >= 0),
    gaji_thp numeric(14, 2) generated always as (
        gaji_pokok + (hari_kerja_bulan_ini * tunjangan_harian) + lembur + pemasukan_lain
    ) stored,
    gaji_lebih numeric(14, 2) generated always as (
        (gaji_pokok + (hari_kerja_bulan_ini * tunjangan_harian) + lembur + pemasukan_lain) - gaji_estimasi
    ) stored,
    days_in_period integer not null default 30
        check (days_in_period >= 1 and days_in_period <= 31),
    notes text,
    updated_by uuid references public.profiles(id) on delete set null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint uq_income_settings_family_period unique (family_id, period_month)
);

create index if not exists idx_income_settings_family_period
    on public.income_settings (family_id, period_month desc);
create index if not exists idx_income_settings_updated_by
    on public.income_settings (updated_by);

-- ==============================================================================
-- 2. TABEL: POCKETS (POT BUDGET)
-- Pengelompokan pos anggaran ke dalam Pot (Dapur Pokok, Papah, Bensin, Bekel,
-- Pot Gamila, Langganan Bulanan, Tabungan Emas) dengan pemisahan cash/cashless.
-- ==============================================================================
create table if not exists public.pockets (
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families(id) on delete cascade,
    period_month date not null check (extract(day from period_month) = 1),
    name text not null,
    pocket_type text not null default 'regular'
        check (pocket_type in ('regular', 'kids', 'subscription', 'savings')),
    payment_method text not null default 'cash'
        check (payment_method in ('cash', 'cashless')),
    manual_budget_amount numeric(14, 2) not null default 0
        check (manual_budget_amount >= 0),
    is_fixed_expense boolean not null default true,
    icon_name text,
    sort_order integer not null default 0,
    notes text,
    created_by uuid references public.profiles(id) on delete set null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index if not exists idx_pockets_family_period
    on public.pockets (family_id, period_month desc, sort_order asc);
create index if not exists idx_pockets_family_payment_method
    on public.pockets (family_id, period_month, payment_method);
create index if not exists idx_pockets_created_by
    on public.pockets (created_by);

-- ==============================================================================
-- 3. EKSTENSI BACKWARD-COMPATIBLE: PUBLIC.TRANSACTIONS
-- Menambahkan penandaan metode bayar (cash/cashless) dan relasi opsional ke Pot.
-- ==============================================================================
alter table public.transactions
    add column if not exists payment_method text not null default 'cashless',
    add column if not exists pocket_id uuid references public.pockets(id) on delete set null;

do $$
begin
    if not exists (
        select 1
        from pg_constraint
        where conname = 'chk_transactions_payment_method'
          and conrelid = 'public.transactions'::regclass
    ) then
        alter table public.transactions
            add constraint chk_transactions_payment_method
            check (payment_method in ('cash', 'cashless'));
    end if;
end $$;

create index if not exists idx_transactions_pocket_id
    on public.transactions (pocket_id);
create index if not exists idx_transactions_family_payment_method
    on public.transactions (family_id, payment_method);

-- ==============================================================================
-- 4. TABEL: BUDGET_ITEMS (ITEMIZED BUDGET: QTY x HARGA SATUAN)
-- Sub-item rincian barang/langganan/tabungan di dalam sebuah Pot atau Transaksi.
-- Kolom family_id didenormalisasi agar RLS & Supabase Realtime stream langsung.
-- ==============================================================================
create table if not exists public.budget_items (
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families(id) on delete cascade,
    pocket_id uuid references public.pockets(id) on delete cascade,
    transaction_id uuid references public.transactions(id) on delete cascade,
    item_name text not null,
    qty numeric(10, 2) not null default 1 check (qty > 0),
    unit text,
    unit_price numeric(14, 2) not null default 0 check (unit_price >= 0),
    subtotal numeric(14, 2) generated always as (round(qty * unit_price, 2)) stored,
    payment_method text check (payment_method is null or payment_method in ('cash', 'cashless')),
    due_day integer check (due_day is null or (due_day >= 1 and due_day <= 31)),
    is_paid boolean not null default false,
    notes text,
    created_by uuid references public.profiles(id) on delete set null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint chk_budget_items_parent_required
        check (pocket_id is not null or transaction_id is not null)
);

create index if not exists idx_budget_items_family_id
    on public.budget_items (family_id);
create index if not exists idx_budget_items_pocket_id
    on public.budget_items (pocket_id);
create index if not exists idx_budget_items_transaction_id
    on public.budget_items (transaction_id);
create index if not exists idx_budget_items_created_by
    on public.budget_items (created_by);

-- ==============================================================================
-- 5. TABEL: RECURRING_CHECKLISTS (RUTINITAS GAJIAN / MONEY ROUTING)
-- Checklist transfer rutin antar rekening awal bulan (contoh: TF BTN ke BCA
-- untuk Internet, IPL + Air, Emas Pegadaian) tersinkronisasi real-time.
-- ==============================================================================
create table if not exists public.recurring_checklists (
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families(id) on delete cascade,
    period_month date not null check (extract(day from period_month) = 1),
    route_group text not null,
    source_account text not null,
    destination_account text not null,
    title text not null,
    amount numeric(14, 2) not null default 0 check (amount >= 0),
    payment_method text not null default 'cashless'
        check (payment_method in ('cash', 'cashless')),
    pocket_id uuid references public.pockets(id) on delete set null,
    is_completed boolean not null default false,
    completed_at timestamptz,
    completed_by uuid references public.profiles(id) on delete set null,
    sort_order integer not null default 0,
    notes text,
    created_by uuid references public.profiles(id) on delete set null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index if not exists idx_recurring_checklists_family_period
    on public.recurring_checklists (family_id, period_month desc, sort_order asc);
create index if not exists idx_recurring_checklists_pocket_id
    on public.recurring_checklists (pocket_id);
create index if not exists idx_recurring_checklists_completed_by
    on public.recurring_checklists (completed_by);
create index if not exists idx_recurring_checklists_created_by
    on public.recurring_checklists (created_by);

-- ==============================================================================
-- 6. TABEL: SHOPPING_ITEMS (DAFTAR BELANJA TERPISAH)
-- Terhubung dengan Pos Kebutuhan Anak (Gamila) via budget_item_id/pocket_id,
-- serta siap menampung bahan Meal Planner atau input belanja manual.
-- ==============================================================================
create table if not exists public.shopping_items (
    id uuid primary key default gen_random_uuid(),
    family_id uuid not null references public.families(id) on delete cascade,
    source_type text not null default 'manual'
        check (source_type in ('manual', 'kids_budget', 'pocket_budget', 'meal_plan')),
    pocket_id uuid references public.pockets(id) on delete set null,
    budget_item_id uuid references public.budget_items(id) on delete set null,
    item_name text not null,
    qty numeric(10, 2) not null default 1 check (qty > 0),
    unit text,
    estimated_unit_price numeric(14, 2) not null default 0
        check (estimated_unit_price >= 0),
    estimated_total numeric(14, 2) generated always as (round(qty * estimated_unit_price, 2)) stored,
    payment_method text not null default 'cash'
        check (payment_method in ('cash', 'cashless')),
    is_purchased boolean not null default false,
    purchased_at timestamptz,
    purchased_by uuid references public.profiles(id) on delete set null,
    notes text,
    created_by uuid references public.profiles(id) on delete set null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index if not exists idx_shopping_items_family_status
    on public.shopping_items (family_id, is_purchased, created_at desc);
create index if not exists idx_shopping_items_pocket_id
    on public.shopping_items (pocket_id);
create index if not exists idx_shopping_items_budget_item_id
    on public.shopping_items (budget_item_id);
create index if not exists idx_shopping_items_purchased_by
    on public.shopping_items (purchased_by);
create index if not exists idx_shopping_items_created_by
    on public.shopping_items (created_by);

-- ==============================================================================
-- 7. TRIGGER AUTO-UPDATE updated_at TIMESTAMP
-- Menggunakan ulang fungsi public.handle_updated_at() dari init_schema.
-- ==============================================================================
drop trigger if exists tr_income_settings_updated_at on public.income_settings;
create trigger tr_income_settings_updated_at
    before update on public.income_settings
    for each row execute function public.handle_updated_at();

drop trigger if exists tr_pockets_updated_at on public.pockets;
create trigger tr_pockets_updated_at
    before update on public.pockets
    for each row execute function public.handle_updated_at();

drop trigger if exists tr_budget_items_updated_at on public.budget_items;
create trigger tr_budget_items_updated_at
    before update on public.budget_items
    for each row execute function public.handle_updated_at();

drop trigger if exists tr_recurring_checklists_updated_at on public.recurring_checklists;
create trigger tr_recurring_checklists_updated_at
    before update on public.recurring_checklists
    for each row execute function public.handle_updated_at();

drop trigger if exists tr_shopping_items_updated_at on public.shopping_items;
create trigger tr_shopping_items_updated_at
    before update on public.shopping_items
    for each row execute function public.handle_updated_at();

-- ==============================================================================
-- 8. ROW LEVEL SECURITY (RLS) & EXPLICIT TABLE GRANTS (WAJIB skills.md Bag. 6)
-- ==============================================================================

-- A. Aktifkan RLS pada seluruh tabel baru
alter table public.income_settings enable row level security;
alter table public.pockets enable row level security;
alter table public.budget_items enable row level security;
alter table public.recurring_checklists enable row level security;
alter table public.shopping_items enable row level security;

-- B. Explicit Table Grants untuk authenticated & service_role
grant select, insert, update, delete on public.income_settings to authenticated, service_role;
grant select, insert, update, delete on public.pockets to authenticated, service_role;
grant select, insert, update, delete on public.budget_items to authenticated, service_role;
grant select, insert, update, delete on public.recurring_checklists to authenticated, service_role;
grant select, insert, update, delete on public.shopping_items to authenticated, service_role;

-- ------------------------------------------------------------------------------
-- RLS POLICIES: INCOME_SETTINGS
-- ------------------------------------------------------------------------------
drop policy if exists "Keluarga dapat membaca pengaturan pendapatan" on public.income_settings;
create policy "Keluarga dapat membaca pengaturan pendapatan"
    on public.income_settings
    for select
    to authenticated
    using (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menambahkan pengaturan pendapatan" on public.income_settings;
create policy "Keluarga dapat menambahkan pengaturan pendapatan"
    on public.income_settings
    for insert
    to authenticated
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat memperbarui pengaturan pendapatan" on public.income_settings;
create policy "Keluarga dapat memperbarui pengaturan pendapatan"
    on public.income_settings
    for update
    to authenticated
    using (family_id = (select public.get_current_family_id()))
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menghapus pengaturan pendapatan" on public.income_settings;
create policy "Keluarga dapat menghapus pengaturan pendapatan"
    on public.income_settings
    for delete
    to authenticated
    using (family_id = (select public.get_current_family_id()));

-- ------------------------------------------------------------------------------
-- RLS POLICIES: POCKETS
-- ------------------------------------------------------------------------------
drop policy if exists "Keluarga dapat membaca daftar pot anggaran" on public.pockets;
create policy "Keluarga dapat membaca daftar pot anggaran"
    on public.pockets
    for select
    to authenticated
    using (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat membuat pot anggaran baru" on public.pockets;
create policy "Keluarga dapat membuat pot anggaran baru"
    on public.pockets
    for insert
    to authenticated
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat memperbarui pot anggaran" on public.pockets;
create policy "Keluarga dapat memperbarui pot anggaran"
    on public.pockets
    for update
    to authenticated
    using (family_id = (select public.get_current_family_id()))
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menghapus pot anggaran" on public.pockets;
create policy "Keluarga dapat menghapus pot anggaran"
    on public.pockets
    for delete
    to authenticated
    using (family_id = (select public.get_current_family_id()));

-- ------------------------------------------------------------------------------
-- RLS POLICIES: BUDGET_ITEMS
-- ------------------------------------------------------------------------------
drop policy if exists "Keluarga dapat membaca rincian item anggaran" on public.budget_items;
create policy "Keluarga dapat membaca rincian item anggaran"
    on public.budget_items
    for select
    to authenticated
    using (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menambahkan rincian item anggaran" on public.budget_items;
create policy "Keluarga dapat menambahkan rincian item anggaran"
    on public.budget_items
    for insert
    to authenticated
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat memperbarui rincian item anggaran" on public.budget_items;
create policy "Keluarga dapat memperbarui rincian item anggaran"
    on public.budget_items
    for update
    to authenticated
    using (family_id = (select public.get_current_family_id()))
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menghapus rincian item anggaran" on public.budget_items;
create policy "Keluarga dapat menghapus rincian item anggaran"
    on public.budget_items
    for delete
    to authenticated
    using (family_id = (select public.get_current_family_id()));

-- ------------------------------------------------------------------------------
-- RLS POLICIES: RECURRING_CHECKLISTS
-- ------------------------------------------------------------------------------
drop policy if exists "Keluarga dapat membaca checklist rutinitas gajian" on public.recurring_checklists;
create policy "Keluarga dapat membaca checklist rutinitas gajian"
    on public.recurring_checklists
    for select
    to authenticated
    using (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menambahkan checklist rutinitas gajian" on public.recurring_checklists;
create policy "Keluarga dapat menambahkan checklist rutinitas gajian"
    on public.recurring_checklists
    for insert
    to authenticated
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat memperbarui checklist rutinitas gajian" on public.recurring_checklists;
create policy "Keluarga dapat memperbarui checklist rutinitas gajian"
    on public.recurring_checklists
    for update
    to authenticated
    using (family_id = (select public.get_current_family_id()))
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menghapus checklist rutinitas gajian" on public.recurring_checklists;
create policy "Keluarga dapat menghapus checklist rutinitas gajian"
    on public.recurring_checklists
    for delete
    to authenticated
    using (family_id = (select public.get_current_family_id()));

-- ------------------------------------------------------------------------------
-- RLS POLICIES: SHOPPING_ITEMS
-- ------------------------------------------------------------------------------
drop policy if exists "Keluarga dapat membaca daftar belanja" on public.shopping_items;
create policy "Keluarga dapat membaca daftar belanja"
    on public.shopping_items
    for select
    to authenticated
    using (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menambahkan item daftar belanja" on public.shopping_items;
create policy "Keluarga dapat menambahkan item daftar belanja"
    on public.shopping_items
    for insert
    to authenticated
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat memperbarui item daftar belanja" on public.shopping_items;
create policy "Keluarga dapat memperbarui item daftar belanja"
    on public.shopping_items
    for update
    to authenticated
    using (family_id = (select public.get_current_family_id()))
    with check (family_id = (select public.get_current_family_id()));

drop policy if exists "Keluarga dapat menghapus item daftar belanja" on public.shopping_items;
create policy "Keluarga dapat menghapus item daftar belanja"
    on public.shopping_items
    for delete
    to authenticated
    using (family_id = (select public.get_current_family_id()));

-- ==============================================================================
-- 9. SUPABASE REALTIME PUBLICATION
-- Mengaktifkan sinkronisasi real-time (< 2 detik) antara HP Suami & Istri
-- ==============================================================================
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
        if not exists (
            select 1
            from pg_publication_tables
            where pubname = 'supabase_realtime'
              and schemaname = 'public'
              and tablename = tbl
        ) then
            execute format('alter publication supabase_realtime add table public.%I', tbl);
        end if;
    end loop;
end $$;
