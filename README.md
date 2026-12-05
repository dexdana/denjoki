# JokiHub — React + Supabase

Starter marketplace JokiHub dengan React JS + Vite + Tailwind CSS. Dapat di-deploy ke Vercel atau Netlify.

## Kebutuhan
- Node.js 20+
- Akun Supabase
- npm

## Instalasi lokal
```bash
npm install
cp .env.example .env
```
Isi `.env` dengan Project URL dan anon/public key dari Supabase, lalu:
```bash
npm run dev
```
Buka URL lokal yang ditampilkan Vite.

## Database
1. Buat project di Supabase.
2. Buka SQL Editor.
3. Jalankan seluruh isi `supabase/migrations/001_initial_schema.sql`.
4. Aktifkan Email provider di Authentication.
5. Untuk Google/Facebook, buat OAuth app di provider dan masukkan Client ID/Secret di Supabase Authentication > Providers.
6. Set Site URL dan Redirect URLs ke URL lokal serta domain deployment.

## Role
Role default adalah `user`. Admin harus mengubah role dari dashboard SQL yang hanya dapat diakses pemilik project:
```sql
update public.profiles set role='admin' where id='AUTH_USER_UUID';
```
Untuk penjoki gunakan `joker`, merchant `merchant`, dan asisten `assistant`. Jangan pernah menyediakan endpoint publik untuk mengubah role.

## Environment
`VITE_SUPABASE_URL` dan `VITE_SUPABASE_ANON_KEY` boleh berada di frontend. Jangan pernah menggunakan `service_role` key pada browser.

## Deploy
- Vercel: import repository, framework Vite, build `npm run build`, output `dist`, tambahkan environment variables.
- Netlify: import repository, build `npm run build`, publish `dist`; `netlify.toml` sudah menyertakan SPA redirect.
- Tambahkan domain produksi ke Supabase Auth Redirect URLs.

## Status implementasi
Starter ini menyediakan landing page, autentikasi email/password, OAuth Google/Facebook, reset password email, dashboard dasar, schema database awal, RLS awal, dan konfigurasi deployment.
Belum siap menerima uang sungguhan. Sebelum produksi, implementasikan dan audit:
- RPC/Edge Functions untuk order + escrow, deposit/withdrawal, fee dan referral dengan transaksi atomik + idempotency.
- State machine dua pihak untuk konfirmasi order/transaksi dan mekanisme dispute/refund.
- Dashboard terpisah per role, manajemen admin/asisten, suspend, audit log, ekspor laporan.
- Chat/realtime, notifikasi, upload bukti, review, tiket, banner.
- Sumsub backend integration: access token dan webhook harus diproses server-side; jangan expose secret.
- OTP SMS memerlukan provider SMS dan konfigurasi Supabase/Edge Function.
- TikTok OAuth perlu provider OAuth/custom flow yang sesuai dan konfigurasi resmi; belum diaktifkan dalam starter.
- Verifikasi pembayaran manual/otomatis, rekonsiliasi, antifraud, rate limit, backup, dan uji keamanan.

## Catatan escrow
Schema hanya menyiapkan ledger dan tabel escrow. Jangan menganggap saldo aman hanya dengan mengurangi angka di frontend. Semua perpindahan uang wajib memakai RPC/Edge Function terpercaya, mengunci row wallet, memeriksa status order, dan memastikan idempotency. Admin/asisten tidak boleh mengubah saldo tanpa audit trail dan alasan yang tercatat.
