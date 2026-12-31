# Product Requirements Document (PRD): Homey App

## 1. Visi Produk
Homey adalah aplikasi manajemen rumah tangga yang dirancang khusus untuk pasangan (suami-istri) agar dapat berkolaborasi mengatur keuangan, jadwal, dan tugas harian secara transparan dan *real-time*.

## 2. Target Pengguna
Pasangan suami-istri atau keluarga modern yang membutuhkan alat sinkronisasi harian dan perencanaan anggaran bulanan berbasis alokasi pos (Pockets).

## 3. Fitur Utama
1. **Authentication & Family Pairing:**
   - Login/Register.
   - Menggabungkan akun suami dan istri menggunakan "Kode Keluarga" unik.
2. **Dashboard (Beranda):**
   - Sapaan personal (berdasarkan role Suami/Istri).
   - Ringkasan **Daily Safe-to-Spend** ("Jatah Makan & Jajan per Hari") dan **Warning Card Defisit** jika simulasi bulanan minus.
   - Ringkasan singkat **Total Tarik Tunai vs. Saldo Cashless** serta progres **Rutinitas Gajian** bulan berjalan.
   - Highlight 2-3 tugas/agenda terpenting hari ini.
3. **Joint Ledger & Household Budget Planner (Adopsi Alur "Bariman x Andhita 2027"):**
   - **Kalkulator Pendapatan Dinamis & Daily Safe-to-Spend:**
     - Input `hari_kerja_bulan_ini`, `gaji_pokok`, `tunjangan_harian`, `lembur` (opsional), dan `gaji_estimasi` (patokan baseline bulanan) untuk menghitung otomatis **Gaji THP**, **Gaji Estimasi**, dan **Gaji Lebih (Surplus)**.
     - Otomatis mengurangi total seluruh pos pengeluaran tetap & komitmen bulanan, lalu membagi sisa dana dengan 30 hari (default `30`, dapat disesuaikan per periode bulan) untuk mendapatkan angka **"Jatah Makan & Jajan per Hari"**.
     - Menampilkan **Alert / Warning Card Defisit** apabila hasil simulasi menunjukkan angka negatif (minus).
   - **Sistem Pockets (Pot Budget) & Pemisahan Tunai vs. Cashless:**
     - Pengelompokan pos anggaran ke dalam "Pot" terstruktur (contoh: *Pot 1 Dapur Pokok*, *Pot 2 Papah*, *Pot 3 Bensin*, *Pot 4 Bekel*, *Pot Gamila*).
     - Penandaan metode bayar eksplisit pada setiap Pot dan transaksi: `cash` (Tunai) vs. `cashless` (Non-Tunai / Transfer / QRIS).
     - Kalkulasi otomatis **"Total Tarik Tunai Awal Bulan"** vs. **"Total Saldo Cashless"** agar pasangan mengetahui nominal pasti yang perlu ditarik di ATM dan yang tetap di rekening.
   - **Rutinitas Gajian (Auto-Checklist Money Routing):**
     - Checklist transfer rutin antar rekening setiap awal bulan (contoh: *TF BTN ke BCA* untuk Internet, IPL + Air, dan Emas Pegadaian) lengkap dengan nominal per item, total nominal per rute transfer, serta status selesai yang sinkron *real-time* antara suami dan istri.
   - **Itemized Budget (Rincian Qty x Harga Satuan):**
     - Di dalam satu Pot anggaran atau transaksi, pengguna dapat menambahkan sub-item berupa `nama_barang`, `qty`, dan `harga_satuan`.
     - Subtotal per item (`qty x harga_satuan`) dan total Pot terhitung otomatis sehingga penyesuaian harga barang langsung memperbarui seluruh kalkulasi anggaran.
   - **Pos Khusus Kebutuhan Anak (Gamila), Daftar Belanja Terpisah, Langganan & Tabungan Rutin:**
     - Pelacakan khusus pos kebutuhan anak (susu, pampers, snack) yang terhubung ke tabel **Daftar Belanja (`shopping_items`)** terpisah (*Push to Shopping List*).
     - Pelacakan daftar langganan & tagihan bulanan (iCloud, Google Pro, Internet, Listrik, IPL + Air) serta tabungan rutin (Emas Pegadaian) sebagai komitmen bulanan tetap.
   - **Buku Kas Real-time:**
     - Input pemasukan & pengeluaran yang sinkron *real-time* dengan filter bulan, tipe, dan metode bayar (`cash` / `cashless`), serta visualisasi progress bar limit per Pot/kategori.
4. **Shared Agenda & To-Do List:**
   - Checklist tugas yang bisa ditugaskan ke (Assignee): Suami, Istri, atau Keduanya.
   - Kalender mingguan.
5. **Meal Planner & Shared Shopping List:**
   - Perencanaan menu makan (Sarapan, Siang, Malam).
   - Daftar belanja bersama (`shopping_items`) yang terintegrasi dengan bahan makanan dari Meal Planner maupun item kebutuhan anak (Gamila).

## 4. Persyaratan Teknis & Non-Fungsional
- **Real-time Sync:** Setiap input (transaksi, perubahan qty, item belanja, atau centang Rutinitas Gajian) dari istri harus langsung muncul di HP suami (dan sebaliknya) kurang dari 2 detik menggunakan Supabase Realtime.
- **Offline-First:** Pengguna harus bisa mencatat pengeluaran atau mencentang item saat offline (misal di basement supermarket). Data di-cache secara lokal menggunakan `sqflite` (mobile) / `shared_preferences` (fallback web) dan otomatis disinkronkan saat koneksi kembali.
- **Integritas Kalkulasi Finansial:** Seluruh perhitungan Rupiah menggunakan presisi numerik konsisten (`numeric(14, 2)` di Postgres) dan reaktif seketika saat input berubah.
- **Mobile-First & Multi-State Responsive:** Tata letak wajib nyaman di layar ponsel sempit tanpa horizontal overflow, dengan target sentuh minimal `44x44 dp` dan reflow terencana untuk layar tablet serta desktop.
