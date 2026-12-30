# bale_belajar_app

Bale Belajar: belajar bahasa Inggris dan Korea, serta mencatat keuangan harian.

## Materi dan keuangan

- Pendaftaran, tes penempatan, dan daftar materi berfokus pada bahasa Inggris dan Korea. Preferensi dunia lama diarahkan ke bahasa Inggris. Riwayat belajar lama tetap tersimpan di server.
- Tab **Keuangan** mendukung pemasukan/pengeluaran, kategori, dompet Tunai/Bank/E-wallet, tanggal, catatan, ubah dan hapus transaksi, saldo seluruh waktu, filter bulanan/tahunan, serta diagram dan persentase per kategori.
- Catatan keuangan disimpan lokal dengan `shared_preferences`, dipisahkan berdasarkan ID akun. Belum ada sinkronisasi server, ekspor, anggaran, atau transfer antar dompet. Menghapus data aplikasi akan menghapus catatan lokal.
- Backend pendamping harus diperbarui agar katalog dan tes penempatan mengembalikan materi bahasa. Tidak diperlukan perubahan skema database.

Jalankan pemeriksaan dengan `flutter test`. Pengujian keuangan mencakup penyimpanan, pemisahan akun, filter periode/dompet, data rusak, validasi nominal, dan layar kecil dengan ukuran teks diperbesar.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
