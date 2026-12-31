<div align="center">

  <img src="assets/icons/icon.png" alt="Logo Homey" width="100" height="100" style="border-radius: 22px;" />

  # Homey

  Aplikasi pengelolaan keuangan, anggaran bulanan, agenda, dan menu harian untuk pasangan suami-istri.

  [![Flutter](https://img.shields.io/badge/Flutter-3.35+-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.9+-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
  [![Supabase](https://img.shields.io/badge/Supabase-Realtime-3ECF8E?style=flat-square&logo=supabase&logoColor=white)](https://supabase.com)
  [![BLoC](https://img.shields.io/badge/State%20Management-Cubit-blueviolet?style=flat-square)](https://bloclibrary.dev)
  [![Platform](https://img.shields.io/badge/Platform-iOS%20|%20Android%20|%20Web-blue?style=flat-square)](#dukungan-multi-platform)
  [![Architecture](https://img.shields.io/badge/Architecture-Clean%20Architecture-orange?style=flat-square)](#struktur-proyek)

</div>

---

## Tentang Homey

Homey menyatukan pencatatan kas, perencanaan pos anggaran bulanan, daftar belanja, agenda harian, dan rencana menu makan dalam satu akun keluarga bersama. Setiap perubahan yang dicatat suami atau istri disinkronkan dua arah melalui Supabase Realtime, dan tetap bisa diakses saat koneksi terputus melalui cache lokal.

## Tangkapan Layar

| 1. Autentikasi & Pilih Peran | 2. Beranda Pasutri | 3. Agenda & Tugas Bersama |
| :---: | :---: | :---: |
| <img src="assets/ss_page/login_page.png" alt="Halaman login dan pilih peran" width="240" /> | <img src="assets/ss_page/dashboard_page.png" alt="Halaman beranda pasutri" width="240" /> | <img src="assets/ss_page/agenda_page.png" alt="Halaman agenda bersama" width="240" /> |
| *Masuk akun dan pilih peran Suami atau Istri* | *Ringkasan anggaran, status koneksi keluarga, tugas prioritas, dan menu makan* | *Kalender mingguan dan pembagian tugas untuk Suami, Istri, atau Keduanya* |

| 4. Keuangan & Buku Kas | 5. Profil & Kode Keluarga |
| :---: | :---: |
| <img src="assets/ss_page/finance_page.png" alt="Halaman keuangan dan buku kas" width="240" /> | <img src="assets/ss_page/profile_page.png" alt="Halaman profil dan kode keluarga" width="240" /> |
| *Ringkasan bulanan, filter transaksi, dan progres anggaran* | *Kode keluarga unik, PIN pairing 6 digit, dan pengaturan profil* |

## Fitur Utama

### 1. Family Pairing
Pasangan menghubungkan dua akun ke satu `family_id` menggunakan kode keluarga unik dan PIN 6 digit. Seluruh tabel di database dibatasi oleh Row Level Security berbasis `family_id`, sehingga data keluarga hanya dapat dibaca dan diubah oleh anggota keluarga yang terhubung.

### 2. Perencanaan Anggaran Rumah Tangga (Alur Bariman x Andhita 2027)
Modul ini menggabungkan perencanaan gajian bulanan dengan pelacakan pos harian:
- Kalkulator pendapatan dinamis menerima input jumlah hari kerja bulan berjalan, gaji pokok, tunjangan harian, lembur opsional, pemasukan lain, serta baseline gaji estimasi untuk menghitung Gaji THP dan Gaji Lebih secara otomatis.
- Sisa dana setelah dikurangi pos pengeluaran tetap dibagi dengan 30 hari (dapat disesuaikan per bulan) untuk menampilkan jatah makan dan jajan per hari. Jika hasilnya minus, kartu peringatan defisit muncul di halaman Keuangan dan Beranda.
- Pengeluaran dikelompokkan ke dalam Pockets (seperti Pot 1 Dapur Pokok, Pot 2 Papah, Pot 3 Bensin, Pot 4 Bekel, Pot Gamila, Langganan Bulanan, dan Tabungan Rutin) dengan penandaan metode bayar `cash` (Tunai) atau `cashless` (Non-Tunai). Aplikasi menjumlahkan total tarik tunai awal bulan dan total saldo cashless secara otomatis.
- Setiap Pot mendukung rincian sub-item (`nama_barang`, `qty`, dan `harga_satuan`). Saat harga atau kuantitas berubah, subtotal item, total Pot, dan jatah harian ikut terhitung ulang.
- Rutinitas Gajian mencatat checklist transfer antar rekening awal bulan (misalnya TF BTN ke BCA untuk Internet, IPL + Air, dan Emas Pegadaian) lengkap dengan total nominal per rute dan status centang yang sinkron antara suami dan istri.
- Item pada pos kebutuhan anak (susu, pampers, snack) dapat dikirim langsung ke tabel daftar belanja terpisah (`shopping_items`), sementara langganan bulanan (iCloud, Google Pro, Internet, Listrik, IPL) dan tabungan rutin (Emas Pegadaian) tercatat sebagai komitmen tetap.

### 3. Buku Kas Bersama (Joint Ledger)
Pemasukan dan pengeluaran dicatat real-time dengan filter bulan, tipe transaksi (Semua, Pengeluaran, Pemasukan), dan metode bayar (Semua, Tunai, Cashless). Setiap pengeluaran dapat dihubungkan ke Pot anggaran tertentu untuk menghitung realisasi pemakaian.

### 4. Agenda & Tugas Bersama
Daftar tugas harian dan mingguan bisa ditugaskan ke Suami, Istri, atau Keduanya, dilengkapi filter status (Semua, Hari Ini, Selesai, Belum) serta kalender mingguan.

### 5. Perencana Menu Makan & Daftar Belanja
Menu keluarga disusun per hari untuk sarapan, makan siang, dan makan malam. Daftar belanja bersama (`shopping_items`) menampung barang dari pos kebutuhan anak maupun tambahan manual lengkap dengan estimasi harga dan status pembelian.

## Dukungan Multi-Platform

Homey berjalan di Android, iOS, dan Web dengan tiga rentang tata letak responsif:
- Layar ponsel (`< 640px`): susunan satu kolom dengan bottom navigation bar yang menghormati safe area dan tombol tambah cepat di tengah.
- Layar tablet (`640px - 1023px`): susunan dua kolom untuk kartu ringkasan agar elemen tidak melar.
- Layar desktop dan web (`>= 1024px`): sidebar navigasi di kiri dengan konten dua panel hingga lebar maksimum `1240px`.

Untuk penggunaan saat sinyal lemah atau offline, data anggaran di-cache di perangkat memakai `sqflite` pada Android dan iOS (dengan fallback `shared_preferences` pada Web). Perubahan yang dilakukan saat offline disimpan ke antrean lokal (`pending_sync_queue`) lalu dikirim ulang ke Supabase ketika koneksi kembali.

## Sistem Desain

Homey menggunakan palet warna hangat yang memenuhi standar kontras WCAG AA, dengan font `Nunito` dan `FontFeature.tabularFigures()` pada seluruh nominal Rupiah agar angka sejajar secara vertikal. Target sentuh kontrol interaktif ditetapkan minimal `44x44 dp`.

| Token | Hex | Penggunaan |
| :--- | :--- | :--- |
| Background | `#FDFBF7` | Latar halaman utama |
| Text Primary | `#3D405B` | Teks utama dan penanda Cashless |
| Text Muted | `#5C6279` | Label dan subtitle |
| Terracotta / Deep | `#E07A5F` / `#C45B3F` | Tombol aksi utama dan chip teks kecil |
| Sage Green / Deep | `#81B29A` / `#275947` | Progres anggaran dan label Tunai (`cash`) |
| Warm Yellow / Deep | `#F2CC8F` / `#6B4B16` | Pos anak, langganan, dan tabungan rutin |
| Deficit Border / Text | `#E05353` / `#9B1C1C` | Kartu peringatan defisit di atas `#FDECEC` |

Rincian lengkap panduan visual dan aturan teknis tersedia di [docs/design_system.md](docs/design_system.md), [docs/prd.md](docs/prd.md), dan [docs/skills.md](docs/skills.md).

## Struktur Proyek

Kode disusun mengikuti Clean Architecture berbasis fitur (`presentation`, `domain`, `data`):

```text
homey/
├── assets/
│   ├── icons/                      # Ikon aplikasi (Android, iOS, Web)
│   ├── images/                     # Aset grafis
│   └── ss_page/                    # Tangkapan layar aplikasi
├── docs/
│   ├── prd.md                      # Product Requirements Document
│   ├── design_system.md            # Palet warna, tipografi, komponen, dan aturan reflow
│   └── skills.md                   # Pedoman arsitektur, Cubit, offline, dan SQL migration
├── lib/
│   ├── core/
│   │   ├── constants/              # AppColors, AppRadii, AppShadows, SupabaseConstants
│   │   ├── di/                     # Dependency Injection (GetIt)
│   │   ├── presentation/           # MainLayout, ResponsiveLayout, widget reusable
│   │   ├── router/                 # Konfigurasi rute (GoRouter)
│   │   ├── services/               # SessionStorageService
│   │   ├── theme/                  # AppTheme
│   │   └── utils/                  # Formatter Rupiah, tabular figures, kompresi gambar
│   ├── features/
│   │   ├── auth/                   # Autentikasi, profil, dan Family Pairing
│   │   ├── budget_planner/         # Kalkulator gaji, Pockets, Itemized, Gajian, Belanja
│   │   ├── dashboard/              # Ringkasan beranda pasutri
│   │   ├── finance/                # Buku kas bersama dan integrasi tab Keuangan
│   │   ├── meal_planner/           # Rencana menu makan harian
│   │   ├── splash/                 # Pemeriksaan sesi awal
│   │   └── todo/                   # Agenda mingguan dan tugas bersama
│   └── main.dart
├── supabase/
│   └── migrations/                 # Skema SQL, RLS, explicit grants, dan Realtime
└── test/                           # Unit test kalkulator domain dan widget test mobile
```

## Memulai

### Prasyarat
- Flutter SDK `3.35.7` ke atas (disarankan melalui [FVM](https://fvm.app/)).
- Emulator Android, Simulator iOS, atau Google Chrome untuk menjalankan target Web.
- Proyek Supabase aktif jika ingin menghubungkan backend sendiri.

### Instalasi dan Menjalankan Aplikasi

1. Clone repositori dan pasang dependensi:
   ```bash
   git clone https://github.com/your-username/homey.git
   cd homey
   fvm flutter pub get
   ```

2. Jalankan file migration di SQL Editor Supabase secara berurutan:
   - `supabase/migrations/20261016_init_schema.sql`
   - `supabase/migrations/20261019_add_family_pin.sql`
   - `supabase/migrations/20261019_add_meal_image_and_storage.sql`
   - `supabase/migrations/20261019_add_wedding_and_birth_dates.sql`
   - `supabase/migrations/20261231_add_household_budget_planner.sql`

3. Atur kredensial Supabase di file `.env` pada root proyek (atau kirim melalui `--dart-define`):
   ```env
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_ANON_KEY=your-anon-key
   ```

4. Jalankan aplikasi:
   ```bash
   # Mobile (iOS / Android)
   fvm flutter run

   # Web
   fvm flutter run -d chrome
   ```

## Pengujian dan Analisis Kode

Jalankan analisis statis dan pengujian sebelum melakukan perubahan atau rilis:

```bash
# Analisis statis
fvm flutter analyze

# Unit test kalkulator anggaran dan widget test layout mobile 360px
fvm flutter test test/features/budget_planner/

# Seluruh test suite
fvm flutter test
```

## Lisensi

Proyek pribadi untuk pengembangan aplikasi Homey. Hak cipta dilindungi undang-undang.
