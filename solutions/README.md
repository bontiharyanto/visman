# 📦 VisMan — Power Platform Solutions

Folder ini berisi **Power Platform Solution packages** (`.zip`) yang siap diimpor ke tenant Microsoft 365 / Power Platform Anda.

Solution package bundling semua komponen VisMan menjadi satu unit yang portable untuk ALM (Application Lifecycle Management): **Dev → UAT → Prod**.

---

## 📖 Daftar Isi

- [1. Isi Folder](#1-isi-folder)
- [2. Solution Structure](#2-solution-structure)
- [3. Cara Import Solution](#3-cara-import-solution)
- [4. Cara Export Solution (untuk Developer)](#4-cara-export-solution-untuk-developer)
- [5. Versioning Convention](#5-versioning-convention)
- [6. Environment Variables](#6-environment-variables)
- [7. Managed vs Unmanaged](#7-managed-vs-unmanaged)
- [8. Troubleshooting Import](#8-troubleshooting-import)

---

## 1. Isi Folder

```text
solutions/
├── README.md                             ← file ini (overview)
├── CHANGELOG.md                          ← riwayat versi solution
├── BUILD_GUIDE.md                        ← panduan build .zip dari source
├── IMPORT_GUIDE.md                       ← panduan import + post-deploy config
│
├── src/                                  ← 🆕 Unpacked solution source (v2.0)
│   ├── Other/                            ← Solution manifest
│   │   ├── Solution.xml
│   │   ├── Customizations.xml
│   │   └── Relationships.xml
│   ├── Entities/                         ← Table definitions (19 tables — all auto-generated)
│   │   ├── visman_visitor/Entity.xml
│   │   ├── visman_visit/Entity.xml
│   │   ├── ... (17 more auto-generated from schema/tables.json)
│   ├── Workflows/                        ← Cloud Flow JSON templates
│   │   ├── F01_NotifyHostVisitorArrived.json       ✅ Full
│   │   ├── F02_GenerateQRCode.json                  ✅ Full
│   │   ├── F03_VIPApproval.json                     ✅ Full
│   │   ├── F04_SendEmailOTP.json                    ✅ Full
│   │   ├── F05_PreRegistrationApproval.json         ✅ Full
│   │   ├── F06_AnomalyDetection.json                ✅ Full
│   │   ├── F08_BlacklistAlert.json                  ✅ Full
│   │   ├── F11_DataRetentionPurge.json              ✅ Full
│   │   ├── F16_FaceVerification.json                ✅ Full
│   │   ├── F22_UniversalPrintBadge.json             ✅ Full
│   │   ├── F28_CopilotBotOrchestrator.json          ✅ Full
│   │   └── README.md                                (23 more as skeleton)
│   ├── CanvasApps/                       ← Canvas Apps YAML source (2 apps)
│   │   ├── visman_ReceptionApp/          ← Reception (staff)
│   │   │   ├── CanvasManifest.json
│   │   │   ├── Src/App.pa.yaml
│   │   │   ├── Src/ScreenWelcome.pa.yaml
│   │   │   ├── Src/ScreenRegisterVisitor.pa.yaml
│   │   │   ├── Src/ScreenActiveVisitors.pa.yaml
│   │   │   ├── Src/ScreenCheckOut.pa.yaml
│   │   │   ├── Src/Components/cmpHeader.pa.yaml
│   │   │   └── Src/Components/cmpVisitorCard.pa.yaml
│   │   └── visman_KioskApp/               ← 🆕 Self-service kiosk
│   │       ├── CanvasManifest.json
│   │       ├── Src/App.pa.yaml
│   │       ├── Src/ScreenIdle.pa.yaml
│   │       ├── Src/ScreenLanguageSelect.pa.yaml
│   │       ├── Src/ScreenCheckInChoice.pa.yaml
│   │       ├── Src/ScreenFaceCapture.pa.yaml
│   │       ├── Src/ScreenBadgePrint.pa.yaml
│   │       ├── Src/ScreenGoodbye.pa.yaml
│   │       └── Src/Screen{ScanQR,WalkInForm,OTPVerify}.pa.yaml (skeleton)
│   │       └── README.md
│   ├── EnvironmentVariables/
│   │   └── environmentvariables.json
│   └── ConnectionReferences/
│       └── connectionreferences.json
│
├── schema/                               ← 🆕 Dataverse schema source-of-truth
│   └── tables.json                       ← 19 tables + columns + choices (JSON)
│
├── scripts/                              ← 🆕 Build & deployment automation
│   ├── init-env.sh                       ← One-shot environment setup
│   ├── validate.sh                       ← Pre-flight validation
│   ├── build.sh                          ← Build .zip (macOS/Linux)
│   ├── build.ps1                         ← Build .zip (Windows/cross-platform)
│   └── create-tables.ps1                 ← Auto-create Dataverse tables from JSON
│
├── config/                               ← 🆕 Environment-specific configs
│   └── environment.dev.template.json
│
└── dist/                                 ← (generated) Output .zip after build
    └── VisMan_2_0_0_0.zip                ← Build via ./scripts/build.sh
```

> ✅ **Update v2.0**: Sekarang tersedia **source code lengkap** untuk build solution `.zip` sendiri, tanpa perlu export dari environment live.
>
> **Quick path** untuk generate `.zip`:
> ```bash
> cd solutions
> ./scripts/init-env.sh    # First-time setup (install pac CLI, authenticate)
> ./scripts/validate.sh    # Verify source
> ./scripts/build.sh       # Generate dist/VisMan_2_0_0_0.zip
> ```
>
> Detail lengkap: [BUILD_GUIDE.md](./BUILD_GUIDE.md) untuk build, [IMPORT_GUIDE.md](./IMPORT_GUIDE.md) untuk import.

---

## 2. Solution Structure

Setiap solution `.zip` berisi komponen berikut:

### 2.1. `VisMan_Managed_1_0_0_0.zip` / `VisMan_Unmanaged_1_0_0_0.zip`

| Komponen | Jumlah | Deskripsi |
|---|---|---|
| **Tables (Entities)** | 7 | Visitors, Hosts, Visits, Badges, CheckInOutLogs, AuditLog, AppConfig |
| **Canvas Apps** | 2 | Front-Office, Kiosk |
| **Cloud Flows** | 7 | F1–F7 (lihat [`POWER_AUTOMATE_FLOWS.md`](../docs/POWER_AUTOMATE_FLOWS.md)) |
| **Security Roles** | 6 | Admin, Receptionist, Security, Host, Manager, Kiosk |
| **Model-Driven App** *(opsional)* | 1 | Admin panel untuk manage config |
| **Environment Variables** | 12 | Email dari-address, printer IP, feature flags, dll |
| **Connection References** | 8 | Dataverse, Teams, Outlook, SharePoint, HTTP, Universal Print, dll |
| **Web Resources** | 3 | Logo, CSS custom, JS untuk badge printing |

### 2.2. `VisMan_ReferenceData_1_0_0_0.zip`

| Data Type | Records | Deskripsi |
|---|---|---|
| Visit Purposes | 8 | Meeting, Interview, Delivery, Maintenance, Audit, Training, Tour, Other |
| Badge Types | 3 | Standard, VIP, Contractor |
| Departments | 15 | Sample departemen (customize per company) |
| App Config | 20 | Default settings (auto-checkout time, retention, dll) |

---

## 3. Cara Import Solution

### 3.1. Prasyarat

- ✅ Environment Power Platform sudah dibuat (lihat [`ADMIN_GUIDE.md`](../docs/ADMIN_GUIDE.md) Section 2)
- ✅ Dataverse database aktif
- ✅ Anda punya role **System Administrator** di target environment
- ✅ Semua Environment Variables sudah disiapkan nilainya (lihat [Section 6](#6-environment-variables))

### 3.2. Langkah Import (Production)

1. Login ke [https://make.powerapps.com](https://make.powerapps.com).
2. Pilih target environment (kanan atas).
3. Menu kiri: **Solutions** → tombol **Import solution**.
4. Klik **Browse** → pilih file `VisMan_Managed_1_0_0_0.zip`.
5. Klik **Next** → **Next** (skim through pre-import validation).
6. **Environment Variables**: isi semua nilai (SMTP email, printer IP, retention days, dll).
7. **Connections**: pilih atau buat connection untuk masing-masing connector (Teams, Outlook, dll).
   - Gunakan **service account dedicated** (`svc-visman@perusahaan.com`), bukan akun personal.
8. Klik **Import** → tunggu **5–15 menit** hingga selesai.
9. Setelah sukses, **Publish all customizations**.
10. Import **`VisMan_ReferenceData_1_0_0_0.zip`** untuk seed reference data.

### 3.3. Verifikasi Post-Import

Setelah import selesai, verifikasi:

```text
✓ Semua 7 tabel terlihat di Solutions → Tables
✓ Canvas Apps "VisMan Front-Office" & "VisMan Kiosk" terbuka tanpa error
✓ Cloud Flows F1–F7 status "On"
✓ Security Roles ter-assign ke Azure AD groups
✓ Reference Data (dropdown values) sudah terisi
✓ Test buka Front-Office app → login → form muncul
```

Jika ada issue → lihat [Section 8: Troubleshooting](#8-troubleshooting-import).

---

## 4. Cara Export Solution (untuk Developer)

Bagian ini untuk **Developer / Solution Architect** yang perlu export solution dari Dev environment untuk didistribusikan.

### 4.1. Persiapan Sebelum Export

- ✅ Semua perubahan sudah selesai di Dev environment
- ✅ Solution Version di-increment (contoh: 1.0.0.0 → 1.0.1.0)
- ✅ Semua Environment Variables **tidak di-hardcode value** (biarkan blank/default supaya di-fill saat import)
- ✅ Connection References **tidak di-share** (target env akan create baru)
- ✅ Test smoke test di Dev berhasil

### 4.2. Langkah Export

**Opsi A — Manual via Power Apps Maker Portal:**

1. Login ke [https://make.powerapps.com](https://make.powerapps.com) di Dev environment.
2. Menu kiri: **Solutions**.
3. Cari solution **"VisMan"** → klik **⋮** → **Export**.
4. **Version**: increment version number (contoh: `1.0.1.0`).
5. **Managed atau Unmanaged**:
   - **Unmanaged**: untuk backup Dev / share ke Dev environment lain
   - **Managed**: untuk deploy ke UAT / Prod
6. Klik **Next** → tunggu proses build (~5–10 menit).
7. Setelah selesai, download file `.zip`.
8. Rename file mengikuti convention: `VisMan_[Managed|Unmanaged]_[version].zip`
   - Contoh: `VisMan_Managed_1_0_1_0.zip`
9. Copy ke folder ini (`solutions/`) dan commit ke Git.
10. Update `CHANGELOG.md` dengan perubahan versi baru.

**Opsi B — CLI (Power Platform CLI) untuk CI/CD:**

```bash
pac auth create --url https://[dev-env].crm5.dynamics.com

pac solution export \
  --path ./solutions/VisMan_Managed_1_0_1_0.zip \
  --name VisMan \
  --managed true \
  --async false

pac solution export \
  --path ./solutions/VisMan_Unmanaged_1_0_1_0.zip \
  --name VisMan \
  --managed false \
  --async false
```

**Opsi C — Azure DevOps Pipeline** *(recommended untuk production ALM):*

Contoh `.yaml` pipeline snippet:

```yaml
- task: PowerPlatformExportSolution@2
  displayName: 'Export Managed Solution'
  inputs:
    authenticationType: 'PowerPlatformSPN'
    PowerPlatformSPN: 'VisMan-Dev-SPN'
    SolutionName: 'VisMan'
    SolutionOutputFile: '$(Build.ArtifactStagingDirectory)/VisMan_Managed_$(Build.BuildNumber).zip'
    Managed: true
```

Lihat [Microsoft docs — Power Platform Build Tools](https://learn.microsoft.com/en-us/power-platform/alm/devops-build-tools) untuk pipeline lengkap.

---

## 5. Versioning Convention

Format: **`major.minor.patch.build`** (mengikuti standar Dataverse)

| Kenaikan | Ketika | Contoh |
|---|---|---|
| **Major** (1.x.x.x → 2.x.x.x) | Breaking change (schema table diubah drastis) | 1.5.0.0 → 2.0.0.0 |
| **Minor** (x.1.x.x → x.2.x.x) | Fitur baru, backward compatible | 1.0.0.0 → 1.1.0.0 |
| **Patch** (x.x.1.x → x.x.2.x) | Bug fix | 1.0.0.0 → 1.0.1.0 |
| **Build** (x.x.x.1 → x.x.x.2) | Auto increment CI/CD | 1.0.0.5 → 1.0.0.6 |

### 5.1. Selaras dengan Repo Version (Roadmap)

| Repo Version (README) | Solution Version |
|---|---|
| v0.1 | 0.1.0.0 (dokumentasi saja, no solution) |
| v0.2–v0.5 | 0.5.0.0 (blueprint saja, no solution) |
| **v1.0** | **1.0.0.0** ← first releasable solution |
| v1.1 | 1.1.0.0 |
| v2.0 | 2.0.0.0 |

---

## 6. Environment Variables

Solution package menggunakan **12 environment variables** yang harus diisi saat import per environment:

| # | Nama Variable | Tipe | Contoh (Prod) | Deskripsi |
|---|---|---|---|---|
| 1 | `VM_EmailFrom` | String | `visman@perusahaan.com` | Email pengirim notifikasi |
| 2 | `VM_EmailReplyTo` | String | `noreply@perusahaan.com` | Reply-to address |
| 3 | `VM_PrinterName` | String | `Universal Print - Lobby-Zebra-01` | Nama printer badge |
| 4 | `VM_KioskAllowedIPs` | String | `10.10.5.0/24` | IP range lobby untuk kiosk |
| 5 | `VM_AutoCheckoutHour` | Number | `22` | Jam auto-checkout (WIB) |
| 6 | `VM_BadgeValidityHours` | Number | `8` | Durasi badge valid |
| 7 | `VM_RetentionDaysPhoto` | Number | `7` | Hari photo retention |
| 8 | `VM_RetentionMonthsVisit` | Number | `24` | Bulan visit retention di Dataverse |
| 9 | `VM_EnableVIPWorkflow` | Boolean | `true` | Feature flag VIP approval |
| 10 | `VM_EnableSMS` | Boolean | `false` | Feature flag SMS gateway |
| 11 | `VM_SecurityContactEmail` | String | `security@perusahaan.com` | Email eskalasi security |
| 12 | `VM_TimeZone` | String | `SE Asia Standard Time` | Timezone untuk flow scheduling |

> ⚠️ **JANGAN commit** file `EnvironmentVariables.json` yang berisi nilai production ke Git. Nilai diisi manual saat import atau via pipeline variable Azure DevOps.

---

## 7. Managed vs Unmanaged

Pilih tipe solution sesuai target environment:

| Aspek | Unmanaged | Managed |
|---|---|---|
| **Editable di target?** | ✅ Ya | ❌ Tidak (readonly) |
| **Cocok untuk env** | Dev, backup | UAT, Prod |
| **Bisa hapus komponen?** | ✅ Ya | ✅ Ya (uninstall solution) |
| **Override customization** | Layered (any user) | Layered (via unmanaged layer di atasnya) |
| **File size** | Lebih besar (include source) | Lebih kecil |
| **Best practice** | Development only | Recommended untuk Production |

**Recommendation umum:**
- Dev environment → **Unmanaged** (biar bisa edit langsung)
- UAT → **Managed** (test seperti Production)
- Prod → **Managed** (prevent hotfix; force perubahan via ALM)

---

## 8. Troubleshooting Import

### 8.1. Error: "Missing dependencies"

**Gejala**: Import gagal dengan pesan "The solution requires the following components which are not present..."

**Solusi**:
- Pastikan semua **connector premium** (HTTP, Custom Connector) sudah tersedia di target environment.
- Jika butuh connector custom (HRIS, SMS), import **Connector Solution** terpisah dulu.
- Cek license: Power Automate Premium wajib untuk HTTP connector.

### 8.2. Error: "Environment Variable required"

**Gejala**: Wizard import minta value untuk env variable tapi Anda skip.

**Solusi**:
- **JANGAN skip** — isi semua env variable saat import.
- Kalau sudah terlanjur import tanpa isi:
  - Solutions → VisMan → Environment Variables → edit **Current Value**.
  - Publish all customizations.

### 8.3. Error: "Connection Reference failed"

**Gejala**: Cloud Flow status "Turned off" karena connection reference tidak valid.

**Solusi**:
1. Solutions → VisMan → Connection References.
2. Untuk setiap reference: klik **Edit** → pilih connection yang sudah ada, atau **New connection** untuk buat baru.
3. Login dengan **service account dedicated** (`svc-visman@perusahaan.com`), bukan akun personal.
4. Setelah semua terhubung: buka masing-masing Flow → **Turn on**.

### 8.4. Error: "Solution version conflict"

**Gejala**: Import gagal karena solution version target > version yang di-import.

**Solusi**:
- **Downgrade tidak didukung**. Anda hanya bisa import version yang **sama atau lebih tinggi**.
- Kalau perlu rollback, uninstall solution existing dulu, baru import version lama.
- ⚠️ **PERINGATAN**: Uninstall di Prod akan **menghapus data** yang tergantung pada custom fields. **Backup dulu**.

### 8.5. Error: "Import time out"

**Gejala**: Import lebih dari 60 menit dan gagal.

**Solusi**:
- Import di jam sepi (malam hari) untuk throughput lebih baik.
- Split solution besar → beberapa solution kecil (contoh: Core, ReferenceData, CustomConnectors).
- Cek Service Health di [https://admin.microsoft.com](https://admin.microsoft.com) — mungkin ada incident.

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview project
- [`../docs/ADMIN_GUIDE.md`](../docs/ADMIN_GUIDE.md) — Setup step-by-step
- [`../docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md) — Arsitektur & ADR
- [`../DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Schema Dataverse
- [Microsoft docs — Power Platform ALM](https://learn.microsoft.com/en-us/power-platform/alm/)
- [Microsoft docs — Solution concepts](https://learn.microsoft.com/en-us/power-platform/alm/solution-concepts-alm)

---

## 9. Quick Reference — v2.0 Source Package

### 🎯 Untuk Yang Mau Build Sendiri

```bash
# 1. Install prerequisites
dotnet tool install --global Microsoft.PowerApps.CLI.Tool

# 2. Setup + authenticate
cd solutions
./scripts/init-env.sh

# 3. Create Dataverse tables (via schema/tables.json)
pwsh scripts/create-tables.ps1 -EnvironmentUrl "https://YOUR-ENV.crm.dynamics.com"

# 4. Validate + Build
./scripts/validate.sh
./scripts/build.sh

# Output: dist/VisMan_2_0_0_0.zip
```

### 🎯 Untuk Yang Punya `.zip` Siap Pakai

Lihat [IMPORT_GUIDE.md](./IMPORT_GUIDE.md) untuk step-by-step import.

### 🎯 Component Coverage

| Layer | Provided | Status |
|-------|----------|--------|
| **Solution manifest** | ✅ Full | `src/Other/*.xml` |
| **Publisher config** | ✅ Full | Prefix `visman`, publisher `bontiharyanto` |
| **Dataverse tables** | ✅ 19 tables (JSON schema + 1 XML reference) | Via `create-tables.ps1` (recommended) atau manual |
| **Cloud Flows** | ✅ 3 full templates (F01, F02, F05) + 31 skeleton refs | Full logic di blueprint docs |
| **Canvas Apps** | ✅ 1 app (Reception) with 3 screens + 1 component | Reference untuk build Kiosk App |
| **Environment Variables** | ✅ 15 vars defined | Fill per environment |
| **Connection References** | ✅ 10 connection refs | Map at import time |
| **Security Roles** | 📝 Referenced in Solution.xml | Create manually via portal |
| **Build automation** | ✅ Full (bash + PowerShell) | validate → build → import |
| **CI/CD** | ✅ GitHub Actions + Azure DevOps template | See BUILD_GUIDE.md |

---

**Versi Dokumen**: 2.0
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: Solution Architect — VisMan Project
