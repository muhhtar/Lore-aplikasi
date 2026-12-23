# Lore — Aplikasi Arsip Kenangan Digital

Nama  : Junaidy Muhtarom  
NIM   : 2305101101  
Kelas : 7D  
Matkul: Pemrograman Bergerak  

**Lore** adalah aplikasi catatan kenangan digital berbasis Flutter (Android) dengan backend Express.js + MySQL. Setiap kenangan bisa menyimpan **foto asli**, **ilustrasi AI**, **catatan teks**, **mood**, **tanggal**, serta **rekaman suara**, lalu diatur dalam linimasa, album, orang, kapsul waktu, dan cerita bersama teman.

> Panduan ini menjelaskan cara memasang dan menggunakan **APK Lore** dari pertama kali dibuka hingga seluruh fitur. Seluruh gambar di bawah diambil langsung dari APK yang berjalan di perangkat Android.

---

## Daftar Isi

- [Fitur Utama](#fitur-utama)
- [Cara Memasang APK](#cara-memasang-apk)
- [Panduan Penggunaan APK (Lengkap dengan Gambar)](#panduan-penggunaan-apk-lengkap-dengan-gambar)
  1. [Membuka Aplikasi & Masuk / Daftar](#1-membuka-aplikasi--masuk--daftar)
  2. [Beranda](#2-beranda)
  3. [Menambah Kenangan](#3-menambah-kenangan)
  4. [Linimasa & Filter Mood](#4-linimasa--filter-mood)
  5. [Detail Kenangan](#5-detail-kenangan)
  6. [Lore Studio (Ilustrasi AI)](#6-lore-studio-ilustrasi-ai)
  7. [Album & Orang](#7-album--orang)
  8. [Teman / Cerita Bersama (Mutualan)](#8-teman--cerita-bersama-mutualan)
  9. [Kapsul Waktu](#9-kapsul-waktu)
  10. [Pengaturan & Tema](#10-pengaturan--tema)
  11. [Edit Profil](#11-edit-profil)
- [Menjalankan dari Source](#menjalankan-dari-source)
- [Catatan Penting](#catatan-penting)

---

## Fitur Utama

| Fitur | Keterangan |
| --- | --- |
| **Autentikasi** | Daftar & masuk dengan email + kata sandi (JWT, tersimpan di perangkat, tanpa Firebase) |
| **Beranda** | Ringkasan jumlah kenangan, pintasan Lore Studio & Kapsul Waktu, daftar kenangan terbaru |
| **Tambah Kenangan** | Foto dari galeri, judul, cerita, tanggal, mood, dan rekaman suara |
| **Linimasa** | Semua kenangan diurutkan berdasarkan waktu + filter mood |
| **Detail Kenangan** | Menampilkan foto asli / ilustrasi AI, tanggal, mood, teks, dan pemutar rekaman suara |
| **Lore Studio** | Membuat ilustrasi AI dari deskripsi teks dengan kuota harian, lalu menyimpannya sebagai kenangan |
| **Album & Orang** | Mengelompokkan kenangan ke album dan menandai orang yang terlibat |
| **Teman (Mutualan)** | Cari & tambah teman, terima/tolak permintaan, bagikan cerita, beri *like* dan komentar |
| **Kapsul Waktu** | Menulis pesan yang terkunci hingga tanggal pembukaan yang dipilih |
| **Pengaturan** | Tema Terang / Gelap / Ikuti Sistem, pengingat harian, kuota ilustrasi AI, keluar & hapus akun |
| **Edit Profil** | Mengubah foto profil, nama tampilan, dan kata sandi |

---

## Cara Memasang APK

1. Pastikan HP Android mengizinkan pemasangan aplikasi dari sumber tidak dikenal (*Install unknown apps* / *Instal aplikasi tidak dikenal*).
2. Salin file `app-release.apk` (hasil build Flutter) ke penyimpanan HP.
3. Buka file APK dari **File Manager** lalu pilih **Instal**.
   > Pada beberapa perangkat Xiaomi / HyperOS, instalasi lewat `adb install` diblokir, jadi pemasangan manual dari File Manager adalah cara yang paling aman.
4. Setelah terpasang, buka aplikasi **Lore**. Layar pertama yang muncul adalah layar sambutan:

![Layar sambutan Lore](docs/screenshots/01-selamat-datang.png)

---

## Panduan Penggunaan APK (Lengkap dengan Gambar)

### 1. Membuka Aplikasi & Masuk / Daftar

Pada layar sambutan, ketuk **Masuk** untuk pengguna lama, atau ketuk **Belum punya akun? Daftar** untuk membuat akun baru.

- Isi **Email** dan **Kata Sandi** (minimal 6 karakter).
- Ketuk **Masuk**. Token login otomatis tersimpan, sehingga lain kali aplikasi langsung masuk ke Beranda.
- Untuk daftar, isi nama, email, dan kata sandi lalu ketuk **Daftar**.

![Layar Masuk Lore](docs/screenshots/02-login.png)

### 2. Beranda

Beranda menampilkan sapaan, jumlah kenangan yang tersimpan, dua pintasan cepat (**Lore Studio** dan **Kapsul Waktu**), kartu **Kenangan terbaru**, tombol **Tambah Kenangan**, serta bilah navigasi bawah dengan 5 tab: **Beranda, Linimasa, Album, Teman, Pengaturan**.

![Beranda Lore](docs/screenshots/03-beranda.png)

### 3. Menambah Kenangan

Ketuk tombol **Tambah Kenangan** di Beranda.

1. Ketuk **Tambah foto** untuk memilih gambar dari galeri (foto akan ditandai sebagai *Foto asli*).
2. Isi **Judul** dan **Cerita / catatan**.
3. Pilih **Tanggal** kenangan (bisa memakai perkiraan tanggal).
4. Pilih **Mood**: *Nasihat, Liburan, Lucu, Hangat, Haru,* atau *Rindu*.
5. Ketuk **Rekam suara** bila ingin menambahkan rekaman audio pada kenangan ini.
6. Gulir ke bawah lalu ketuk **Simpan Kenangan**.

![Form Tambah Kenangan bagian atas](docs/screenshots/04-tambah-kenangan.png)

![Form Tambah Kenangan bagian bawah dengan tombol Simpan](docs/screenshots/05-tambah-kenangan-simpan.png)

### 4. Linimasa & Filter Mood

Pilih tab **Linimasa** di bilah bawah. Semua kenangan tampil sebagai kartu berurutan berdasarkan tanggal. Gunakan chip di bagian atas (**Semua, Nasihat, Liburan, Lucu, …**) untuk menyaring kenangan berdasarkan mood.

![Linimasa dan filter mood](docs/screenshots/06-linimasa.png)

### 5. Detail Kenangan

Ketuk salah satu kartu kenangan untuk membuka detailnya. Di sini terlihat judul, tanggal, label sumber gambar (*Foto asli* atau *Ilustrasi AI*), mood, isi cerita, dan pemutar **Rekaman suara** bila kenangan memiliki audio.

![Detail kenangan beserta pemutar rekaman suara](docs/screenshots/07-detail-kenangan.png)

### 6. Lore Studio (Ilustrasi AI)

Dari Beranda, ketuk kartu **Lore Studio** (atau lewat pintasan di beranda).

1. Lihat sisa **Kuota hari ini** (maksimal 5 ilustrasi per hari).
2. Tulis deskripsi ilustrasi pada kolom yang tersedia, misalnya: *"ilustrasi nostalgia kota Bandung di malam hari"*.
3. Ketuk **Buat Ilustrasi**.
4. Setelah ilustrasi dibuat, ketuk **Simpan** untuk menyimpannya sebagai kenangan baru dengan label *Ilustrasi AI*.

> Ilustrasi memakai API AI bila `AI_IMAGE_API_KEY` diisi pada `server/.env`; bila belum ada kunci, backend memakai ilustrasi lokal sebagai alternatif agar fitur tetap dapat dicoba.

![Lore Studio pembuat ilustrasi AI](docs/screenshots/08-lore-studio.png)

### 7. Album & Orang

Pilih tab **Album** di bilah bawah. Terdapat dua sub-tab:

- **Album**: daftar album beserta jumlah kenangan di dalamnya.
- **Orang**: daftar orang yang ditandai pada kenangan; bila belum ada akan muncul pesan *Belum ada orang*.

![Daftar Album](docs/screenshots/09-album.png)

![Daftar Orang](docs/screenshots/10-orang.png)

### 8. Teman / Cerita Bersama (Mutualan)

Pilih tab **Teman** di bilah bawah. Terdapat tiga sub-tab: **Cerita**, **Teman**, dan **Permintaan**.

- **Cerita**: linimasa cerita yang dibagikan antar teman (hanya tampil untuk teman yang sudah saling terhubung). Bisa memberikan *like* dan komentar, serta menghapus cerita milik sendiri. Ketuk **Bagikan Cerita** untuk membuat cerita baru (opsional foto + teks, lalu **Bagikan**).

![Tab Cerita bersama teman](docs/screenshots/11-teman-cerita.png)

- **Teman**: daftar teman yang sudah terhubung (dengan tombol hapus teman).

![Daftar Teman](docs/screenshots/12-teman-daftar.png)

- **Permintaan**: ketuk **Tambah Teman** lalu cari berdasarkan **email atau nama** (minimal 2 karakter) dan kirim permintaan. Di layar ini juga terlihat **Permintaan Masuk** untuk diterima/ditolak serta daftar **Terkirim** yang statusnya *Menunggu*.

![Tab Permintaan teman](docs/screenshots/13-teman-permintaan.png)

![Dialog Tambah Teman](docs/screenshots/14-tambah-teman.png)

![Dialog Bagikan Cerita](docs/screenshots/15-bagikan-cerita.png)

### 9. Kapsul Waktu

Dari Beranda, ketuk kartu **Kapsul Waktu**. Kapsul yang sudah dibuka menampilkan judul, isi pesan, dan tanggal dibukanya. Ketuk **Buat Kapsul** untuk menulis pesan baru, menentukan **tanggal dibuka**, lalu ketuk **Simpan**. Pesan baru hanya dapat dibuka setelah tanggal yang ditentukan tercapai.

![Daftar Kapsul Waktu](docs/screenshots/16-kapsul-waktu.png)

![Dialog membuat Kapsul Waktu baru](docs/screenshots/17-buat-kapsul.png)

### 10. Pengaturan & Tema

Pilih tab **Pengaturan** di bilah bawah. Di layar ini tersedia:

- Baris profil (ketuk untuk **Edit Profil**)
- **Tema** — pilih *Ikuti sistem*, *Terang*, atau *Gelap* (pilihan tersimpan di perangkat)
- **Pengingat harian kenangan** + **Waktu pengingat**
- **Kuota ilustrasi AI hari ini**
- **Keluar** dan **Hapus akun** (menghapus akun beserta seluruh datanya)

![Layar Pengaturan](docs/screenshots/18-pengaturan.png)

Ketuk baris **Tema** untuk membuka pilihan tema:

![Pilihan tema Terang / Gelap / Ikuti sistem](docs/screenshots/19-pilih-tema.png)

Contoh tampilan aplikasi dengan **Tema Gelap**:

![Tampilan Beranda dengan tema Gelap](docs/screenshots/20-tema-gelap.png)

### 11. Edit Profil

Ketuk baris profil pada Pengaturan untuk membuka **Edit Profil**. Di sini kamu dapat:

- Ketuk foto profil untuk mengganti **foto profil** dari galeri
- Mengubah **Nama** lalu ketuk **Simpan Nama**
- Mengubah **Kata Sandi** lewat tombol **Ganti Kata Sandi**

![Layar Edit Profil](docs/screenshots/21-edit-profil.png)

---

## Menjalankan dari Source

Butuh **Flutter SDK** dan **Node.js + MySQL**.

1. **Database & backend**
   ```bash
   cd server
   cp .env.example .env      # sesuaikan DB_USER, DB_PASS, JWT_SECRET (jangan commit .env)
   npm install
   npm run db:init
   npm start                 # berjalan di port 3000
   ```
   Pastikan database `lore_db` sudah dibuat dan MySQL aktif di port `3306`.

2. **Koneksi HP ↔ komputer**
   - **Lewat USB (paling stabil):** jalankan `adb reverse tcp:3000 tcp:3000`, lalu aplikasi akan memakai fallback `http://127.0.0.1:3000`.
   - **Lewat Wi-Fi:** HP dan komputer harus berada di jaringan yang sama, lalu sesuaikan `wifiApiBaseUrl` di `lib/core/network/api_client.dart` dengan IP komputer (`ipconfig`).
   - **Web debug:** `flutter build web --release` lalu `node web_server.js` (port `8080`, backend tetap di `localhost:3000`).

3. **Flutter**
   ```bash
   flutter pub get
   flutter run
   # atau build APK:
   flutter build apk --release
   ```

---

## Catatan Penting

- **Backend harus aktif** saat APK dipakai: tanpa MySQL + server Express, aplikasi tidak bisa login maupun memuat kenangan.
- Screenshot di atas menggunakan akun yang sudah terdaftar sebagai contoh penggunaan; data pribadi, token, dan kata sandi **tidak** disimpan di repositori ini.
- Berkas rahasia (`server/.env`), unggahan pengguna (`server/uploads/`), `node_modules/`, `build/`, dan file APK **tidak** diunggah ke GitHub.
- Progres pengembangan sebelumnya dapat dilihat di branch `lore-app`; versi lengkap dan final sudah digabungkan ke branch `main`.
