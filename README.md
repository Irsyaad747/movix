# Movix — Bioskop & Ruang Cerita

Movix adalah aplikasi pemesanan tiket bioskop (portfolio project) yang dibangun ulang dari
aplikasi Rails lama menjadi produk yang siap dipresentasikan: desain editorial hangat
(krem & terakota), pembayaran **Midtrans Sandbox** yang nyata, database **PostgreSQL di
Supabase**, dan deploy ke **Vercel**.

> **Stack:** Ruby 4.0 · Rails 8.1 · SQLite (dev/test) · PostgreSQL/Supabase (production) ·
> Tailwind CSS v4 · Hotwire (Turbo + Stimulus) · Importmap · Propshaft · Midtrans Snap ·
> Minitest · Brakeman · RuboCop · bundler-audit

---

## Daftar Isi

- [Fitur](#fitur)
- [Tampilan & Halaman](#tampilan--halaman)
- [Alur Pembayaran Midtrans](#alur-pembayaran-midtrans)
- [Menjalankan di Lokal](#menjalankan-di-lokal)
- [Akun Demo](#akun-demo)
- [Environment Variables](#environment-variables)
- [Midtrans Sandbox](#midtrans-sandbox)
- [Supabase (PostgreSQL)](#supabase-postgresql)
- [Deploy ke Vercel](#deploy-ke-vercel)
- [Testing & Kualitas Kode](#testing--kualitas-kode)
- [Struktur Proyek](#struktur-proyek)
- [Catatan Keamanan](#catatan-keamanan)

---

## Fitur

**Sisi penonton**

- Landing page dengan hero film unggulan, strip fakta cepat, filter genre, pencarian judul,
  pemilih tanggal 6 hari, dan kartu film dengan chip jam tayang.
- Halaman detail film: metadata (genre, durasi, rating, batasan usia), sinopsis, trailer,
  dan jadwal tayang per tanggal.
- Peta kursi per studio (80 kursi, baris A–H) dengan ringkasan langsung: jumlah kursi,
  nomor kursi, dan total harga. Maksimal **4 kursi** per transaksi, kursi terisi terkunci.
- E-tiket dengan kode booking, status pembayaran, kursi, dan simulasi barcode.
- Riwayat tiket & pembayaran, profil, serta pembatalan booking (kursi langsung dilepas).
- Registrasi & login dengan `has_secure_password` (bcrypt).

**Sisi admin** (`/admin`)

- Dashboard ringkasan: jumlah film, booking, pengguna, pendapatan lunas, dan booking terbaru.
- CRUD film, studio (dengan lokasi bioskop), dan jadwal tayang.
- Pembuatan kursi otomatis (80 kursi) untuk setiap jadwal baru.
- Akses penuh ke seluruh booking dan pembayaran pelanggan.

**Pembayaran**

- Integrasi **Midtrans Snap Sandbox** sungguhan: server memanggil Snap API untuk membuat
  transaksi dan mengarahkan pelanggan ke `redirect_url` milik Midtrans.
- Webhook `POST /midtrans/notification` memverifikasi signature SHA-512 dan nominal,
  idempoten, serta memperbarui status booking secara atomik.
- Tidak ada halaman "pembayaran simulasi" atau endpoint GET yang bisa mengubah status.

## Tampilan & Halaman

| Halaman | Path | Keterangan |
| --- | --- | --- |
| Beranda | `/` | Hero, film unggulan, filter film, langkah pemesanan |
| Detail film | `/movies/:id` | Info film + jadwal tayang |
| Jadwal tayang | `/showtimes` | Daftar jadwal mendatang |
| Pilih kursi | `/showtimes/:id/select_seats` | Peta kursi + ringkasan (perlu login) |
| Pembayaran | `/bookings/:id/payment` | Ringkasan + tombol "Bayar sekarang" |
| Tiket saya | `/bookings` | Riwayat booking + status |
| Detail tiket | `/bookings/:id` | E-tiket + aksi bayar / batalkan |
| Pembayaran | `/payments` | Riwayat transaksi Midtrans |
| Login / Daftar | `/login`, `/register` | Auth split-screen |
| Profil | `/profile` | Ringkasan akun + riwayat |
| Admin | `/admin` | Dashboard + CRUD konten |

Desain mengikuti sistem visual referensi "Layar Kita": palet krem/terakota dalam OKLCH,
font **DM Sans** + **DM Serif Display**, lebar konten maksimal 1240px, dan komponen
kartu/kursi/flash yang didefinisikan di `app/assets/tailwind/application.css`.

## Alur Pembayaran Midtrans

```text
Penonton            Movix (Rails)                      Midtrans
   |  pilih kursi       |                                   |
   |------------------->|  BookingCreator (transaksi + lock) |
   |                    |  booking "pending", kursi dibooked |
   |  klik Bayar        |                                   |
   |------------------->|  POST /payments                    |
   |                    |---- POST /snap/v1/transactions --->|
   |                    |<--- token + redirect_url ----------|
   |<-- redirect 302 ---|                                   |
   |  bayar di halaman Midtrans ---------------------------->|
   |                    |<-- POST /midtrans/notification ----|
   |                    |    verifikasi SHA-512 + gross_amount|
   |                    |    status paid / failed / expired  |
   |  buka e-tiket      |                                   |
   |------------------->|  booking "paid" -> e-tiket aktif   |
```

Status yang dipetakan dari notifikasi Midtrans:

| `transaction_status` | Booking | Payment | Kursi |
| --- | --- | --- | --- |
| `capture` (fraud `accept`), `settlement` | `paid` | `paid` | Tetap terisi |
| `capture` (fraud `challenge`), `pending` | `pending` | `pending` | Tetap terisi |
| `deny`, `cancel`, `failure` | `cancelled` | `failed` | Dilepas |
| `expire` | `expired` | `expired` | Dilepas |
| `refund`, `partial_refund` | `cancelled` | `refunded` | Dilepas |

## Menjalankan di Lokal

Prasyarat: Ruby 4.0.5, Bundler, dan (opsional) Docker.

```bash
bundle install
bin/rails db:prepare        # atau: ruby bin/rails db:migrate db:seed
bin/rails tailwindcss:build # bangun CSS (juga jalan otomatis saat test/dev)
bin/dev                     # atau: ruby bin/rails server
```

Buka <http://localhost:3000>.

- Development & test memakai SQLite (`storage/development.sqlite3`, `storage/test.sqlite3`) —
  tanpa setup database.
- `db:seed` aman dijalankan berulang: data aplikasi dibersihkan lalu dibuat ulang
  (4 film, 3 studio, 6 hari jadwal, ±17.000 kursi, 1 akun admin, 2 akun customer,
  1 tiket lunas contoh).

Di Windows PowerShell, jalankan perintah Rails sebagai `ruby bin/rails ...`.

## Akun Demo

| Peran | Email | Password |
| --- | --- | --- |
| Admin | `admin@movix.test` | `password123` |
| Customer (punya 1 tiket lunas) | `demo@movix.test` | `password123` |

Nilai seed dapat dioverride lewat `ADMIN_EMAIL` dan `ADMIN_PASSWORD` saat menjalankan
`db:seed`.

## Environment Variables

Salin `.env.example` menjadi `.env` (tidak di-commit) atau isi langsung di dashboard Vercel.

| Variable | Wajib | Keterangan |
| --- | --- | --- |
| `RAILS_MASTER_KEY` | Production | Isi dari `config/master.key`. Jangan pernah commit file key. |
| `DATABASE_URL` | Production | Connection string PostgreSQL Supabase. |
| `MIDTRANS_SERVER_KEY` | Ya (untuk bayar) | Server Key Midtrans **Sandbox** (atau Production bila sudah naik). |
| `MIDTRANS_CLIENT_KEY` | Opsional | Client Key; alur redirect Snap saat ini hanya butuh Server Key. |
| `MIDTRANS_PRODUCTION` | Opsional | `"true"` hanya untuk production Midtrans; default Sandbox. |
| `APP_HOST` | Opsional | Host publik tanpa protokol (mis. `movix.vercel.app`) untuk callback Snap. Di Vercel otomatis memakai `VERCEL_PROJECT_PRODUCTION_URL`. |
| `PORT` | Otomatis di Vercel | Port listen Puma; Dockerfile memakai `80` sebagai default. |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | Opsional | Override akun admin saat seeding. |

> Tanpa `MIDTRANS_SERVER_KEY`, tombol "Bayar sekarang" akan menampilkan pesan error yang
> ramah dan booking tetap `pending`. Tidak ada key yang di-hardcode di source code.

## Midtrans Sandbox

1. Daftar/masuk ke [Midtrans Sandbox](https://dashboard.sandbox.midtrans.com/) dan buat
   project/merchant sandbox (jika belum ada).
2. Buka **Settings → Access Keys**, salin **Server Key** dan **Client Key** ke `.env`:
   ```env
   MIDTRANS_SERVER_KEY=SB-Mid-server-xxxxxxxxxxxxxxxx
   MIDTRANS_CLIENT_KEY=SB-Mid-client-xxxxxxxxxxxxxxxx
   MIDTRANS_PRODUCTION=false
   ```
   Base URL yang dipakai otomatis:
   - Snap: `https://app.sandbox.midtrans.com/snap/v1/transactions`
   - Core (cancel): `https://api.sandbox.midtrans.com/v2/{order_id}/cancel`
3. Atur **Notification URL** di dashboard Midtrans menjadi URL publik:
   `https://<domain-kamu>/midtrans/notification`
   - Di Vercel: pakai domain deployment, mis. `https://movix.vercel.app/midtrans/notification`.
   - Di lokal: ekspos lewat tunnel (ngrok/cloudflared), mis. `ngrok http 3000`, lalu isi
     `https://xxxx.ngrok-free.app/midtrans/notification` dan set `APP_HOST=xxxx.ngrok-free.app`.
4. Pastikan metode pembayaran aktif di dashboard (QRIS, GoPay, ShopeePay, Virtual Account,
   kartu kredit sandbox). Kartu sandbox umum: `4811 1111 1111 1114`, CVV `123`, exp `01/25`.
5. Uji alur: login demo → pilih kursi → **Bayar sekarang** → bayar di halaman Snap →
   kembali otomatis ke e-tiket dengan status **Lunas** (webhook harus bisa menjangkau
   `/midtrans/notification`).

Pengamanan webhook:

- Signature `SHA512(order_id + status_code + gross_amount + server_key)` diverifikasi
  dengan `ActiveSupport::SecurityUtils.secure_compare`.
- Nominal (`gross_amount`) dicocokkan dengan total pembayaran booking.
- Handler idempoten: notifikasi berulang tidak mengubah data; status final tidak bisa
  diturunkan oleh notifikasi terlambat.
- `POST /midtrans/notification` tidak membutuhkan login dan melewati CSRF, tetapi tanpa
  signature valid selalu ditolak `401`.

## Supabase (PostgreSQL)

1. Buat project di [Supabase](https://supabase.com/).
2. Ambil connection string di **Project Settings → Database → Connection string**.
   Gunakan **Session pooler** (port `5432`) untuk `DATABASE_URL` agar migrasi berjalan aman:
   ```env
   DATABASE_URL=postgresql://postgres.<project-ref>:<password>@aws-0-<region>.pooler.supabase.com:5432/postgres?sslmode=require
   ```
   Transaction pooler (port `6543`) juga dapat dipakai karena `prepared_statements: false`
   sudah diatur di `config/database.yml`.
3. Jalankan migrasi dari mesin lokal (dengan `DATABASE_URL` terisi):
   ```bash
   RAILS_ENV=production ruby bin/rails db:migrate
   ```
   Di PowerShell:
   ```powershell
   $env:RAILS_ENV="production"; $env:DATABASE_URL="postgresql://..."; ruby bin/rails db:migrate
   ```
   Atau biarkan entrypoint Vercel menjalankan `db:prepare` + seed pertama kali saat deploy.
4. **Amankan tabel di schema `public`.** Supabase mengekspos tabel `public` lewat Data API
   (PostgREST) secara default. Pilih salah satu:
   - Matikan Data API: **Project Settings → API → Data API → Disable** (paling sederhana
     karena aplikasi hanya mengakses database lewat koneksi PostgreSQL Rails), atau
   - Aktifkan RLS tanpa policy pada semua tabel aplikasi, mis. lewat SQL Editor:
     ```sql
     do $$
     declare t record;
     begin
       for t in select tablename from pg_tables where schemaname = 'public' loop
         execute format('alter table public.%I enable row level security', t.tablename);
       end loop;
     end $$;
     ```
5. Catatan gratis Supabase: project di-pause setelah periode idle; buka dashboard untuk
   mengaktifkannya kembali sebelum demo.

Skema yang dibuat: `users`, `movies`, `studios`, `showtimes`, `seats`, `bookings`,
`booking_seats`, `payments` (+ tabel `active_storage_*` bawaan Rails yang tidak dipakai
aplikasi). Index unik menjaga integritas: `seats(showtime_id, seat_number)`,
`booking_seats(booking_id, seat_id)`, `payments(order_id)`, `payments(transaction_id)`,
`bookings(booking_code)`, `users(email)`.

## Deploy ke Vercel

Repo ini menyertakan `Dockerfile.vercel` (disalin juga ke `Dockerfile`) untuk
**Vercel Container Runtime**:

- Build stage: `bundle install` (gem production), `bootsnap precompile`, `assets:precompile`
  (Tailwind + Propshaft) tanpa butuh `RAILS_MASTER_KEY` asli (`SECRET_KEY_BASE_DUMMY=1`).
- Runtime: image `ruby:4.0.5-slim` + `libpq5` + jemalloc, berjalan sebagai user non-root.
- `bin/vercel-entrypoint` menjalankan `db:prepare`, mengisi seed **hanya jika database masih
  kosong**, lalu Puma mendengarkan `${PORT:-80}`.

Langkah deploy:

1. Push repo ke GitHub.
2. Di [Vercel](https://vercel.com/new), import repo. Jika Vercel mendeteksi project
   sebagai Container, pastikan Dockerfile yang dipakai adalah `Dockerfile.vercel`
   (Project Settings → Build & Deployment → Dockerfile Path, atau ubah nama menjadi
   `Dockerfile` bila perlu).
3. Isi Environment Variables untuk **Production** (dan Preview bila mau):
   `RAILS_MASTER_KEY`, `DATABASE_URL`, `MIDTRANS_SERVER_KEY`, `MIDTRANS_CLIENT_KEY`,
   `MIDTRANS_PRODUCTION=false`, opsional `APP_HOST`.
4. Deploy. Buka domain `https://<project>.vercel.app/up` untuk memastikan health check `200`.
5. Set **Notification URL** Midtrans ke `https://<project>.vercel.app/midtrans/notification`.
6. Login dengan akun demo dan lakukan satu transaksi sandbox untuk verifikasi end-to-end.

Catatan penting:

- Filesystem Vercel bersifat sementara — jangan gunakan SQLite atau penyimpanan file lokal
  di production. Poster film adalah aset statis di `app/assets/images/posters/`.
- Cache memakai `:memory_store` dan Active Job memakai adapter `:inline`; aplikasi tidak
  bergantung pada Redis/queue eksternal.
- `config.force_ssl = true` dan `config.assume_ssl = true` aktif di production; health
  check `/up` dikecualikan dari redirect HTTPS.
- Untuk demo lokal dengan Docker:
  ```bash
  docker build -f Dockerfile.vercel -t movix .
  docker run -p 8080:80 -e RAILS_MASTER_KEY=... -e DATABASE_URL=... \
    -e MIDTRANS_SERVER_KEY=... movix
  ```

## Testing & Kualitas Kode

```bash
ruby bin/rails test              # 107 test, 484 assertion
bundle exec rubocop              # 0 offense (rubocop-rails-omakase)
bundle exec brakeman -q          # 0 security warning
bundle exec bundler-audit check --update
ruby bin/rails tailwindcss:build # bangun ulang CSS
```

Cakupan test:

- **Model**: validasi & scope Movie, Showtime, Seat, Studio, User, Payment, BookingSeat;
  rilis kursi milik Booking.
- **Service**: `BookingCreator` (kursi terbatas, kursi sudah terisi, kursi jadwal lain,
  rollback transaksi, deduplikasi), `BookingCanceller`, `Midtrans::CreateTransaction`
  (memakai stub HTTP, tanpa jaringan), dan `Midtrans::NotificationHandler` (signature,
  nominal, idempotensi, semua transisi status).
- **Integrasi**: halaman publik, filter film, autentikasi & redirect, alur booking →
  pembayaran → tiket, pembatalan, proteksi IDOR antar-customer, otorisasi admin + CRUD,
  serta webhook Midtrans (200/401/404).

## Struktur Proyek

```text
app/
  controllers/      # tipis: scoping data lewat current_user, authorize admin
  helpers/          # IconHelper (SVG inline), ApplicationHelper (format Rupiah, tanggal, kursi)
  javascript/       # navbar.js, seat_selection.js (maks 4 kursi + total real-time)
  models/           # Movie, Studio, Showtime, Seat, Booking, BookingSeat, Payment, User
  services/
    booking_creator.rb                 # buat booking + payment + kunci kursi secara atomik
    booking_canceller.rb               # batalkan booking + lepas kursi
    midtrans.rb                        # konfigurasi & base URL
    midtrans/http_client.rb            # Net::HTTP wrapper + error handling
    midtrans/create_transaction.rb     # panggil Snap API, simpan token & redirect_url
    midtrans/cancel_transaction.rb     # best-effort cancel transaksi pending
    midtrans/notification_handler.rb   # verifikasi signature + state machine
  views/            # ERB + partials (shared/_navbar, _movie_card, _booking_card, dll.)
config/
  database.yml      # SQLite (dev/test) + PostgreSQL via DATABASE_URL (production)
  routes.rb         # resource routes + POST /midtrans/notification
db/
  migrate/          # migrasi SQLite & PostgreSQL compatible
  seeds.rb          # data demo lengkap
test/
  models/           # unit test model
  services/         # unit test service (Midtrans di-stub, tanpa network)
  integration/      # integration test halaman, auth, booking, IDOR, admin, webhook
  fixtures/         # data uji (today-based showtimes)
```

## Catatan Keamanan

- **IDOR**: seluruh akses booking/payment di-scope ke `current_user` (admin melihat semua).
- **Pemesanan atomik**: kursi dikunci di dalam transaksi + unique index
  `booking_seats(booking_id, seat_id)` dan `seats(showtime_id, seat_number)`; perubahan
  status hanya lewat POST/PATCH/DELETE.
- **Mass assignment**: parameter di-permit eksplisit; `role` tidak pernah bisa di-set dari
  registrasi publik (selalu `customer`).
- **Pembayaran**: satu-satunya jalur ke status `paid` adalah webhook Midtrans yang
  terverifikasi signature + nominal; tidak ada endpoint GET yang mengubah status.
- **XSS**: URL trailer divalidasi `http(s)` di model dan helper; escaping ERB standar.
- **Headers & transport**: SSL dipaksa di production, cookie aman, Brakeman bersih.
- **Rahasia**: `config/master.key` dan `.env` di-ignore git; key Midtrans hanya dari ENV.

---

Dibuat untuk portofolio — **Movix: bioskop & ruang cerita.**
