# 🛠 VisMan — Admin Setup Guide

> Panduan lengkap **step-by-step** untuk **IT Administrator / Power Platform Admin** dalam melakukan deployment VisMan dari nol hingga **live di production**.
>
> Ikuti panduan ini secara berurutan. Total estimasi waktu setup: **4–8 jam kerja** untuk single environment (belum termasuk data seeding & training).

---

## 📖 Daftar Isi

- [1. Overview & Prasyarat](#1-overview--prasyarat)
- [2. Phase 1 — Environment Setup](#2-phase-1--environment-setup)
- [3. Phase 2 — Data Layer (Dataverse)](#3-phase-2--data-layer-dataverse)
- [4. Phase 3 — Power Automate Flows](#4-phase-3--power-automate-flows)
- [5. Phase 4 — Canvas Apps](#5-phase-4--canvas-apps)
- [6. Phase 5 — Power BI Dashboard](#6-phase-5--power-bi-dashboard)
- [7. Phase 6 — Device Setup](#7-phase-6--device-setup)
- [8. Phase 7 — User Onboarding](#8-phase-7--user-onboarding)
- [9. Phase 8 — Go-Live Checklist](#9-phase-8--go-live-checklist)
- [10. Ongoing Operations](#10-ongoing-operations)
- [11. Multi-Environment (Dev / UAT / Prod)](#11-multi-environment-dev--uat--prod)
- [12. Security & Compliance](#12-security--compliance)
- [13. Troubleshooting](#13-troubleshooting)
- [14. Support Escalation Matrix](#14-support-escalation-matrix)

---

## 1. Overview & Prasyarat

### 1.1. Alur Deployment Ringkas

```
┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐
│Phase 1  │→ │Phase 2  │→ │Phase 3  │→ │Phase 4  │→ │Phase 5  │→ │Phase 6+ │
│Env      │  │Data     │  │Flows    │  │Canvas   │  │Power BI │  │Device + │
│Setup    │  │Layer    │  │         │  │Apps     │  │         │  │Users    │
└─────────┘  └─────────┘  └─────────┘  └─────────┘  └─────────┘  └─────────┘
   30 min      1 h          1 h         1 h          1 h          2 h
```

### 1.2. Lisensi yang Dibutuhkan

| Lisensi | Kuantitas Minimum | Harga (indikatif) | Diperlukan Untuk |
|---|---|---|---|
| **Microsoft 365** (any SKU dengan Teams + Outlook) | Semua user | *sudah ada* | Notifikasi Host |
| **Power Apps per user** *(atau per app)* | 1× admin + resepsionis + host dashboard | ~$20/user/bulan | Canvas Apps |
| **Power Automate Premium** *(jika pakai Dataverse)* | 1× admin | ~$15/user/bulan | Cloud Flows |
| **Dataverse database capacity** | Min. 1 GB | Termasuk di Power Apps | Data storage |
| **Power BI Pro / PPU** | Untuk viewer dashboard | ~$10/user/bulan | Dashboard sharing |
| **Universal Print** *(opsional)* | 1× admin | ~$5/user/bulan | Cetak badge |
| **Intune / MEM** *(untuk kiosk)* | Per device kiosk | ~$8/device/bulan | Kiosk mode management |

> 💡 **Cost Optimization**: Untuk deployment kecil (<1.000 visitor/bulan), pertimbangkan **SharePoint List** sebagai data source (tidak butuh Power Automate Premium).

### 1.3. Role & Akses yang Diperlukan

Sebelum mulai, pastikan admin memiliki role berikut:

| Portal | Role |
|---|---|
| Microsoft 365 Admin Center | **Global Administrator** atau **Application Administrator** |
| Power Platform Admin Center | **Power Platform Administrator** |
| Azure AD (Entra ID) | **Groups Administrator** (untuk buat security group) |
| Power BI Service | **Fabric Administrator** atau **Power BI Administrator** |

### 1.4. Prasyarat Teknis Lain

- 🌐 **Koneksi internet** stabil (min. 20 Mbps) di lokasi resepsionis & kiosk
- 📱 **Device tablet** minimum: 10" screen, camera 5MP+, RAM 3GB+, OS Android 10+ / iPadOS 15+ / Windows 11
- 🖨 **Printer** (opsional, jika cetak badge fisik): support Universal Print atau IPP protocol
- 🔒 **Domain email** perusahaan sudah verified di Microsoft 365
- 📞 **Kontak vendor** printer & MDM untuk troubleshooting hardware

---

## 2. Phase 1 — Environment Setup

**Estimasi**: 30 menit

### 2.1. Buat Power Platform Environment

1. Buka [**Power Platform Admin Center**](https://admin.powerplatform.microsoft.com/)
2. **Environments** → **+ New**
3. Isi field:
   | Field | Value |
   |---|---|
   | **Name** | `VisMan - Production` *(atau `VisMan - Dev` untuk dev)* |
   | **Type** | `Production` |
   | **Region** | `Asia` (pilih terdekat dengan user) |
   | **Purpose** | `Visitor Management System deployment` |
   | **Language** | `English` + secondary `Bahasa Indonesia` |
   | **Currency** | `IDR - Indonesian Rupiah` |
   | **Add Dataverse data store** | ✅ **Yes** |
4. Klik **Save** dan tunggu ~10 menit sampai environment provisioning selesai.

### 2.2. Verifikasi Dataverse

1. Buka environment yang baru dibuat.
2. Klik **Settings** → **Resources** → **Dynamics 365 apps** — pastikan Dataverse aktif.
3. Note: **Environment URL** (format: `https://<orgname>.crm5.dynamics.com`) — dibutuhkan nanti.

### 2.3. Buat Security Groups di Azure AD

Di [Azure AD Portal](https://entra.microsoft.com/) → **Groups** → **New group**:

| Group Name | Type | Anggota |
|---|---|---|
| `VisMan-Admins` | Security | IT Admin, Power Platform Admin |
| `VisMan-Receptionists` | Security | Semua resepsionis |
| `VisMan-Hosts` | Security | Semua karyawan yang berpotensi terima tamu |
| `VisMan-Kiosks` | Security *(atau Dynamic)* | Device account kiosk |
| `VisMan-Dashboard-Viewers` | Security | Manager, Security Officer, HR |
| `VisMan-Executives` | Security | C-Level (untuk RLS Executive role) |

### 2.4. Assign Lisensi

Di [Microsoft 365 Admin Center](https://admin.microsoft.com/) → **Billing** → **Licenses**:

- Assign **Power Apps per user** ke semua anggota `VisMan-Admins` + `VisMan-Receptionists`
- Assign **Power BI Pro** ke `VisMan-Dashboard-Viewers`
- (Opsional) Assign **Power Automate Premium** ke `VisMan-Admins`

---

## 3. Phase 2 — Data Layer (Dataverse)

**Estimasi**: 1 jam

### 3.1. Buat Publisher & Solution

1. [**make.powerapps.com**](https://make.powerapps.com/) → pilih environment `VisMan - Production`
2. **Solutions** → **+ New solution**
3. Isi:
   | Field | Value |
   |---|---|
   | **Display name** | `VisMan Solution` |
   | **Name** | `visman_solution` |
   | **Publisher** | Klik **+ New publisher**: Name `VisMan Publisher`, Prefix `bc` *(atau prefix perusahaan Anda)* |
   | **Version** | `1.0.0.0` |

### 3.2. Buat Tabel Dataverse

Ikuti skema di [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md).

**Metode A — Manual** (jika mulai dari nol):

1. Di dalam solution → **+ New** → **Table** → **New table**
2. Untuk setiap tabel (`Visitors`, `Hosts`, `Visits`, `Badges`, `Logs`, `Blacklist`, `Locations`, `VisitCodeCounter`):
   - Isi **Display name** & **Plural name**
   - **Primary column**: sesuaikan dengan skema (mis. `fullName` untuk Visitors)
   - Tambahkan **columns** satu per satu sesuai [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md)
3. Buat **relationships**:
   - `Visits` → **Many-to-one** → `Visitors` (kolom `visitorId`)
   - `Visits` → **Many-to-one** → `Hosts` (kolom `hostId`)
   - `Badges` → **Many-to-one** → `Visits` (kolom `visitId`)
   - `Logs` → **Many-to-one** → `Visits` (kolom `visitId`)
   - `Logs` → **Many-to-one** → `Badges` (kolom `badgeId`)
   - `Blacklist` → **Many-to-one** → `Visitors` (kolom `visitorId`)

**Metode B — Import Solution** (setelah `solutions/VisMan_Solution_v1.0.zip` tersedia):

1. **Solutions** → **Import solution** → pilih file `.zip`
2. Semua tabel + column + relationship akan ter-create otomatis.

### 3.3. Buat Global Choices

**Solution → + New → More → Choice → New choice** untuk setiap:

| Global Choice | Values |
|---|---|
| `visitStatus` | Scheduled, CheckedIn, CheckedOut, Cancelled, NoShow |
| `visitType` | WalkIn, PreRegistered, VIP |
| `approvalStatus` | NotRequired, Pending, Approved, Rejected |
| `badgeStatus` | Active, Used, Expired, Revoked |
| `badgeType` | Physical, Digital |
| `identityType` | KTP, SIM, Passport, Other |
| `visitPurpose` | Meeting, Interview, Delivery, Vendor, Audit, Other |
| `actionType` | CheckIn, CheckOut, BadgePrint, BadgeRevoke, ManualOverride, NotificationSent |
| `blacklistSeverity` | Low, Medium, High, Critical |

Lalu **assign** choices ini ke kolom Choice yang sesuai di tabel-tabel.

### 3.4. Buat Environment Variables

**Solution → + New → More → Environment variable → New**:

| Name | Display Name | Type | Default Value |
|---|---|---|---|
| `evVisManQRProviderUrl` | QR Provider URL | Text | `https://api.qrserver.com/v1/create-qr-code/` |
| `evVisManQRStorageSite` | QR Storage Site | Text | `https://<tenant>.sharepoint.com/sites/VisMan` |
| `evVisManQRStorageLibrary` | QR Storage Library | Text | `Badges` |
| `evVisManAutoCheckOutHour` | Auto Check-Out Hour (24h) | Number | `22` |
| `evVisManApproverEmail` | VIP Approver Email | Text | `admin@yourdomain.com` |
| `evVisManEnableDebugLog` | Enable Debug Log | Yes/No | `Yes` (Dev) / `No` (Prod) |

### 3.5. Seed Data Master (Hosts)

**Opsi A — Manual via UI**:

Buka table `Hosts` → **+ New row** → isi data untuk setiap host.

**Opsi B — Import via CSV** (rekomendasi jika >50 host):

1. Buat CSV dengan header: `fullName,email,department,jobTitle,phoneExtension,officeLocation,teamsUserId,canReceiveVip,isActive`
2. Tools → **Import data** → **From CSV** → mapping columns → **Import**

**Opsi C — Sync dari Azure AD via Flow**:

Buat flow `VisManSyncHostsFromAAD`:
- **Trigger**: Recurrence weekly (Sunday 00:00)
- **Actions**: `Get user profile` untuk semua user di group `VisMan-Hosts` → `Upsert` ke tabel `Hosts` berdasarkan email.

### 3.6. Seed VisitCodeCounter

Buka table `VisitCodeCounter` → **+ New row**:
- `year`: tahun sekarang (contoh: `2026`)
- `lastNumber`: `0`

---

## 4. Phase 3 — Power Automate Flows

**Estimasi**: 1 jam

### 4.1. Verifikasi Connections

1. [**make.powerautomate.com**](https://make.powerautomate.com/) → **Data** → **Connections**
2. **+ New connection** untuk semua service berikut (login dengan akun service):
   - ✅ Microsoft Dataverse
   - ✅ Office 365 Outlook
   - ✅ Microsoft Teams
   - ✅ Approvals
   - ✅ SharePoint
   - ✅ HTTP *(untuk QR API)*

### 4.2. Import atau Buat Flows

**Metode A — Import** (jika solution `.zip` tersedia): flow otomatis ter-import.

**Metode B — Manual**: Buat 7 flow sesuai [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md):

- `VisManNotifyHost`
- `VisManGenerateVisitCode`
- `VisManGenerateQR`
- `VisManApprovalVIP`
- `VisManPrintBadge`
- `VisManAutoCheckOut`
- `VisManBlacklistExpiry`

### 4.3. Konfigurasi & Test Setiap Flow

Untuk setiap flow:

1. **Edit** → verifikasi connection reference sudah benar
2. **Save** → **Test** → **Manually** → input dummy data
3. Cek **Run history** — pastikan status `Succeeded`
4. Jika gagal: klik run yang error → drill down ke action yang red → fix & retry

### 4.4. Aktifkan Sharing Flow

Setiap flow yang di-trigger dari Canvas App **wajib** di-share:

1. Buka flow → **Share** → **+ Add another owner**
2. Tambah user resepsionis atau group `VisMan-Receptionists`.

---

## 5. Phase 4 — Canvas Apps

**Estimasi**: 1 jam per app

### 5.1. Setup `VisMan - Reception` App

**Metode A — Import** dari solution `.zip`: app langsung tersedia.

**Metode B — Build Manual** sesuai [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md):

1. [**make.powerapps.com**](https://make.powerapps.com/) → **+ Create** → **Blank app** → **Tablet**
2. **Rename**: `VisMan - Reception`
3. Ikuti step-by-step di [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md):
   - Add data sources (Dataverse tables)
   - Build 3 screens: `RegistrationScreen`, `ActiveVisitorsScreen`, `SuccessScreen`
   - Copy-paste semua Power Fx snippets
4. **Save** & **Publish** → **File → Publish**

### 5.2. Setup `VisMan - Kiosk` App

Sama seperti di atas, ikuti [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md).

**Rename**: `VisMan - Kiosk`
**Format**: Tablet **Portrait** (768 × 1366)

### 5.3. Share Apps

Untuk **Reception App**:

1. Buka app → **Share**
2. **Add people or groups**: `VisMan-Receptionists`
3. **Permission**: `User`
4. Send email notification: ✅

Untuk **Kiosk App**:

1. **Share** dengan **device account** khusus (mis. `kiosk-lobby-01@contoso.com`)
2. **Permission**: `User`

### 5.4. Testing Aplikasi

Sebelum lanjut, test end-to-end:

| Test | Expected |
|---|---|
| Login resepsionis → open Reception App | App terbuka < 5 detik |
| Register visitor baru | Data tersimpan di 3 tabel: Visitors, Visits, Badges |
| Host terima notifikasi Email + Teams | Dalam 5–10 detik |
| Buka Active Visitors → visitor baru muncul | Ya |
| Scan QR di Kiosk → check-out | Status berubah ke CheckedOut |

---

## 6. Phase 5 — Power BI Dashboard

**Estimasi**: 1 jam

### 6.1. Buat Workspace di Power BI Service

1. [**app.powerbi.com**](https://app.powerbi.com/) → **Workspaces** → **+ New workspace**
2. Isi:
   | Field | Value |
   |---|---|
   | **Name** | `VisMan - Production` |
   | **Description** | `Workspace for VisMan Analytics dashboards` |
   | **License mode** | `Premium per user` *(atau Fabric capacity)* |
   | **Advanced → Sensitivity label** | `Confidential - Internal Only` |

3. **Assign members**: `VisMan-Dashboard-Viewers` sebagai **Viewer**

### 6.2. Build & Publish Report

1. Buka **Power BI Desktop**
2. Ikuti step-by-step di [`POWER_BI_DASHBOARD.md`](./POWER_BI_DASHBOARD.md):
   - Connect ke Dataverse
   - Apply Power Query transformations
   - Buat data model + relationships
   - Build 30+ DAX measures
   - Build 7 report pages
3. **Save** file: `VisMan_Analytics.pbix`
4. **Home → Publish → Publish to Power BI** → pilih workspace `VisMan - Production`

### 6.3. Konfigurasi Refresh

1. Di Power BI Service → workspace → dataset `VisMan_Analytics` → **Settings**
2. **Data source credentials** → sign-in ke Dataverse dengan service account
3. **Scheduled refresh**:
   - **Refresh**: `On`
   - **Frequency**: `Daily`
   - **Time zone**: `(UTC+07:00) Bangkok, Hanoi, Jakarta`
   - **Time**: `06:00, 07:00, ..., 20:00` *(add 15 slots)*
   - **Send refresh failure notifications**: `Yes` → email admin

### 6.4. Konfigurasi Row-Level Security

1. Dataset → **Security**
2. Untuk setiap role (`HostRole`, `DepartmentManagerRole`, `SecurityOfficerRole`, `ExecutiveRole`):
   - Klik **+ Add people or groups**
   - Assign security group AAD yang sesuai

### 6.5. Publish sebagai App

1. Workspace → **Create app**
2. **Setup**:
   - **App name**: `VisMan Analytics`
   - **Logo**: upload logo VisMan
   - **Theme color**: `#0066CC`
3. **Content**: pilih report `VisMan_Analytics`, hide page mobile duplicate
4. **Audience**: pilih `VisMan-Dashboard-Viewers`
5. Klik **Publish app**

---

## 7. Phase 6 — Device Setup

**Estimasi**: 2 jam (untuk 2 device: 1 reception + 1 kiosk)

### 7.1. Reception Tablet Setup

**Rekomendasi device**: iPad 10", Surface Go, atau Samsung Tab A9+.

1. Install **Power Apps** dari App Store / Play Store / Microsoft Store.
2. Login dengan akun **resepsionis** yang sudah di-share app.
3. Buka `VisMan - Reception` → verifikasi app load.
4. **Pin to home screen** untuk akses cepat.
5. (Opsional) Set **Guided Access** (iPad) untuk cegah swipe keluar app selama shift.

### 7.2. Kiosk Tablet Setup

Lihat detail di [`CANVAS_APP_CHECKIN_KIOSK.md` § 12](./CANVAS_APP_CHECKIN_KIOSK.md#12-deployment-mode-kiosk).

**Ringkasan**:

| Platform | Metode |
|---|---|
| **Android Enterprise** | Intune → Device restrictions → Dedicated device → Single app kiosk mode |
| **iPadOS** | Apple Configurator → Guided Access + auto-lock never |
| **Windows 11** | Assigned Access → single-app kiosk mode via akun `kiosk-lobby@` |

### 7.3. Printer Setup (Opsional)

Jika menggunakan **Universal Print**:

1. Register printer di [Universal Print portal](https://admin.microsoft.com/#/universalprintdashboard)
2. Assign printer ke `VisMan-Receptionists`
3. Test print dari flow `VisManPrintBadge`

### 7.4. Network & Firewall

Pastikan firewall meng-allow domain berikut:

```
*.powerapps.com          (Canvas Apps)
*.powerautomate.com      (Flows)
*.dynamics.com           (Dataverse)
*.microsoft.com          (Auth & telemetry)
*.msftauth.net           (Auth)
*.sharepoint.com         (QR storage)
api.qrserver.com         (QR generator — jika pakai public)
graph.microsoft.com      (Teams notification)
```

---

## 8. Phase 7 — User Onboarding

**Estimasi**: 2 jam (training + Q&A)

### 8.1. Tambah Users ke Security Groups

1. [Azure AD Portal](https://entra.microsoft.com/) → **Groups** → pilih group
2. **Members** → **+ Add members** → search & select

### 8.2. Assign Power Apps User Role di Dataverse

1. [Power Platform Admin Center](https://admin.powerplatform.microsoft.com/) → environment → **Settings** → **Users + permissions** → **Users**
2. **+ Add user** → pilih dari AAD
3. **Assign security roles**: 
   - Untuk resepsionis: `Basic User` + custom role `VisMan Receptionist`
   - Untuk host: `Basic User` + custom role `VisMan Host Viewer`

### 8.3. Materi Training

Distribusikan:

- **Untuk Resepsionis**: [`USER_GUIDE.md`](./USER_GUIDE.md) (bagian Reception)
- **Untuk Host**: Email singkat + video screencast 3 menit *(TBD)*
- **Untuk Security**: [`USER_GUIDE.md`](./USER_GUIDE.md) (bagian Security & Dashboard)

Adakan sesi live training:

- **Sesi 1** (60 menit): Overview + hands-on Reception App
- **Sesi 2** (30 menit): Kiosk App + Q&A
- **Sesi 3** (30 menit): Dashboard walkthrough untuk manager

---

## 9. Phase 8 — Go-Live Checklist

**Estimasi**: 1 hari (pre-launch) + 1 minggu (hypercare)

### 9.1. Pre-Launch (T–7 hari)

- [ ] Semua data master (Hosts, Locations) sudah terisi & di-verify
- [ ] Semua 7 flow tested & Succeeded di run history
- [ ] Canvas Apps published & shared ke user
- [ ] Power BI report published & App available
- [ ] Device kiosk sudah terpasang di lokasi
- [ ] Network & firewall rules aktif
- [ ] Training sudah dilakukan (min. 2 sesi)
- [ ] Runbook diberikan ke IT support level 1
- [ ] Rollback plan didokumentasikan

### 9.2. Launch Day (T–0)

- [ ] Standby: Admin, 1 developer, 1 resepsionis senior, printer vendor (jika ada)
- [ ] Test end-to-end 3x di pagi hari (07:00) dengan visitor dummy
- [ ] Cek Power BI dashboard menampilkan visit dummy
- [ ] Notif ke semua host: "VisMan is live!"
- [ ] Buka **Monitor** Power Platform → Cloud flow activity: standby untuk troubleshoot

### 9.3. Day 1 Monitoring

Setiap **jam** di 8 jam pertama:

- [ ] Cek jumlah visit tercatat di dashboard vs manual count di lobby
- [ ] Cek flow run history — jika ada failure > 5%, escalate
- [ ] Cek feedback resepsionis (via Teams `#visman-ops`)

### 9.4. Hypercare (Week 1)

- **Daily standup** dengan admin + resepsionis
- Track KPI: adoption rate, avg check-in time, notif delivery time
- Prioritaskan fix bug high-severity (P1) dalam < 4 jam

---

## 10. Ongoing Operations

### 10.1. Daily Tasks (5 menit)

- [ ] Cek dashboard `Operational Health` → semua flow success rate > 95%
- [ ] Cek kiosk uptime — jika ada kiosk offline > 10 menit, alert
- [ ] Review `Logs` tabel untuk anomali (mis. burst check-in di malam hari)

### 10.2. Weekly Tasks (30 menit)

- [ ] Review dashboard `Security & Compliance`
- [ ] Cek blacklist attempts — validasi apakah masih relevan
- [ ] Cleanup data `Logs` > 90 hari (jika policy retention 90 hari)
- [ ] Review flow run history 7 hari — cari pattern failure

### 10.3. Monthly Tasks (2 jam)

- [ ] Rekonsiliasi data: total visit di Dataverse vs manual log book (jika masih dijalankan paralel)
- [ ] Update daftar Hosts (aktif/tidak aktif)
- [ ] Review & update Environment Variables jika ada perubahan
- [ ] Test backup & DR recovery
- [ ] Update dokumen `USER_GUIDE.md` jika ada perubahan UI

### 10.4. Quarterly Tasks (1 hari)

- [ ] Review capacity Dataverse (approaching 1 GB limit?)
- [ ] Audit user permissions (leaver / mover / joiner)
- [ ] Update security patches semua device kiosk
- [ ] Review & refresh Power BI dashboard (any measures broken?)
- [ ] Executive review: ROI, visitor trend, kepuasan resepsionis

### 10.5. Backup Strategy

**Dataverse**: Backup **otomatis** setiap 24 jam, retention 28 hari (system managed).

**Manual backup point-in-time** sebelum deployment besar:
1. [Power Platform Admin Center](https://admin.powerplatform.microsoft.com/) → environment → **Backups**
2. **+ Manual backup** → beri label (mis. `Before-v1.1-Deployment`)

**Restore**: **Backups** → pilih backup → **Restore** → pilih target environment.

**Canvas App version control**: setiap app di-save otomatis menyimpan versi. Kembalikan via **File → See all versions**.

---

## 11. Multi-Environment (Dev / UAT / Prod)

### 11.1. Rekomendasi Topologi

```
┌──────────────┐        ┌──────────────┐        ┌──────────────┐
│   Dev Env    │──ALM──►│   UAT Env    │──ALM──►│   Prod Env   │
│              │        │              │        │              │
│VisMan-Dev    │        │VisMan-UAT    │        │VisMan-Prod   │
└──────────────┘        └──────────────┘        └──────────────┘
      │                        │                        │
      ▼                        ▼                        ▼
   Developers             UAT Testers              End Users
```

### 11.2. Application Lifecycle Management (ALM)

1. Di **Dev**: bangun & test semua fitur baru.
2. Export solution sebagai **Managed** dari Dev.
3. Import Managed solution ke **UAT** → user acceptance test.
4. Setelah approved: Import Managed solution ke **Prod**.

**Tool alternatif**: **Power Platform CLI (pac)** untuk otomasi via CI/CD (GitHub Actions).

### 11.3. Environment Variables per Environment

Setiap environment punya value berbeda:

| Variable | Dev | UAT | Prod |
|---|---|---|---|
| `evVisManQRStorageSite` | `https://tenant.sharepoint.com/sites/VisMan-Dev` | `.../VisMan-UAT` | `.../VisMan` |
| `evVisManEnableDebugLog` | `Yes` | `Yes` | `No` |
| `evVisManApproverEmail` | `dev-admin@contoso.com` | `uat-admin@contoso.com` | `admin@contoso.com` |

---

## 12. Security & Compliance

### 12.1. Data Classification

| Field | Classification | Handling |
|---|---|---|
| `identityNumber` | **PII - High** | Encrypt at rest (Dataverse default), mask di UI dashboard |
| `phone`, `email` | **PII - Medium** | Field-level security untuk role non-privileged |
| `photoUrl` | **PII - Medium** | Purge setelah 90 hari via flow scheduled |
| `visitCode`, `badgeCode` | **Internal** | OK untuk share via email/Teams |

### 12.2. Data Retention Policy

Buat flow `VisManDataRetention`:

- **Trigger**: Recurrence monthly (day 1, 02:00)
- **Actions**:
  - **Delete** rows di `Visitors` yang tidak pernah visit dalam 2 tahun
  - **Anonymize** rows di `Visits` > 90 hari (ganti `visitorId` dengan generic `anonymous-visitor`)
  - **Purge** files QR di SharePoint > 30 hari (via SharePoint API)
  - **Archive** `Logs` > 1 tahun ke Azure Blob Storage

### 12.3. Audit Log Review

**Bulanan**:

1. Buka Dataverse tabel `Logs`
2. Filter `actionType = "ManualOverride"` — investigasi kalau ada aksi manual yang mencurigakan
3. Filter `actionType = "BlacklistBlocked"` — cek pattern (ada visitor yang berulang mencoba masuk?)

### 12.4. GDPR / UU PDP Compliance

- **Right to be forgotten**: buat flow `VisManGDPRDelete` yang menerima input email → delete semua rows Visitor + Visits + Badges + Logs terkait
- **Data portability**: buat flow `VisManGDPRExport` yang export semua data visitor tertentu ke ZIP file
- **Consent**: tambah checkbox di `RegistrationScreen` — "Saya setuju data saya diproses sesuai kebijakan privasi"

---

## 13. Troubleshooting

### 13.1. Common Issues

| Symptom | Kemungkinan Penyebab | Solusi |
|---|---|---|
| **Canvas App tidak load** | Session expired | Logout & login ulang |
| **Delegation warning muncul** | Formula pakai non-delegable function | Refactor pakai `Filter` + `LookUp` |
| **Notif Host tidak sampai** | Flow `VisManNotifyHost` fail | Cek run history → fix connection Outlook/Teams |
| **QR tidak ter-generate** | Flow `VisManGenerateQR` timeout | Cek env variable `evVisManQRProviderUrl` — pastikan endpoint reachable |
| **Dashboard tidak refresh** | Credentials Dataverse expired | Re-authenticate dataset di Power BI Service |
| **Kiosk crash** | RAM tidak cukup | Restart device; jika berulang, upgrade device |
| **Dataverse quota penuh** | Data terlalu banyak | Jalankan `VisManDataRetention` flow; upgrade capacity |
| **Blacklist tidak trigger** | Filter di formula salah | Cek `LookUp(Blacklist, isActive = true And ...)` |

### 13.2. Log Investigation

**Untuk isu flow**: Power Automate → **Monitor** → **Cloud flow runs** → filter by flow → klik run yang failed → expand action yang red.

**Untuk isu Canvas App**: App → **Monitor** (top-right) → live view semua network requests + formula errors.

**Untuk isu Dataverse**: `Logs` tabel → filter `actionType = "ManualOverride"` untuk trace user action.

---

## 14. Support Escalation Matrix

| Level | Peran | Response Time | Coverage |
|---|---|---|---|
| **L1** | IT Helpdesk | 15 menit | Password reset, basic app usage |
| **L2** | Power Platform Admin | 1 jam | Flow failure, permission issue, data anomaly |
| **L3** | Solution Architect / Developer | 4 jam | Code / formula bug, integration issue |
| **L4** | Microsoft Support | 1 hari | Platform outage, Dataverse issue, licensing |

### Contact List (Template)

```
L1: it-helpdesk@contoso.com | +62-21-XXX-XXXX
L2: powerplatform-admin@contoso.com | Teams @Admin Team
L3: visman-dev@contoso.com | Teams @VisMan Devs
L4: Microsoft Support Portal (login dengan Global Admin)
```

---

## 📎 Referensi Dokumen Terkait

- [`README.md`](../README.md) — Overview proyek
- [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Skema data
- [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) — Reception App blueprint
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — 7 Cloud Flows
- [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md) — Kiosk App blueprint
- [`POWER_BI_DASHBOARD.md`](./POWER_BI_DASHBOARD.md) — Dashboard Analytics
- [`USER_GUIDE.md`](./USER_GUIDE.md) — *(planned)* Panduan resepsionis & visitor
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — *(planned)* Arsitektur teknis

---

<p align="center">
  <sub>🛠 Bagian dari <strong>VisMan — Visitor Management System</strong> • Milestone <strong>v1.0</strong></sub><br/>
  <sub>Untuk pertanyaan atau kontribusi: <a href="https://github.com/bontiharyanto/visman/issues">Buka issue di GitHub</a></sub>
</p>
