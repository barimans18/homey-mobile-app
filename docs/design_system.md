# Homey Design System

Tema visual aplikasi Homey adalah hangat, ramah, dan rapi (*cozy & homey*). Hindari sudut tajam, warna gelap yang kaku, dan dekorasi berlebih.

**Design Dial:** `ENERGY 1 (Calm)` / `RHYTHM 2 (Balanced)` / `MOTION 1 (Subtle)`
- *Alasan:* Pengelolaan keuangan pasangan membutuhkan rasa tenang dan kejelasan angka, bukan animasi agresif atau warna mencolok.

## 1. Palet Warna (WCAG AA Compliant)

### Warna Inti & Permukaan
- **Background:** `#FDFBF7` (Warm off-white)
- **Surface (Card / Sheet):** `#FFFFFF` (Putih bersih untuk kontras kartu)
- **Border Subtle:** `#EFECE6` (Garis pemisah kartu berprioritas standar)
- **Text Primary:** `#3D405B` (Soft Navy/Grey, jangan gunakan hitam pekat `#000000`)
- **Text Muted:** `#5C6279` (Soft Navy Slate untuk subtitle & label, kontras >= 4.5:1)

### Warna Aksen & Semantik Fitur Keuangan
Tetap menjaga palet pada 3 keluarga aksen agar konsisten dan tidak ramai:
- **Primary Action (Terracotta):**
  - Fill Tombol Besar (`>= 16px w700`): `#E07A5F` (teks `#FFFFFF`)
  - Fill Chip/Teks Kecil: `#C45B3F` (teks `#FFFFFF`, memenuhi kontras >= 4.5:1)
- **Budget Aman & Tunai (`cash` - Keluarga Sage Green):**
  - Accent / Progress Fill: `#81B29A`
  - Surface Tint (Badge / Card): `#EAF4EF`
  - Text Kontras Tinggi: `#275947` (wajib dipakai untuk teks kecil di atas putih atau `#EAF4EF`)
- **Cashless (`cashless` - Keluarga Soft Navy):**
  - Accent / Icon: `#3D405B`
  - Surface Tint (Badge / Card): `#EEF0F6`
  - Text: `#3D405B`
- **Kebutuhan Anak (Gamila), Langganan & Tabungan Emas (Keluarga Warm Yellow):**
  - Accent / Icon Fill: `#F2CC8F`
  - Surface Tint: `#FDF6E7`
  - Text Kontras Tinggi: `#6B4B16` (wajib dipakai di atas `#FDF6E7`, hindari teks kuning terang di atas putih)
- **Defisit / Error / Peringatan Kritis:**
  - Accent / Border: `#E05353`
  - Surface Tint (Warning Card Defisit): `#FDECEC`
  - Text Kontras Tinggi: `#9B1C1C` (kontras ~7:1 di atas `#FDECEC`)

## 2. Tipografi
- **Font Family:** `Nunito` (Terapkan via package `google_fonts`).
- Karakteristik: Membulat, friendly, dan mudah dibaca.
- **Hirarki Bobot:** `FontWeight.w800` (ExtraBold) untuk Heading utama & nominal hero; `FontWeight.w700` untuk judul kartu & label aktif; `FontWeight.w500/w600` untuk isi.
- **Tabular Figures (Wajib untuk Angka):** Seluruh nominal Rupiah, jumlah hari kerja, qty, dan subtotal WAJIB menerapkan `fontFeatures: [FontFeature.tabularFigures()]` agar angka rata vertikal dan tidak bergeser saat diedit.
- **Skala Mobile vs. Wide Screen:**
  - Nominal Hero (Daily Safe-to-Spend): `26-28sp` di mobile, `32sp` di tablet/desktop (bungkus dengan `FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft)` untuk nominal panjang).
  - Judul Section: `16sp` di mobile, `18sp` di tablet/desktop.
  - Body & Itemized Label: `14sp` (`min 12sp` untuk caption/badge).

## 3. Shape, Elevation & Hierarchy
- **Hirarki Border Radius (Hindari semua elemen pill-shaped):**
  - Input Field & Chip Kecil: `BorderRadius.circular(12)`
  - Cards & Primary Buttons: `BorderRadius.circular(16)` hingga `20`
  - Focal Hero Card: `BorderRadius.circular(24)`
  - Bottom Sheet & Bottom Navigation atas: `BorderRadius.circular(32)`
- **Selective Shadows (Elevation dengan Tujuan):**
  - Kartu daftar standar (Pot, Transaksi, Checklist): gunakan `border: 1px solid #EFECE6` tanpa shadow tebal agar halaman tidak terasa melayang semua.
  - Focal Point Card (Hero Daily Safe-to-Spend, FAB, Bottom Navigation): gunakan shadow lembut `BoxShadow(color: Color(0xFF3D405B).withValues(alpha: 0.08), blurRadius: 32, offset: Offset(0, 10))`.
- **App Bar:** Hindari AppBar standar Material. Gunakan `CustomAppBar` dengan padding lega.
- **Bottom Navigation:** Sudut membulat di atas dengan shadow lembut dan FAB menonjol di tengah.

## 4. Komponen UI Khusus Fitur Keuangan Rumah Tangga
1. **Daily Safe-to-Spend Hero Card (Focal Point Utama):**
   - Menampilkan angka besar **"Jatah Makan & Jajan / Hari"**, rumus ringkas (`(Gaji THP - Komitmen Tetap) ÷ 30 hari`), serta status **Gaji Estimasi** & **Gaji Lebih**.
   - Menyediakan kontrol cepat ubah `hari_kerja_bulan_ini` dan lembur tanpa keluar konteks.
2. **Warning Card Defisit:**
   - Muncul otomatis menggantikan status aman ketika sisa dana bulanan `< 0`.
   - Gaya: latar `#FDECEC`, border `1.5px #E05353`, ikon `warning_amber_rounded`, teks `#9B1C1C` menampilkan besaran defisit secara jelas, dan tombol aksi konkret (misal: `"Evaluasi Pot Anggaran"`).
3. **Segmented Control Tunai vs. Cashless & Split Summary Card:**
   - Segmented control (`Tunai` | `Cashless`, atau `Semua` | `Tunai` | `Cashless` untuk filter) dengan tinggi minimum `44 dp`, latar kontainer `#F4F1EA`, segmen aktif berlatar putih dengan ikon relevan (`payments_outlined` untuk Tunai, `account_balance_outlined` untuk Cashless) + teks bold (tidak bergantung pada warna saja).
   - Summary Card menampilkan **"Total Tarik Tunai Awal Bulan"** (`#EAF4EF` / `#275947`) dan **"Total Saldo Cashless"** (`#EEF0F6` / `#3D405B`) berdampingan secara proporsional.
4. **Pocket (Pot Budget) Card & Itemized Budget Row (`Qty x Harga Satuan`):**
   - Header kartu memuat nama Pot, badge metode bayar (`Tunai` / `Cashless`), total anggaran terhitung otomatis, dan progress bar penggunaan.
   - Rincian sub-item di mobile WAJIB menggunakan **layout 2 baris (bukan tabel 4 kolom kaku)**:
     - Baris 1: `Nama Barang` (kiri, `Expanded`) + `Subtotal` (kanan, tabular bold).
     - Baris 2: Stepper `Qty` (`-` `qty` `+`, masing-masing hit area `44x44 dp`) + `x Harga Satuan` + tombol aksi kontekstual (misal ikon keranjang `"Kirim ke Belanja"` khusus Pot Anak/Gamila).
5. **Payday Routing Checklist Card (Rutinitas Gajian):**
   - Dikelompokkan per rute rekening (contoh: `BTN -> BCA`) beserta total nominal transfer rute tersebut dan badge progres (`2/3 selesai`).
   - Setiap baris checklist memiliki tinggi sentuh minimal `48 dp`, checkbox jelas, nama pos, nominal tabular, dan metadata siapa yang mencentang secara real-time.
6. **Subscriptions & Routine Savings List:**
   - Menampilkan daftar langganan bulanan (iCloud, Google Pro, Internet, Listrik, IPL) dan tabungan rutin (Emas Pegadaian) dengan indikator tanggal jatuh tempo, metode bayar, dan status lunas bulan ini.

## 5. Aturan Layout Mobile-First, Breakpoints & Aksesibilitas
1. **Reflow 3 Rentang Layar (Bukan 2-State):**
   - **Compact / Mobile (`< 640px`):** 1 kolom vertikal penuh, horizontal padding `16-20 dp`, section gap `16-20 dp`.
   - **Medium / Tablet (`640px - 1023px`):** Grid 2 kolom adaptif untuk kartu ringkasan & Pockets, menghindari kartu tunggal yang melar maupun split desktop yang sempit.
   - **Expanded / Desktop (`>= 1024px`):** Sidebar kiri + konten 2 panel (`maxWidth: 1240 dp`), horizontal padding `28-32 dp`.
2. **Tap Targets & Spacing:**
   - Seluruh elemen interaktif (tombol bulan prev/next, stepper qty, chip filter, segmented control, checkbox) wajib memiliki area sentuh minimal **`44x44 dp`** dan jarak minimal **`8 dp`** antar target berdekatan.
3. **Zero Horizontal Overflow & Safe Area:**
   - Dilarang membuat tabel menyamping yang memicu horizontal scroll pada halaman utama.
   - Semua halaman dengan bottom navigation bar tetap wajib menyediakan scroll clearance bawah minimal `112 dp + MediaQuery.paddingOf(context).bottom` agar tombol/item terakhir tidak tertutup nav bar.
4. **Resilience States (Wajib Lengkap):**
   - Setiap modul keuangan wajib memiliki tampilan **Loading**, **Empty State** (dengan CTA spesifik seperti `"Buat Pot Pertama"`), dan **Error State** (dengan tombol `"Coba Lagi"`).
