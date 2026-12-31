# AI Developer Skills & Guidelines

Saat mengenerate kode Flutter dan SQL untuk proyek ini, Anda WAJIB mematuhi aturan berikut:

## 1. Arsitektur (Clean Architecture + Feature First)
Strukturkan folder berdasarkan fitur. Setiap fitur harus memiliki 3 layer:
- `presentation/` (Pages, Widgets, Cubit)
- `domain/` (Entities, Repositories interfaces, Usecases / Pure Domain Calculators)
- `data/` (Models, Remote & Local Data Sources, Repositories implementation)

**Aturan Pure Domain Logic:**
- Seluruh rumus kalkulasi finansial (Gaji THP, Gaji Estimasi, Gaji Lebih, Daily Safe-to-Spend, deteksi defisit, agregasi `cash` vs `cashless`, subtotal `qty x harga_satuan`, total transfer per rute gajian) WAJIB berada di layer `domain/` sebagai fungsi/service murni tanpa ketergantungan Flutter UI atau Supabase SDK, agar 100% bisa diuji via unit test.

## 2. State Management (Cubit)
- Gunakan `Cubit` (bukan BLoC dengan event class) untuk mengurangi *boilerplate*.
- Pisahkan state menjadi kelas-kelas yang merepresentasikan kondisi: `Initial`, `Loading`, `Loaded` (membawa data), dan `Error` (membawa pesan).
- Gunakan package `equatable` untuk membuat kelas Entity dan State (sesuai dependency aktif di `pubspec.yaml`).
- **Multi-Stream & Lifecycle:** Untuk fitur dengan beberapa sumber data real-time (seperti `income_settings`, `pockets`, `budget_items`, `recurring_checklists`, `shopping_items`), pisahkan Cubit per konteks yang kohesif atau kelola semua `StreamSubscription` secara eksplisit dan WAJIB membatalkan semuanya di `close()`.
- **Optimistic UI:** Untuk interaksi cepat (mencentang Rutinitas Gajian, mengubah `qty` sub-item, menambah transaksi), perbarui state UI secara optimis lalu lakukan rollback disertai pesan error apabila write ke Supabase (dan antrean offline) gagal.

## 3. Interaksi Backend (Supabase)
- Selalu gunakan `Supabase.instance.client`.
- Untuk fitur yang butuh real-time (to-do list, transaksi, pockets, budget items, rutinitas gajian, daftar belanja), gunakan `.stream(primaryKey: ['id']).eq('family_id', familyId)`.
- **Relasi Parent-Child Real-time:** Karena `.stream()` tidak mendukung SQL `JOIN` langsung, setiap tabel child (seperti `budget_items`) WAJIB memiliki kolom `family_id` agar bisa di-stream langsung dan digabungkan secara reaktif di layer `data`/`presentation`.
- Mapping response dari Supabase (JSON) ke Model/Entity di layer `data` menggunakan `fromJson` dan `toJson`.
- **Keamanan Identitas:** JANGAN menaruh hardcoded UUID dummy (`familyId`/`userId`) di file UI. Selalu ambil dari `FamilyCubit` yang valid; jika belum terhubung ke keluarga, arahkan ke alur pairing.

## 4. UI Code Rules (Clean UI & Mobile-First)
- Ekstrak widget yang sering dipakai ke folder `core/presentation/widgets/`.
- JANGAN menulis fungsi logika bisnis/kalkulasi/API di dalam file UI (`.dart`). UI hanya membaca getter domain/state dan memanggil method Cubit (misal: `context.read<BudgetPlannerCubit>().updateWorkDays(...)`).
- Gunakan `BlocBuilder` untuk me-rebuild UI sesuai state, dan `BlocListener` untuk menampilkan Snackbar/Dialog.
- **Disiplin Layout Mobile:**
  - Wajib mendukung 3 state responsif (`mobile`, `tablet`, `desktop`) pada `ResponsiveLayout`.
  - Pastikan semua kontrol interaktif memiliki hit area minimal `44x44 dp` dan jarak aman minimal `8 dp`.
  - Gunakan `FontFeature.tabularFigures()` pada seluruh teks nominal Rupiah dan kuantitas.
  - Pastikan nol horizontal overflow (hindari tabel multi-kolom kaku di mobile) dan sediakan bottom scroll clearance yang menghormati bottom nav + `SafeArea`.
  - Setiap layar/widget berbasis data wajib menangani state `Loading`, `Empty`, dan `Error`.

## 5. Offline Support Strategy
- **Read Cache:** Setiap data yang diterima dari stream Supabase disimpan salinannya secara lokal per `family_id` dan periode bulan. Saat dibuka dalam kondisi offline, muat data terakhir dari cache lokal agar pengguna tetap dapat melihat anggaran & rincian item.
- **Implementasi Multi-Platform:**
  - Mobile (Android/iOS): gunakan `sqflite` melalui `LocalDataSource`.
  - Web (`kIsWeb`): gunakan fallback `shared_preferences` / cache ringan agar tidak terjadi runtime error `sqflite` di browser.
- **Offline Write Queue:** Mutasi penting saat offline (catat transaksi, ubah qty item, centang rutinitas gajian) disimpan ke antrean sinkronisasi lokal (`pending_sync_queue`) dan dikirim otomatis ke Supabase saat koneksi kembali.

## 6. Database & Migration (Supabase)
- **Aturan Pembuatan Tabel Baru:** Setiap kali membuat tabel baru di schema `public` (file migration SQL), WAJIB menyertakan seluruh poin berikut:
  1. **Aktifkan RLS:** `alter table public.<nama_tabel> enable row level security;`
  2. **Explicit Table Grants:** (Sesuai kebijakan keamanan Supabase terbaru per Oktober 2026), hak akses tabel tidak lagi diberikan otomatis. Wajib cantumkan perintah `GRANT`:
     ```sql
     grant select, insert, update, delete on public.<nama_tabel> to authenticated, service_role;
     -- Tambahkan grant ke anon hanya jika tabel memang ditujukan untuk publik tanpa login:
     -- grant select on public.<nama_tabel> to anon;
     ```
  3. **RLS Policies Ketat Berbasis `family_id`:** Gunakan helper `(select public.get_current_family_id())` untuk performa optimal dan menghindari RLS recursion (`to authenticated using (family_id = (select public.get_current_family_id()))`).
  4. **Aktifkan Supabase Realtime:** Wajib daftarkan tabel yang memerlukan sinkronisasi instan suami-istri ke publication:
     ```sql
     alter publication supabase_realtime add table public.<nama_tabel>;
     ```
  5. **Indexing & Trigger `updated_at`:** Wajib buat index pada `family_id` (serta composite index `(family_id, period_month)` untuk tabel bulanan) dan pasang trigger `public.handle_updated_at()`.
  6. **Integritas Data Finansial:** Gunakan `numeric(14, 2)` untuk seluruh nominal uang, tambahkan `check` constraint pada kolom enum (`payment_method in ('cash', 'cashless')`, dll.) serta batas nilai (`qty > 0`, `unit_price >= 0`), dan sertakan `family_id` pada tabel child agar mendukung RLS & Realtime secara langsung.
