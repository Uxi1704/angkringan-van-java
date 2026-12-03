# Angkringan Nusantara

Aplikasi operasional web untuk Owner dan Kasir dua lapak:
- Simpang Bangkal — Angkringan VANJAVA65
- Simpang Sebabi — Angkringan ARJUNA85

Situs utama: https://angkringan-van-java.vercel.app

## Identitas
- Nama sistem: **Angkringan Nusantara**.
- Logo aplikasi utama: wayang Jawa dipadukan dengan gerobak angkringan, emas antik dan marun.
- Logo VANJAVA65 dan ARJUNA85 tetap dipakai untuk membedakan identitas tiap lapak.
- Nuansa website tetap mempertahankan tema Jawa, krem, kayu, dan marun.

## Fitur operasional
- Login Owner dan Kasir.
- Owner memantau dua lapak; Kasir hanya melihat dan mengelola lapak yang ditugaskan.
- POS, menu per lapak, checkout, riwayat pesanan, koreksi dan pembatalan pesanan.
- Inventaris dipisahkan menjadi kategori **Makanan** dan **Minuman** sesuai kategori menu yang sudah ada.
- Catatan perubahan stok dan baseline stok awal.
- Pembuatan akun Kasir, penetapan lapak, ubah nama, dan reset password.
- Dashboard, laporan dan ekspor CSV harian, mingguan, bulanan, dan tahunan.

## Database
- Supabase Production: nldakzawqpzycwfxhgiz.
- Supabase QA: vsbceflhuqmvrimghoun.
- Production memiliki transaksi existing. Jangan menjalankan seed awal supabase/002_operational.sql atau mengimpor data QA ke Production.
- Perubahan skema Production dilakukan secara additive. Snapshot pra-rilis tersimpan dalam schema privat release_backup_20261203_pre_mobile.
- Website memakai URL dan publishable/anon key melalui environment variables; service-role key tidak boleh ada di browser.

## Development & validation
- Install dependencies: npm install
- Build website: npm run build
- Mobile Android QA: lihat README-MOBILE.md dan .github/workflows/mobile-android.yml.
- Workflow mobile saat ini hanya menghasilkan APK debug QA. Release APK harus menggunakan konfigurasi Production terpisah dan signing key yang disimpan aman.
