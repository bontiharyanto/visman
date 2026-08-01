# 📘 VisMan — User Guide

> Panduan penggunaan **Visitor Management System (VisMan)** untuk **end-user**: Receptionist, Host (karyawan tuan rumah), Security Officer, dan Visitor.
>
> Dokumen ini menjelaskan **cara menggunakan aplikasi sehari-hari** — bukan cara setup/deployment. Untuk deployment, lihat [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md).

---

## 📖 Daftar Isi

- [1. Overview & Role](#1-overview--role)
- [2. Panduan untuk Receptionist](#2-panduan-untuk-receptionist)
- [3. Panduan untuk Host (Karyawan)](#3-panduan-untuk-host-karyawan)
- [4. Panduan untuk Visitor](#4-panduan-untuk-visitor)
- [5. Panduan untuk Security Officer](#5-panduan-untuk-security-officer)
- [6. Panduan untuk Manager (Dashboard)](#6-panduan-untuk-manager-dashboard)
- [7. FAQ Umum](#7-faq-umum)
- [8. Troubleshooting End-User](#8-troubleshooting-end-user)
- [9. Kontak & Bantuan](#9-kontak--bantuan)

---

## 1. Overview & Role

VisMan memiliki **5 tipe pengguna** dengan fungsi berbeda:

| Role | Aplikasi yang Digunakan | Perangkat |
|---|---|---|
| 👩‍💼 **Receptionist** | Canvas App Front-Office | PC / Laptop / Tablet di meja depan |
| 👨‍💻 **Host / Karyawan** | Notifikasi Teams + email + web dashboard | Laptop, HP |
| 🚶 **Visitor** | Kiosk App (self check-in/out) | Tablet Kiosk di lobby |
| 🛡 **Security Officer** | Canvas App Front-Office (view-only) + badge scanner | Tablet / HP |
| 📊 **Manager / Executive** | Power BI Dashboard | Browser (Power BI web/mobile) |

### 1.1. Alur Kunjungan Standar

```text
┌───────────────────────────────────────────────────────────────────────────┐
│                                                                           │
│  1. Pre-Registration     2. Check-in           3. Meeting     4. Check-out│
│  (opsional)              (kiosk / receptionist)               (kiosk)     │
│                                                                           │
│  Host → email link       Visitor scan QR       Host dinotifikasi          │
│  Visitor isi form        atau input manual     via Teams + email          │
│  Otomatis buat Visit     Badge printed         Visitor tap "Check-out"    │
│  status "Scheduled"      status "Checked-in"   status "Completed"         │
│                                                                           │
└───────────────────────────────────────────────────────────────────────────┘
```

### 1.2. Login Pertama Kali

Semua aplikasi VisMan menggunakan **Single Sign-On (SSO)** dengan akun Microsoft 365 perusahaan.

**Langkah login:**
1. Buka aplikasi (Teams / Power Apps / Power BI).
2. Ketik email perusahaan `nama@perusahaan.com`.
3. Masukkan password → verifikasi MFA (Authenticator app / SMS).
4. Jika muncul prompt "Permissions requested" pertama kali → klik **Accept**.

> 💡 Untuk Visitor eksternal (tanpa akun M365), gunakan **Kiosk App** yang tidak butuh login.

---

## 2. Panduan untuk Receptionist

### 2.1. Membuka Aplikasi

**Opsi A — Via Teams (recommended):**
1. Buka **Microsoft Teams** di komputer resepsionis.
2. Klik menu **Apps** di sidebar kiri → cari **"VisMan Front-Office"**.
3. Pin ke sidebar supaya cepat diakses (klik kanan → **Pin**).

**Opsi B — Via browser:**
1. Buka [https://make.powerapps.com](https://make.powerapps.com) → **Apps** → **VisMan Front-Office**.
2. Bookmark URL supaya cepat diakses.

### 2.2. Mendaftarkan Visitor Baru (Walk-in)

Ketika visitor datang tanpa pre-registration:

1. Di halaman **Home**, klik tombol **➕ New Visitor**.
2. Isi form pendaftaran:
   - **Nama Lengkap** *(wajib)* — sesuai KTP/ID card
   - **Nomor HP** *(wajib)* — untuk notifikasi & kontak darurat
   - **Email** *(opsional)* — untuk kirim badge digital
   - **Perusahaan / Institusi**
   - **Nomor ID (KTP/SIM/Passport)** *(wajib)*
   - **Tujuan Kunjungan** — dropdown: Meeting, Interview, Delivery, Maintenance, Other
   - **Host** — pilih dari dropdown karyawan
   - **Estimasi Durasi** — 1 jam / 2 jam / setengah hari / seharian
3. Klik **📷 Take Photo** untuk ambil foto visitor (langsung dari webcam).
4. Klik **Save & Check-in**.
5. Sistem akan otomatis:
   - Membuat record di tabel **Visits**
   - Mengirim notifikasi Teams + email ke **Host**
   - Generate **QR code** untuk badge
   - Cetak badge (jika printer terhubung)

### 2.3. Mendaftarkan Visitor dengan Pre-Registration

Visitor yang sudah pre-registered lewat link Host akan muncul di section **"Scheduled Today"** di halaman Home.

1. Di section **Scheduled Today**, cari nama visitor.
2. Klik tombol **✓ Check-in** di baris visitor.
3. Verifikasi identitas dengan ID card fisik.
4. Ambil foto (jika belum ada) → klik **Save**.
5. Cetak badge → serahkan ke visitor.

> 💡 Data visitor yang sudah pre-registered tidak perlu diinput ulang, hanya verifikasi & foto.

### 2.4. Melihat Visitor Aktif

Section **"Active Visitors"** menampilkan semua visitor yang sedang di dalam gedung (status = `Checked-in`).

Kolom yang tampil:
- Foto & nama visitor
- Host & lokasi meeting
- Waktu check-in
- Durasi kunjungan (running clock)
- Tombol aksi: **📞 Call Host** | **🚪 Check-out**

### 2.5. Check-out Manual Visitor

Jika visitor lupa self check-out di kiosk:

1. Cari visitor di section **Active Visitors** (gunakan search bar).
2. Klik tombol **🚪 Check-out** di baris visitor.
3. Konfirmasi dialog "Are you sure?" → klik **Yes**.
4. Sistem update status ke `Completed` dan catat `CheckOutTime`.

### 2.6. Fitur Emergency (Panic Button)

Jika terjadi keadaan darurat (kebakaran, evakuasi, dll):

1. Klik tombol merah **🚨 EMERGENCY EVACUATION** di pojok kanan atas.
2. Konfirmasi dengan PIN admin (default: minta dari IT Admin).
3. Sistem akan:
   - Menampilkan **daftar lengkap semua visitor aktif** (untuk headcount)
   - Mengirim **SMS + email** ke semua Host: "Evacuate immediately"
   - Log event ke tabel **AuditLog**

### 2.7. Reprint Badge

Jika badge visitor hilang/rusak:

1. Cari visitor di **Active Visitors**.
2. Klik ikon **⋮** (more menu) → **Reprint Badge**.
3. Badge baru akan tercetak dengan **nomor badge baru** (badge lama otomatis di-void).

---

## 3. Panduan untuk Host (Karyawan)

### 3.1. Menerima Notifikasi Visitor Tiba

Saat visitor Anda check-in, Anda akan menerima **notifikasi otomatis** melalui:

**📧 Email:**
```text
Subject: Your visitor [Nama Visitor] has arrived
From: VisMan System <visman@perusahaan.com>

Halo [Nama Anda],
Visitor Anda telah tiba di lobby:
- Nama: [Nama Visitor]
- Perusahaan: [Perusahaan]
- Tujuan: [Tujuan]
- Waktu Check-in: [Timestamp]
- Ruang meeting: [Ruangan] (jika di-set)

[Tombol: View Details] [Tombol: I'm on my way]
```

**💬 Teams (adaptive card):**
Card interaktif muncul di chat pribadi bot "VisMan Notifier" dengan tombol:
- **✓ I'm on my way** → notif ke resepsionis "Host coming"
- **⏱ Delay 10 min** → notif ke resepsionis + visitor
- **📞 Call visitor** → panggilan Teams langsung ke HP visitor (via Cloud PBX)

### 3.2. Pre-Register Visitor (Sebelum Kedatangan)

Anda bisa mendaftarkan visitor **sebelum** mereka datang, sehingga proses check-in lebih cepat.

**Cara 1 — Via link web (paling mudah):**
1. Buka Portal VisMan: `https://visman.perusahaan.com/pre-register` *(tersedia mulai v1.1)*
2. Isi form data visitor + tanggal kunjungan.
3. Sistem otomatis kirim email ke visitor dengan **QR code** untuk kiosk.

**Cara 2 — Via Teams:**
1. Buka chat bot **"VisMan Assistant"** di Teams.
2. Ketik: `pre-register visitor`
3. Bot akan tanya data secara berurutan (nama, HP, tanggal, dll).
4. Selesai → bot kirim konfirmasi + QR code.

**Cara 3 — Via Outlook (calendar meeting):**
1. Buat meeting invite biasa dengan visitor sebagai external attendee.
2. Add **"VisMan Pre-Reg"** sebagai attendee tambahan.
3. VisMan otomatis buat record pre-registration dari meeting invite.

### 3.3. Melihat Riwayat Visitor Anda

1. Buka **VisMan Host Dashboard** (link di email signature Anda).
2. Section **"My Visitors"** menampilkan:
   - **Scheduled** — visitor yang akan datang
   - **Active** — visitor yang sedang di gedung untuk menemui Anda
   - **History** — 90 hari terakhir

Filter tersedia:
- Berdasarkan tanggal (custom range)
- Berdasarkan status (Scheduled / Active / Completed / No-show)

### 3.4. VIP Approval Workflow

Jika Anda mengundang **VIP visitor** (contoh: C-level, klien besar), sistem akan mem-trigger approval workflow:

1. Anda submit pre-registration dengan checkbox **"Mark as VIP"**.
2. Manager Anda dapat notifikasi Teams: "VIP visitor approval needed".
3. Setelah manager approve → visitor otomatis mendapat email dengan:
   - Undangan resmi (letterhead perusahaan)
   - QR code khusus (badge VIP dengan warna emas)
   - Info parking khusus (VIP lot)

---

## 4. Panduan untuk Visitor

### 4.1. Pre-Registration (dari Email Undangan)

Jika Anda menerima email undangan dengan link pre-registration:

1. Klik tombol **"Complete Pre-Registration"** di email.
2. Isi data yang diminta:
   - Konfirmasi nama & kontak
   - Nomor ID (KTP/SIM/Passport)
   - Upload foto (opsional, tapi mempercepat check-in)
   - Tandatangan digital untuk **Terms & Conditions** (NDA, house rules, dll)
3. Submit → Anda akan menerima **email konfirmasi** berisi:
   - QR code untuk kiosk check-in
   - Peta lokasi & instruksi parking
   - Nama Host + nomor kontak

### 4.2. Check-in di Lokasi (via Kiosk)

Sesampainya di lobby:

**Opsi A — Sudah pre-registered (paling cepat, ~30 detik):**
1. Datangi tablet kiosk di lobby (bertanda "Self Check-in").
2. Tap layar → pilih **"I have a QR code"**.
3. Arahkan QR code (dari email) ke kamera kiosk.
4. Kiosk otomatis load data Anda → tap **"Confirm & Check-in"**.
5. Ambil badge yang tercetak dari printer di samping kiosk.
6. Tunggu Host di lobby atau ikuti petunjuk staff.

**Opsi B — Walk-in (belum pre-registered):**
1. Datangi tablet kiosk → tap **"Walk-in Registration"**.
2. Isi form: nama, HP, ID number, perusahaan, tujuan, nama Host.
3. Ambil foto (kiosk pakai kamera depan).
4. Tap **"Submit"** → tunggu Host di-notify (~30 detik).
5. Ambil badge yang tercetak.

**Opsi C — Manual via Receptionist:**
Jika kiosk error atau Anda tidak familiar teknologi, minta bantuan Receptionist di meja depan.

### 4.3. Selama Kunjungan

- 🎫 **Selalu kenakan badge** yang terlihat (klip di baju/tali gantung leher).
- 🚫 Badge Anda hanya berlaku untuk **area tertentu** (lobby + ruang meeting). Area terbatas ada di dalam.
- 📶 **WiFi Guest** tersedia — SSID: `PT-Perusahaan-Guest`, Password: tanya Host / cek badge belakang.
- 🚨 Jika terjadi **evakuasi**, ikuti staff berseragam ke titik kumpul di [lokasi].

### 4.4. Check-out (Meninggalkan Gedung)

1. Kembalikan diri ke **kiosk lobby**.
2. Tap **"Check-out"**.
3. Scan QR code di badge Anda (di depan kiosk).
4. Layar akan menampilkan: **"Thank you for visiting! Please return your badge."**
5. Masukkan badge fisik ke **kotak return** di samping kiosk.
6. (Opsional) Isi survey feedback 3 pertanyaan singkat.

> ⚠️ **PENTING**: Jika Anda **tidak check-out**, sistem otomatis check-out Anda pukul **22:00** malam. Namun ini memicu alert Security & data kunjungan Anda akan ditandai `Auto-checkout` (kurang akurat untuk laporan).

---

## 5. Panduan untuk Security Officer

### 5.1. Verifikasi Badge Visitor

Saat melihat visitor di area sensitif:

1. Buka **VisMan Front-Office** app di HP/tablet security.
2. Tap ikon **📷 Scan Badge** di header.
3. Scan QR code di badge visitor.
4. Layar akan menampilkan:
   - Foto & nama visitor ✅ (harus match dengan orang di depan)
   - Nama Host & lokasi meeting yang diizinkan
   - Waktu check-in & durasi (running)
   - Status badge (Valid / Expired / Void)

**Jika badge invalid:**
- ❌ **Expired** — visitor sudah check-out. Escort keluar gedung.
- ❌ **Void** — badge dicabut Admin (misal: pelanggaran). Escort keluar + laporkan.
- ⚠️ **Wrong area** — visitor di zona yang tidak diizinkan. Antar ke area yang benar.

### 5.2. Visitor Log (untuk Investigasi)

Untuk laporan security atau audit:

1. Menu **Reports** → **Visitor Log**.
2. Filter berdasarkan:
   - Tanggal (single day / range)
   - Nama visitor
   - Nama Host
   - Perusahaan
3. Export ke **PDF** atau **Excel** untuk arsip.

### 5.3. Emergency Headcount

Saat evakuasi:

1. Buka **VisMan Front-Office** → menu **🚨 Emergency**.
2. Tap **"Print Evacuation List"** — sistem cetak daftar semua visitor aktif dengan foto.
3. Bawa daftar ke titik kumpul untuk headcount.
4. Setelah semua visitor teridentifikasi, tap **"All Visitors Accounted For"**.

---

## 6. Panduan untuk Manager (Dashboard)

### 6.1. Akses Power BI Dashboard

1. Buka [https://app.powerbi.com](https://app.powerbi.com) atau app **Power BI Mobile**.
2. Menu **Workspaces** → **VisMan Analytics**.
3. Buka dashboard **"VisMan Executive Dashboard"**.

### 6.2. 5 Report Pages

| Halaman | Isi | Untuk Siapa |
|---|---|---|
| **Overview** | KPI kunjungan hari ini, minggu, bulan | Semua manager |
| **Trends** | Grafik tren kunjungan 12 bulan terakhir | Executive |
| **By Department** | Breakdown visitor per departemen host | HR & Ops |
| **Security** | Insiden, no-show, badge void | Security Head |
| **Compliance** | Audit log, NDA signed rate | Legal & Compliance |

### 6.3. Set Alert Otomatis

1. Buka halaman **Overview**.
2. Klik tile **"Active Visitors Now"** → menu **⋮** → **Set Alert**.
3. Contoh alert:
   - Kirim email jika visitor aktif > 100 orang (kapasitas overload)
   - Kirim Teams notif jika `No-show rate` > 20% dalam 1 minggu

### 6.4. Export Report

Setiap halaman dashboard bisa di-export:
- **📄 PDF** — untuk laporan bulanan ke direksi
- **📊 Excel** — untuk analisis lanjutan
- **📧 Subscribe** — dashboard otomatis dikirim email tiap Senin pagi

---

## 7. FAQ Umum

<details>
<summary><strong>Q1: Data visitor saya aman? Ada di mana disimpan?</strong></summary>

Data disimpan di **Microsoft Dataverse** (cloud terenkripsi) di region [Southeast Asia / sesuai kebijakan]. Data mengikuti kebijakan **Privacy Policy** perusahaan dan **UU PDP Indonesia**.

- Retensi data: **2 tahun** untuk record kunjungan, **7 hari** untuk foto (kecuali VIP).
- Data bisa di-request untuk dihapus (right to be forgotten) via email `privacy@perusahaan.com`.
</details>

<details>
<summary><strong>Q2: Apakah visitor asing (WNA) bisa pre-registration?</strong></summary>

Ya. Form pre-registration mendukung input **Passport Number** dan tersedia dalam **Bahasa Inggris** (toggle di pojok kanan atas form).

Mulai v1.1, akan ada juga bahasa: Mandarin, Jepang, Arab.
</details>

<details>
<summary><strong>Q3: Bagaimana jika saya (Host) sedang cuti/tidak masuk?</strong></summary>

Setup **Delegated Host** di **VisMan Host Dashboard** → **Settings** → **Out of Office**.

Selama periode cuti, notifikasi visitor Anda akan **auto-forward** ke Delegated Host yang Anda tunjuk.
</details>

<details>
<summary><strong>Q4: Bisa integrasi dengan sistem akses pintu (turnstile / access card)?</strong></summary>

Ya, tersedia via **Power Automate custom connector** ke:
- HID Origo
- Suprema BioStar
- Nedap AEOS
- Salto KS

Hubungi IT Admin untuk konfigurasi (lihat [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) Section 6.2).
</details>

<details>
<summary><strong>Q5: Berapa lama badge visitor berlaku?</strong></summary>

Default: **8 jam** dari waktu check-in (sesuai jam kerja).

Untuk kunjungan multi-day (contoh: konsultan yang datang 3 hari berturut), badge bisa di-**extend** oleh Host via Host Dashboard → **My Visitors** → pilih visitor → **Extend Validity**.
</details>

<details>
<summary><strong>Q6: Bagaimana jika printer badge rusak?</strong></summary>

Sistem otomatis fallback ke **badge digital**:
- Visitor menerima **QR code badge di email** (di HP).
- Security bisa scan QR code langsung dari layar HP visitor.

Untuk badge fisik darurat, gunakan **badge kertas manual** (template tersedia di [`docs/templates/manual-badge.pdf`](./templates/manual-badge.pdf)).
</details>

<details>
<summary><strong>Q7: Kiosk error / hang, apa yang harus dilakukan?</strong></summary>

**Untuk Visitor:**
- Datangi Receptionist di meja depan untuk check-in manual.

**Untuk Receptionist:**
1. Restart kiosk: tekan tombol power tablet **10 detik** → tunggu 30 detik → nyalakan.
2. Jika masih error setelah restart, hubungi IT Support di ext. 2000.
</details>

---

## 8. Troubleshooting End-User

### 8.1. "Aplikasi tidak bisa dibuka / white screen"

**Kemungkinan penyebab & solusi:**
- **Cache Power Apps** rusak → tutup app → buka `Settings` di Power Apps mobile → **Clear cache**.
- **Session expired** → sign out & sign in ulang.
- **Network issue** → cek WiFi/internet.

### 8.2. "Foto tidak bisa diambil"

- Pastikan **camera permission** sudah di-allow untuk Power Apps.
- Cek: `iOS Settings` → `Power Apps` → **Camera: ON**.
- Untuk Android: `Settings` → `Apps` → `Power Apps` → **Permissions** → **Camera: Allow**.

### 8.3. "QR code tidak bisa di-scan"

- Bersihkan lensa kamera.
- Pastikan pencahayaan cukup.
- Kalau QR code di email — tampilkan di layar dengan brightness maksimal.
- Kalau tetap gagal — masukkan **kode manual 6 digit** yang tertera di bawah QR code.

### 8.4. "Notifikasi Teams tidak muncul (Host)"

- Cek di Teams: `Settings` → `Notifications` → **VisMan Notifier** harus enabled.
- Cek juga status Anda di Teams jangan **Do Not Disturb**.
- Sebagai fallback, sistem juga kirim email — cek inbox Anda.

### 8.5. "Badge tidak tercetak"

**Untuk Receptionist:**
1. Cek printer nyala & terhubung.
2. Cek antrian print di komputer resepsionis.
3. Manual reprint: cari visitor di app → menu **⋮** → **Reprint Badge**.
4. Jika masih gagal, gunakan badge digital (kirim QR ke email visitor).

---

## 9. Kontak & Bantuan

### 9.1. Support Level 1 (Pertanyaan Umum & How-to)

| Channel | Kontak | Response Time |
|---|---|---|
| 💬 Teams chat | Bot **"VisMan Assistant"** | Instant (24/7 bot) |
| 📧 Email | `visman-support@perusahaan.com` | 4 jam kerja |
| ☎️ Telepon | Ext. **2000** (IT Helpdesk) | Real-time (Senin–Jumat, 08:00–17:00) |

### 9.2. Support Level 2 (Technical Issue)

Untuk error teknis (aplikasi crash, data tidak muncul, printer error):
- Email: `it-support@perusahaan.com`
- Sertakan **screenshot error** + waktu kejadian + nama akun Anda

### 9.3. Support Level 3 (Escalation Manager)

Untuk isu urgent (system down, data breach):
- Email: `it-manager@perusahaan.com`
- Telepon darurat: **[nomor manager IT]**

### 9.4. Feedback & Feature Request

Kami menerima masukan Anda untuk pengembangan VisMan versi berikutnya:
- 📝 Form feedback: [https://forms.office.com/r/visman-feedback](https://forms.office.com/r/visman-feedback)
- 💬 Slack channel: `#visman-users`

---

## 📚 Dokumentasi Terkait

- [`README.md`](../README.md) — Overview project
- [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Struktur data (untuk developer)
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup & deployment
- [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) — Blueprint Canvas App Front-Office
- [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md) — Blueprint Kiosk App
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — Blueprint automation flows
- [`POWER_BI_DASHBOARD.md`](./POWER_BI_DASHBOARD.md) — Blueprint dashboard

---

**Versi Dokumen**: 1.0
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: IT Department — VisMan Product Owner
