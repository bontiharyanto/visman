# 🗄️ VisMan — Database Schema

> Dokumen ini menjelaskan **skema data** untuk aplikasi **Visitor Management System (VisMan)** yang dibangun di atas **Microsoft Dataverse** (rekomendasi) atau **SharePoint List** (alternatif low-cost).
>
> Semua tabel dirancang untuk mendukung fitur inti: registrasi visitor, notifikasi host, check-in / check-out via QR Code, blacklist, dan audit log.

---

## 📖 Daftar Isi

- [Konvensi Penamaan](#-konvensi-penamaan)
- [Diagram Relasi Entitas (ERD)](#-diagram-relasi-entitas-erd)
- [Ringkasan Tabel](#-ringkasan-tabel)
- [Detail Skema Tabel](#-detail-skema-tabel)
  - [1. Visitors](#1-visitors)
  - [2. Hosts](#2-hosts)
  - [3. Visits](#3-visits)
  - [4. Badges](#4-badges)
  - [5. Logs](#5-logs)
  - [6. Blacklist](#6-blacklist)
  - [7. Locations *(opsional)*](#7-locations-opsional)
- [Enumerasi (Choice / Option Set)](#-enumerasi-choice--option-set)
- [Indeks & Delegasi](#-indeks--delegasi)
- [Catatan Implementasi SharePoint List](#-catatan-implementasi-sharepoint-list)

---

## 📐 Konvensi Penamaan

| Aspek | Konvensi | Contoh |
|---|---|---|
| **Nama Tabel** | `PascalCase`, plural | `Visitors`, `Visits` |
| **Nama Kolom** | `camelCase` (Dataverse: `PascalCase`) | `visitorName` / `VisitorName` |
| **Primary Key** | `{tabel}Id` (GUID untuk Dataverse) | `visitorId`, `visitId` |
| **Foreign Key** | `{tabel_referensi}Id` | `hostId`, `visitorId` |
| **Field Timestamp** | Suffix `At` untuk `DateTime` | `createdAt`, `checkInAt` |
| **Field Boolean** | Prefix `is` | `isActive`, `isBlacklisted` |
| **Field Choice** | Suffix `Status` / `Type` | `visitStatus`, `badgeType` |

> **Catatan**: Dataverse otomatis menambahkan kolom sistem `createdon`, `modifiedon`, `createdby`, `modifiedby`, `ownerid` — tidak perlu didefinisikan manual.

---

## 🧩 Diagram Relasi Entitas (ERD)

```
┌─────────────────┐         ┌─────────────────┐         ┌─────────────────┐
│                 │  N   1  │                 │  1   N  │                 │
│    Visitors     │◄────────┤     Visits      ├────────►│     Hosts       │
│                 │         │                 │         │                 │
└────────┬────────┘         └────────┬────────┘         └─────────────────┘
         │                           │
         │ 1                         │ 1
         │                           │
         │ N                         │ 1
         ▼                           ▼
┌─────────────────┐         ┌─────────────────┐
│                 │         │                 │
│    Blacklist    │         │     Badges      │
│                 │         │                 │
└─────────────────┘         └────────┬────────┘
                                     │
                                     │ 1
                                     │
                                     │ N
                                     ▼
                            ┌─────────────────┐
                            │                 │
                            │      Logs       │
                            │  (Audit Trail)  │
                            │                 │
                            └─────────────────┘
```

**Relasi utama**:

- Satu **Visitor** dapat memiliki banyak **Visits** (1 : N).
- Satu **Host** dapat menerima banyak **Visits** (1 : N).
- Satu **Visit** menghasilkan tepat satu **Badge** aktif (1 : 1).
- Satu **Badge** dapat menghasilkan banyak **Logs** (check-in, check-out, print, dsb.) (1 : N).
- Satu **Visitor** dapat memiliki satu entri **Blacklist** aktif (1 : 0..1).
- *(opsional)* Setiap **Visit** dapat dikaitkan dengan sebuah **Location** (meeting room, area).

---

## 📋 Ringkasan Tabel

| # | Nama Tabel | Fungsi | Estimasi Volume/Bulan |
|---|---|---|---|
| 1 | **Visitors** | Master data tamu (identitas dasar) | ~500 – 2.000 rows |
| 2 | **Hosts** | Master data karyawan yang menerima tamu | ~100 – 500 rows *(statis)* |
| 3 | **Visits** | Transaksi kunjungan | ~1.000 – 5.000 rows |
| 4 | **Badges** | Data badge fisik/virtual dengan QR | ~1.000 – 5.000 rows |
| 5 | **Logs** | Audit trail semua aksi (scan, print) | ~5.000 – 20.000 rows |
| 6 | **Blacklist** | Daftar visitor yang ditolak | ~10 – 50 rows |
| 7 | **Locations** *(opsional)* | Master data ruangan/area | ~10 – 100 rows *(statis)* |

---

## 📊 Detail Skema Tabel

### 1. Visitors

Menyimpan **data master tamu** yang pernah / akan berkunjung.

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `visitorId` | **GUID** *(PK, auto)* | Primary Key unik untuk setiap visitor. |
| `fullName` | **Text (150)** | Nama lengkap visitor. **Wajib**. |
| `identityType` | **Choice** | Jenis identitas: `KTP`, `SIM`, `Passport`, `Other`. |
| `identityNumber` | **Text (50)** | Nomor identitas (KTP/SIM/Passport). *Sebaiknya di-hash / masked untuk PII.* |
| `email` | **Email** | Email visitor untuk konfirmasi pre-registration. |
| `phone` | **Phone Number** | Nomor telepon aktif (WhatsApp). |
| `company` | **Text (100)** | Nama perusahaan / instansi asal. |
| `photoUrl` | **URL / Image** | URL foto visitor (hasil kamera check-in). |
| `isBlacklisted` | **Yes/No** | Flag apakah visitor sedang dalam blacklist. Default: `No`. |
| `preferredLanguage` | **Choice** | `id-ID`, `en-US`. Default: `id-ID`. |
| `createdAt` | **DateTime** | Timestamp registrasi pertama. |
| `modifiedAt` | **DateTime** | Timestamp perubahan terakhir. |

> 🔒 **Catatan Privasi (PII)**: `identityNumber`, `email`, dan `phone` merupakan data pribadi. Terapkan **field-level security** di Dataverse dan konfigurasi **data retention policy** sesuai kebijakan (misal: hapus setelah 90 hari sejak `lastVisitAt`).

---

### 2. Hosts

Menyimpan **data master karyawan** yang berhak menerima tamu. Idealnya disinkronkan dengan **Azure AD / Entra ID**.

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `hostId` | **GUID** *(PK, auto)* | Primary Key unik. |
| `azureAdObjectId` | **Text (100)** | Object ID di Azure AD untuk sinkronisasi. |
| `fullName` | **Text (150)** | Nama lengkap host. **Wajib**. |
| `email` | **Email** | Email kantor (untuk notifikasi). **Wajib**. |
| `department` | **Text (100)** | Departemen / Divisi. |
| `jobTitle` | **Text (100)** | Jabatan. |
| `phoneExtension` | **Text (20)** | Nomor extension internal. |
| `officeLocation` | **Text (100)** | Lokasi kantor / lantai / ruangan. |
| `teamsUserId` | **Text (100)** | ID Teams untuk mention di notifikasi. |
| `canReceiveVip` | **Yes/No** | Apakah host berwenang menerima tamu VIP. Default: `No`. |
| `isActive` | **Yes/No** | Status aktif host. Default: `Yes`. |
| `createdAt` | **DateTime** | Timestamp pembuatan record. |
| `modifiedAt` | **DateTime** | Timestamp perubahan terakhir. |

---

### 3. Visits

Tabel **transaksi utama** yang mencatat setiap kunjungan.

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `visitId` | **GUID** *(PK, auto)* | Primary Key unik untuk setiap kunjungan. |
| `visitCode` | **Text (20)** | Kode kunjungan human-readable (mis. `VIS-2026-000123`). Auto-generate. |
| `visitorId` | **Lookup → Visitors** | Foreign Key ke tabel `Visitors`. **Wajib**. |
| `hostId` | **Lookup → Hosts** | Foreign Key ke tabel `Hosts`. **Wajib**. |
| `visitPurpose` | **Choice** | Tujuan kunjungan: `Meeting`, `Interview`, `Delivery`, `Vendor`, `Audit`, `Other`. |
| `visitNotes` | **Multiline Text** | Catatan tambahan (agenda, referensi PO, dll). |
| `scheduledAt` | **DateTime** | Jadwal kunjungan (untuk pre-registration). Boleh kosong untuk walk-in. |
| `checkInAt` | **DateTime** | Waktu aktual visitor check-in (scan QR pertama). |
| `checkOutAt` | **DateTime** | Waktu aktual visitor check-out. |
| `durationMinutes` | **Number (Integer)** | Durasi kunjungan (dihitung otomatis: `checkOutAt - checkInAt`). |
| `visitStatus` | **Choice** | `Scheduled`, `CheckedIn`, `CheckedOut`, `Cancelled`, `NoShow`. Default: `Scheduled`. |
| `visitType` | **Choice** | `WalkIn`, `PreRegistered`, `VIP`. Default: `WalkIn`. |
| `approvalStatus` | **Choice** | `NotRequired`, `Pending`, `Approved`, `Rejected`. Default: `NotRequired`. |
| `approvedBy` | **Lookup → Hosts** | Host / approver yang menyetujui (untuk VIP). |
| `locationId` | **Lookup → Locations** | *(opsional)* Ruangan / area tujuan. |
| `createdAt` | **DateTime** | Timestamp record dibuat. |
| `modifiedAt` | **DateTime** | Timestamp perubahan terakhir. |

> 💡 **Tip Power Fx**: Gunakan formula berikut pada `OnSuccess` form registrasi untuk generate `visitCode`:
>
> ```powerappsfl
> "VIS-" & Text(Year(Now()), "[$-en-US]0000") & "-" &
> Text(CountRows(Filter(Visits, Year(createdAt) = Year(Now()))) + 1, "[$-en-US]000000")
> ```

---

### 4. Badges

Menyimpan **badge tamu** (fisik atau virtual) beserta QR Code-nya.

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `badgeId` | **GUID** *(PK, auto)* | Primary Key unik. |
| `badgeCode` | **Text (30)** | Kode badge unik (mis. `BDG-000123`). Digunakan sebagai payload QR. **Wajib, Unique**. |
| `visitId` | **Lookup → Visits** | Foreign Key ke tabel `Visits`. **Wajib, Unique** (1:1). |
| `qrCodeUrl` | **URL / Image** | URL gambar QR Code (hasil generate Power Automate). |
| `badgeType` | **Choice** | `Physical`, `Digital`. Default: `Digital`. |
| `badgeStatus` | **Choice** | `Active`, `Used`, `Expired`, `Revoked`. Default: `Active`. |
| `issuedAt` | **DateTime** | Timestamp badge diterbitkan. |
| `expiresAt` | **DateTime** | Kapan badge kadaluarsa (mis. akhir hari kerja). |
| `printedAt` | **DateTime** | Timestamp badge dicetak (nullable). |
| `revokedReason` | **Text (250)** | Alasan pencabutan (nullable). |
| `createdAt` | **DateTime** | Timestamp record dibuat. |
| `modifiedAt` | **DateTime** | Timestamp perubahan terakhir. |

> 🔐 **Keamanan QR**: Jangan mengekspos `badgeId` (GUID) langsung sebagai payload QR. Gunakan `badgeCode` acak yang tidak dapat ditebak (mis. hasil `GUID()` di-hash dengan HMAC + rotasi kunci berkala).

---

### 5. Logs

Tabel **audit trail** untuk semua aksi terkait badge & visit (scan, print, revoke).

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `logId` | **GUID** *(PK, auto)* | Primary Key unik. |
| `badgeId` | **Lookup → Badges** | Foreign Key ke tabel `Badges`. |
| `visitId` | **Lookup → Visits** | Foreign Key ke tabel `Visits` (redundant tapi mempercepat query). |
| `actionType` | **Choice** | `CheckIn`, `CheckOut`, `BadgePrint`, `BadgeRevoke`, `ManualOverride`, `NotificationSent`. **Wajib**. |
| `actionAt` | **DateTime** | Timestamp kejadian. **Wajib**. |
| `performedByEmail` | **Email** | Email user yang mengeksekusi aksi (resepsionis / host / system). |
| `deviceInfo` | **Text (250)** | Info device (mis. `Tablet-Reception-01`, `Teams-Bot`). |
| `ipAddress` | **Text (45)** | IP address sumber (IPv4/IPv6). |
| `notes` | **Multiline Text** | Catatan bebas (mis. alasan manual override). |
| `createdAt` | **DateTime** | Timestamp record dibuat (biasanya = `actionAt`). |

> 📌 **Best Practice**: Tabel Logs bersifat **append-only**. Set izin Dataverse: `Create` = `User`, `Update / Delete` = `None` untuk semua role kecuali `System Administrator`.

---

### 6. Blacklist

Daftar **visitor yang ditolak** karena riwayat pelanggaran atau alasan keamanan.

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `blacklistId` | **GUID** *(PK, auto)* | Primary Key unik. |
| `visitorId` | **Lookup → Visitors** | Foreign Key ke tabel `Visitors`. **Wajib, Unique**. |
| `reason` | **Multiline Text** | Alasan blacklist. **Wajib**. |
| `severity` | **Choice** | `Low`, `Medium`, `High`, `Critical`. Default: `Medium`. |
| `startAt` | **DateTime** | Awal masa blacklist. **Wajib**. |
| `endAt` | **DateTime** | Akhir masa blacklist (nullable = permanen). |
| `addedByEmail` | **Email** | Email admin yang menambahkan. **Wajib**. |
| `isActive` | **Yes/No** | Status aktif. Auto-toggle berdasarkan `endAt` via Flow. |
| `createdAt` | **DateTime** | Timestamp record dibuat. |
| `modifiedAt` | **DateTime** | Timestamp perubahan terakhir. |

---

### 7. Locations *(opsional)*

Menyimpan **master data ruangan / area** untuk fitur "Restricted Area Access".

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `locationId` | **GUID** *(PK, auto)* | Primary Key unik. |
| `locationCode` | **Text (20)** | Kode singkat (mis. `MTG-01`, `LAB-A`). **Unique**. |
| `locationName` | **Text (100)** | Nama ruangan / area. **Wajib**. |
| `building` | **Text (50)** | Nama gedung. |
| `floor` | **Text (20)** | Lantai. |
| `capacity` | **Number (Integer)** | Kapasitas maksimum orang. |
| `isRestricted` | **Yes/No** | Butuh approval khusus untuk akses. Default: `No`. |
| `isActive` | **Yes/No** | Status aktif. Default: `Yes`. |
| `createdAt` | **DateTime** | Timestamp record dibuat. |
| `modifiedAt` | **DateTime** | Timestamp perubahan terakhir. |

---

## 🎨 Enumerasi (Choice / Option Set)

Tabel di bawah ini menyajikan definisi **Global Choice** (di Dataverse) yang dipakai lintas tabel.

### `visitStatus`

| Value | Label | Warna UI (referensi) | Deskripsi |
|---|---|---|---|
| `100000001` | Scheduled | 🔵 `#0078D4` | Kunjungan sudah terjadwal, belum check-in. |
| `100000002` | CheckedIn | 🟢 `#107C10` | Visitor sudah tiba dan check-in. |
| `100000003` | CheckedOut | ⚫ `#605E5C` | Visitor sudah pulang. |
| `100000004` | Cancelled | 🟡 `#F7630C` | Kunjungan dibatalkan. |
| `100000005` | NoShow | 🔴 `#D13438` | Visitor tidak datang sampai batas waktu. |

### `visitType`

| Value | Label | Deskripsi |
|---|---|---|
| `100000001` | WalkIn | Datang tanpa jadwal sebelumnya. |
| `100000002` | PreRegistered | Sudah didaftarkan sebelumnya (via link publik / host). |
| `100000003` | VIP | Tamu VIP dengan flow approval khusus. |

### `approvalStatus`

| Value | Label | Deskripsi |
|---|---|---|
| `100000001` | NotRequired | Tidak perlu approval. |
| `100000002` | Pending | Menunggu approval. |
| `100000003` | Approved | Sudah disetujui. |
| `100000004` | Rejected | Ditolak. |

### `badgeStatus`

| Value | Label | Deskripsi |
|---|---|---|
| `100000001` | Active | Aktif dan bisa dipakai check-in. |
| `100000002` | Used | Sudah dipakai untuk check-in. |
| `100000003` | Expired | Kadaluarsa (lewat `expiresAt`). |
| `100000004` | Revoked | Dicabut manual oleh security. |

### `actionType` (Logs)

| Value | Label | Deskripsi |
|---|---|---|
| `100000001` | CheckIn | Visitor check-in via scan QR. |
| `100000002` | CheckOut | Visitor check-out via scan QR. |
| `100000003` | BadgePrint | Badge dicetak. |
| `100000004` | BadgeRevoke | Badge dicabut. |
| `100000005` | ManualOverride | Aksi manual oleh security. |
| `100000006` | NotificationSent | Notifikasi terkirim ke host. |

---

## 🚀 Indeks & Delegasi

Untuk memastikan performa Canvas App tetap cepat & **bebas *delegation warning***, buat **Alternate Key / Index** pada kolom berikut:

| Tabel | Kolom | Alasan |
|---|---|---|
| `Visitors` | `identityNumber`, `email` | Pencarian visitor pada saat walk-in / duplicate check. |
| `Hosts` | `email`, `azureAdObjectId` | Lookup cepat saat form registrasi. |
| `Visits` | `visitCode`, `visitStatus`, `checkInAt` | Filter dashboard "visitor aktif hari ini". |
| `Badges` | `badgeCode` | Scan QR (harus < 500ms). |
| `Logs` | `visitId`, `actionAt` | Query audit trail per visit. |
| `Blacklist` | `visitorId`, `isActive` | Cek cepat saat registrasi. |

> ⚠️ **Delegable Functions** yang aman di Dataverse: `Filter`, `Search`, `LookUp`, `Sort`, `SortByColumns`. Hindari `CountRows` tanpa filter pada dataset besar (pakai `First(Sort(...))` + `RecordNumber` pattern).

---

## 📝 Catatan Implementasi SharePoint List

Jika **Dataverse belum tersedia** (lisensi terbatas), skema ini dapat diimplementasikan sebagai **SharePoint List** dengan penyesuaian berikut:

| Aspek | Dataverse | SharePoint List |
|---|---|---|
| **Primary Key** | GUID otomatis (`{tabel}Id`) | Kolom `ID` (integer auto-increment) |
| **Lookup** | `Lookup` column native | `Lookup` column ke list lain (max 12 lookup per list) |
| **Choice** | Global / Local Option Set | Choice column (per list, tidak reusable) |
| **Relasi 1:N** | Native relationship | Manual via Lookup column |
| **Field-level security** | Native | Terbatas (workaround via View + Permission) |
| **Delegasi Power Apps** | Excellent | Terbatas: `Filter`, `Search`, `LookUp`, `Sort` (max 2.000 rows tanpa index) |
| **Audit log otomatis** | Native | Perlu manual via versioning + Power Automate |

**Rekomendasi**: Untuk deployment > 5.000 kunjungan/bulan, **gunakan Dataverse** demi skalabilitas dan keamanan yang lebih baik.

---

<p align="center">
  <sub>📄 Dokumen ini adalah bagian dari <strong>VisMan — Visitor Management System</strong>.</sub><br/>
  <sub>Lihat juga: <a href="./README.md">README.md</a></sub>
</p>
