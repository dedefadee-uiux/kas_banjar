# Kas Banjar: Aplikasi Pencatatan Anggota, Iuran, dan Kas Banjar

Aplikasi mobile Android berbasis Flutter untuk bendahara banjar dalam mencatat data anggota, tagihan iuran bulanan otomatis, pembayaran beserta denda keterlambatan, transaksi pemasukan/pengeluaran, daftar tunggakan, serta laporan kas bulanan dan ekspor PDF.

## Identitas Mahasiswa

- **Nama:** Putu Gede Arya Manik Mas
- **NIM:** 2401020036
- **Mata Kuliah:** Pemrograman Mobile 
- **Kelas:** IF PAGI2 (Kelas B)
- **Nama Aplikasi:** Kas Banjar

## Fitur Utama

1. **Beranda (Dashboard):** Ringkasan total saldo kas, pemasukan & pengeluaran bulan berjalan, progress pembayaran iuran, aksi cepat, pratinjau tagihan belum dibayar, dan transaksi terbaru.
2. **Manajemen Data Anggota (CRUD):** Tambah, lihat detail, ubah, cari, filter (Semua / Aktif / Tidak Aktif), serta penonaktifan aman untuk anggota yang sudah memiliki riwayat tagihan.
3. **Tagihan Iuran Otomatis & Pembayaran:** Pembuatan tagihan bulanan otomatis untuk anggota aktif tanpa duplikasi, perhitungan denda keterlambatan otomatis, dan pencatatan pembayaran atomik ke transaksi kas.
4. **Transaksi Kas (CRUD):** Pencatatan pemasukan dan pengeluaran kas, pengelompokan per tanggal, filter jenis transaksi, serta opsi menghubungkan pemasukan iuran ke tagihan anggota.
5. **Daftar Tunggakan:** Menampilkan anggota dengan tagihan belum lunas, diurutkan dari nominal tunggakan terbesar ke terkecil.
6. **Laporan Bulanan & Ekspor PDF:** Rekapitulasi saldo awal, pemasukan, pengeluaran, saldo akhir, grafik arus kas 6 bulan, pratinjau laporan, dan ekspor/bagikan PDF.
7. **Pengaturan Saldo Awal:** Pengaturan saldo awal kas sebagai dasar perhitungan saldo berjalan dan laporan bulanan.

## Aturan Bisnis

- Iuran bulanan pokok: **Rp20.000** per bulan.
- Denda keterlambatan: **5%** dari iuran pokok untuk setiap bulan terlambat, dengan batas maksimal **50%** (**Rp10.000**).
- Rumus saldo akhir: `Saldo Akhir = Saldo Awal + Pemasukan − Pengeluaran`.

## Arsitektur & Teknologi

- **Framework:** Flutter (Dart 3)
- **Penyimpanan Lokal:** SQLite (`sqflite`)
- **State Management:** `provider`
- **Ekspor PDF:** `pdf` & `printing`
- **Struktur Folder:** `lib/models/`, `lib/services/`, `lib/providers/`, `lib/screens/`, `lib/widgets/`, `lib/theme/`, `test/`

## Cara Menjalankan

1. Pastikan Flutter SDK stable terbaru sudah terpasang, lalu masuk ke folder proyek:
   ```bash
   cd kas_banjar
   ```
2. Pasang seluruh dependency:
   ```bash
   flutter pub get
   ```
3. Jalankan analisis kode dan unit/widget test:
   ```bash
   flutter analyze
   flutter test
   ```
4. Jalankan aplikasi di emulator atau perangkat Android:
   ```bash
   flutter run
   ```
5. Build APK release:
   ```bash
   flutter build apk --release
   ```

## Screenshot Aplikasi

| Beranda (Dashboard) | Data Anggota |
|---|---|
| ![Beranda](Screenshoot/dashboard.png) | ![Data Anggota](Screenshoot/data_anggota.png) |

| Keuangan & Tagihan | Laporan Bulanan |
|---|---|
| ![Keuangan](Screenshoot/tagihan_keuangan.png) | ![Laporan](Screenshoot/laporan_keuangan.png) |
