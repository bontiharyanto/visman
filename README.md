# 🛂 VisMan — Visitor Management System

> Aplikasi **Visitor Management System (VisMan)** berbasis **Microsoft Power Platform** untuk mengelola pendaftaran, verifikasi, check-in/check-out, hingga pelaporan kunjungan tamu secara efisien, aman, dan modern.

[![Made with Power Apps](https://img.shields.io/badge/Made%20with-Power%20Apps-742774?logo=powerapps&logoColor=white)](https://powerapps.microsoft.com/)
[![Power Automate](https://img.shields.io/badge/Automation-Power%20Automate-0066FF?logo=powerautomate&logoColor=white)](https://powerautomate.microsoft.com/)
[![Dataverse](https://img.shields.io/badge/Data-Dataverse-2F2F84?logo=microsoft&logoColor=white)](https://powerplatform.microsoft.com/dataverse/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Version](https://img.shields.io/badge/Version-v2.0%20stable%20%7C%20v2.1%20in%20progress-blue)](./solutions/CHANGELOG.md)
[![Status](https://img.shields.io/badge/Status-Stable-brightgreen)]()
[![v2.1](https://img.shields.io/badge/v2.1-Epic%201%20blueprint%20ready-9cf)](./docs/ROADMAP_v2.1.md)

---

## 📖 Daftar Isi

- [Tentang Proyek](#-tentang-proyek)
- [Fitur Utama](#-fitur-utama)
- [Arsitektur Teknologi](#-arsitektur-teknologi)
- [Alur Proses (Business Flow)](#-alur-proses-business-flow)
- [Struktur Repositori](#-struktur-repositori)
- [Prasyarat](#-prasyarat)
- [Panduan Instalasi & Setup](#-panduan-instalasi--setup)
- [Roadmap](#-roadmap)
- [Kontribusi](#-kontribusi)
- [Lisensi](#-lisensi)
- [Kontak](#-kontak)

---

## 🎯 Tentang Proyek

**VisMan (Visitor Management System)** adalah solusi digital berbasis **Microsoft Power Platform** yang dirancang untuk menggantikan proses pendaftaran tamu manual (buku tamu / kertas) menjadi sistem terpusat, cepat, dan dapat diaudit.

Aplikasi ini cocok digunakan oleh:

- 🏢 **Perusahaan / Korporat** dengan lalu lintas tamu tinggi
- 🏭 **Kawasan Industri / Pabrik** yang membutuhkan kontrol akses ketat
- 🏛️ **Instansi Pemerintah** dengan kebutuhan audit trail
- 🏫 **Institusi Pendidikan** untuk mengelola kunjungan orang tua atau vendor

**Tujuan utama**:

1. Mempercepat proses check-in tamu (< 30 detik).
2. Memberikan notifikasi real-time kepada **Host** saat tamunya tiba.
3. Menyediakan **dashboard log kunjungan** untuk Security & Management.
4. Meningkatkan citra profesional resepsionis dengan antarmuka modern.

---

## ✨ Fitur Utama

| # | Fitur | Deskripsi Singkat |
|---|---|---|
| 1 | **Visitor Registration** | Pendaftaran tamu (walk-in & pre-registration) melalui Canvas App di tablet resepsionis atau link publik. |
| 2 | **Host Notification** | Notifikasi otomatis via **Email + Microsoft Teams** ke Host saat tamu selesai check-in. |
| 3 | **Check-in / Check-out via QR Code** | Setiap tamu mendapat **QR Code Badge** unik yang di-scan untuk verifikasi kedatangan dan kepulangan. |
| 4 | **Approval Workflow** | Alur persetujuan otomatis untuk tamu VIP atau kunjungan area terbatas. |
| 5 | **Dashboard & Log Kunjungan** | Dashboard **Power BI / Canvas** untuk memonitor visitor aktif, riwayat, dan statistik harian/bulanan. |
| 6 | **Badge Printing** | Cetak badge tamu otomatis dengan foto, nama, host, dan QR Code. |
| 7 | **Blacklist Management** | Sistem menandai visitor yang masuk daftar hitam dan menolak registrasi otomatis. |
| 8 | **Multi-Language UI** | Antarmuka mendukung Bahasa Indonesia & English. |
| 9 | **Export Report** | Ekspor laporan kunjungan ke Excel / PDF untuk kebutuhan audit. |

---

## 🏗️ Arsitektur Teknologi

VisMan dibangun **100% low-code** di atas Microsoft Power Platform, memastikan waktu implementasi cepat dan biaya maintenance rendah.

```
┌──────────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                           │
│  ┌────────────────────┐  ┌────────────────────┐  ┌─────────────┐ │
│  │  Reception Canvas  │  │  Public Reg. Link  │  │  Power BI   │ │
│  │   (Tablet App)     │  │   (Web/Mobile)     │  │  Dashboard  │ │
│  └────────────────────┘  └────────────────────┘  └─────────────┘ │
└──────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────────────────────────────────────────┐
│                     AUTOMATION LAYER                             │
│  ┌────────────────────┐  ┌────────────────────┐  ┌─────────────┐ │
│  │ Power Automate     │  │  Approval Flows    │  │ QR Generator│ │
│  │ (Notifikasi Host)  │  │  (VIP / Restricted)│  │   Flow      │ │
│  └────────────────────┘  └────────────────────┘  └─────────────┘ │
└──────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────────────────────────────────────────┐
│                        DATA LAYER                                │
│    ┌──────────────────────────────────────────────────────┐      │
│    │  Microsoft Dataverse (primary)                       │      │
│    │  atau SharePoint List (alternative, low-cost)        │      │
│    │  Tabel: Visitors, Visits, Hosts, Badges, Logs        │      │
│    └──────────────────────────────────────────────────────┘      │
└──────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────────────────────────────────────────┐
│                    INTEGRATION LAYER                             │
│   Outlook • Microsoft Teams • Azure AD • SharePoint • Printer    │
└──────────────────────────────────────────────────────────────────┘
```

### Stack Teknologi

| Layer | Teknologi | Peran |
|---|---|---|
| **Front-end** | Power Apps **Canvas App** | UI Resepsionis, Registration Form, Check-in/out Screen |
| **Automation** | **Power Automate (Cloud Flows)** | Notifikasi Host, Approval, QR generation, Email/Teams alert |
| **Database** | **Microsoft Dataverse** (rekomendasi) atau **SharePoint List** | Menyimpan data Visitors, Visits, Hosts, Badges, Logs |
| **Reporting** | **Power BI** | Dashboard analitik kunjungan real-time |
| **Identity** | **Azure Active Directory (Entra ID)** | Autentikasi Host & Admin |
| **Collaboration** | **Microsoft Teams & Outlook** | Kanal notifikasi ke Host |

---

## 🔄 Alur Proses (Business Flow)

```
[Visitor Tiba]
      │
      ▼
[Isi Form Registrasi @ Tablet Resepsionis]
      │
      ├──► [Cek Blacklist]  ──► (Ditolak jika match)
      │
      ▼
[Simpan ke tabel Visits + Generate QR Code Badge]
      │
      ▼
[Trigger Power Automate → Notifikasi Host via Email + Teams]
      │
      ▼
[Host Konfirmasi / Menemui Tamu]
      │
      ▼
[Check-in Confirmed → Update status = "Checked-In"]
      │
      ▼
[Selesai Kunjungan → Scan QR Check-out]
      │
      ▼
[Update status = "Checked-Out" + hitung durasi visit]
      │
      ▼
[Data tersimpan di Log untuk Dashboard & Audit]
```

---

## 📂 Struktur Repositori

```
visman/
├── .cursorrules              # Panduan AI Agent untuk proyek ini
├── LICENSE                   # MIT License
├── README.md                 # Dokumen utama proyek (file ini)
├── DATABASE_SCHEMA.md        # Rancangan skema tabel/entitas
├── docs/                     # Dokumentasi teknis & panduan
│   ├── ADMIN_GUIDE.md                # Panduan setup end-to-end untuk admin (8 phases)
│   ├── ARCHITECTURE.md               # Arsitektur teknis, diagram, data flow, 6 ADR
│   ├── USER_GUIDE.md                 # Panduan penggunaan untuk 5 role end-user
│   ├── CANVAS_APP_REGISTRATION.md    # Blueprint Canvas App: Registration + Active Visitors
│   ├── CANVAS_APP_CHECKIN_KIOSK.md   # Blueprint Kiosk App: self check-in/out via QR scan
│   ├── POWER_AUTOMATE_FLOWS.md       # Blueprint 7 Cloud Flows (notifikasi, QR, approval, dll)
│   ├── POWER_BI_DASHBOARD.md         # Blueprint Dashboard Power BI: 5 pages + DAX + RLS
│   ├── BLACKLIST_MANAGEMENT.md       # v1.1 Blacklist system + F8 flow + RBAC + compliance
│   ├── MULTI_LANGUAGE.md             # v1.1 i18n untuk ID/EN/ZH/JA/AR + RTL support
│   ├── POWER_PAGES_PORTAL.md         # v1.1 Public pre-registration portal (email OTP)
│   ├── FACE_RECOGNITION.md           # v1.2 Face verification via Azure Face API + DPIA
│   ├── AUTO_BADGE_PRINTING.md        # v1.2 Auto-print badge via Universal Print + fallback
│   ├── ML_ANOMALY_DETECTION.md       # v1.2 Hybrid rule-based + Azure Anomaly Detector
│   ├── COPILOT_BOT.md                # v2.0 Conversational AI (Azure OpenAI + Teams + WhatsApp)
│   ├── VOICE_COMMAND.md              # v2.0 Voice kiosk (Azure Speech + wake word, WCAG AAA)
│   ├── NATIVE_MOBILE_APP.md          # v2.0 Native iOS + Android app (React Native + Expo)
│   ├── ROADMAP_v2.1.md               # v2.1 planning: 11 epics (agentic AI, ML, multi-tenant, ...)
│   ├── COPILOT_AGENT.md              # v2.1 Agentic AI (tool calling, orchestration, guardrails, migration)
│   └── POWER_FX_SNIPPETS.md          # (planned) Kumpulan rumus Power Fx
├── solutions/                # Power Platform Solution packages (.zip) + panduan
│   ├── README.md                     # Panduan import/export solution
│   └── CHANGELOG.md                  # Riwayat versi solution
└── assets/                   # (planned) Mockup UI, ikon, screenshot
```

---

## ✅ Prasyarat

Sebelum melakukan setup VisMan, pastikan Anda memiliki:

1. **Microsoft 365 Tenant** aktif dengan lisensi:
   - Power Apps per user / per app
   - Power Automate (Standard atau Premium untuk Dataverse)
   - Microsoft Teams (untuk notifikasi)
2. **Environment** di [Power Platform Admin Center](https://admin.powerplatform.microsoft.com/) dengan Dataverse aktif *(atau SharePoint site jika memakai alternative)*.
3. Akun dengan **role**:
   - `System Administrator` atau `Environment Maker` di Power Platform
   - `Global Admin` atau `Application Administrator` di Azure AD (untuk konfigurasi awal)
4. **Power Apps Studio** (Web / Desktop) versi terbaru.

### 💻 Developer Machine

| OS | Setup |
|----|-------|
| **macOS** (Intel/Apple Silicon) | ✅ Full support — lihat [`docs/MACOS_GUIDE.md`](./docs/MACOS_GUIDE.md) atau jalankan `bash solutions/scripts/setup-macos.sh` |
| **Windows 10/11** | ✅ Full support — lihat [`solutions/BUILD_GUIDE.md`](./solutions/BUILD_GUIDE.md) |
| **Linux** (Ubuntu/Debian) | ✅ Semua kecuali Power BI Desktop (web fine) |

---

## 🚀 Panduan Instalasi & Setup

> **Catatan**: Panduan mendetail akan tersedia di [`docs/ADMIN_GUIDE.md`](./docs/ADMIN_GUIDE.md). Berikut adalah ringkasan langkahnya.

### 1️⃣ Persiapan Data Layer

1. Buka [Power Apps Maker Portal](https://make.powerapps.com/).
2. Pilih **Environment** target.
3. Buat tabel **Dataverse** (atau SharePoint List) sesuai skema di [`DATABASE_SCHEMA.md`](./DATABASE_SCHEMA.md):
   - `Visitors`, `Hosts`, `Visits`, `Badges`, `Logs`.

### 2️⃣ Import Solution (Canvas App + Flows)

1. Buka **Solutions** → **Import solution**.
2. Upload file `.zip` dari folder `solutions/` *(akan disediakan pada rilis mendatang)*.
3. Verifikasi koneksi (Dataverse, Office 365 Outlook, Teams).

### 3️⃣ Konfigurasi Awal

1. Isi tabel **Hosts** dengan daftar karyawan yang bisa menerima tamu (dapat disinkronkan dengan Azure AD).
2. Atur **Approval Flow** untuk kunjungan VIP di **Power Automate**.
3. Test skenario:
   - Registrasi visitor baru
   - Notifikasi Host masuk ke Teams / Email
   - Scan QR untuk check-in dan check-out
   - Cek data terekam di tabel `Visits` dan `Logs`.

### 4️⃣ Deploy ke Resepsionis

1. Bagikan Canvas App ke akun perangkat resepsionis (mode **Kiosk / Locked**).
2. Pasang tablet di meja resepsionis.
3. (Opsional) Sambungkan **badge printer** melalui Power Automate Desktop.

---

## 🗺️ Roadmap

| Versi | Fitur | Status |
|---|---|---|
| **v0.1** | Setup repositori, README, Database Schema | ✅ Selesai |
| **v0.2** | Canvas App: Form registrasi + list visitor aktif — lihat [`docs/CANVAS_APP_REGISTRATION.md`](./docs/CANVAS_APP_REGISTRATION.md) | ✅ Selesai |
| **v0.3** | Power Automate: 7 flow (Notifikasi Host, Generate QR, VIP Approval, Auto Check-out, dll) — lihat [`docs/POWER_AUTOMATE_FLOWS.md`](./docs/POWER_AUTOMATE_FLOWS.md) | ✅ Selesai |
| **v0.4** | Kiosk App: self check-in/out via QR scanner — lihat [`docs/CANVAS_APP_CHECKIN_KIOSK.md`](./docs/CANVAS_APP_CHECKIN_KIOSK.md) | ✅ Selesai |
| **v0.5** | Dashboard Power BI (7 pages, data model, DAX, RLS) — lihat [`docs/POWER_BI_DASHBOARD.md`](./docs/POWER_BI_DASHBOARD.md) | ✅ Selesai |
| **v1.0** | Rilis stabil: [Admin Guide](./docs/ADMIN_GUIDE.md) ✅, [User Guide](./docs/USER_GUIDE.md) ✅, [Architecture](./docs/ARCHITECTURE.md) ✅, [LICENSE](./LICENSE) ✅, [solutions/](./solutions/README.md) ✅ | ✅ Selesai |
| **v1.1** | [Blacklist Management](./docs/BLACKLIST_MANAGEMENT.md) ✅, [Multi-language (ID/EN/ZH/JA/AR)](./docs/MULTI_LANGUAGE.md) ✅, [Pre-registration Portal via Power Pages](./docs/POWER_PAGES_PORTAL.md) ✅ | ✅ Selesai |
| **v1.2** | [Face Recognition (Azure Face API)](./docs/FACE_RECOGNITION.md) ✅, [Auto-badge Printing (Universal Print)](./docs/AUTO_BADGE_PRINTING.md) ✅, [ML Anomaly Detection (Hybrid)](./docs/ML_ANOMALY_DETECTION.md) ✅ | ✅ Selesai |
| **v2.0** | [Copilot Studio Bot (Azure OpenAI + Teams + WhatsApp)](./docs/COPILOT_BOT.md) ✅, [Voice Command Kiosk (Azure Speech + wake word)](./docs/VOICE_COMMAND.md) ✅, [Native Mobile App (React Native)](./docs/NATIVE_MOBILE_APP.md) ✅ | ✅ Selesai |
| **v2.1** | [Agentic AI Assistant (Copilot Agent)](./docs/COPILOT_AGENT.md) 🟢, Predictive Analytics (ML), Multi-Building & Multi-Tenant, Integration Marketplace (ServiceNow/Slack/Zoom), Zero Trust Access, Compliance Automation — lihat [`docs/ROADMAP_v2.1.md`](./docs/ROADMAP_v2.1.md) | 🟢 Dalam Pengerjaan (Q2 2026) — Epic 1 blueprint selesai |

---

## 🤝 Kontribusi

Kontribusi sangat kami hargai! Untuk berkontribusi:

1. **Fork** repositori ini.
2. Buat branch fitur: `git checkout -b feature/nama-fitur`.
3. **Commit** perubahan: `git commit -m "feat: deskripsi fitur"`.
4. **Push** ke branch: `git push origin feature/nama-fitur`.
5. Buka **Pull Request** ke `main`.

### Standar Commit Message

Gunakan format [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` — fitur baru
- `fix:` — perbaikan bug
- `docs:` — perubahan dokumentasi
- `refactor:` — refaktor kode tanpa mengubah fungsionalitas
- `chore:` — perubahan tooling / konfigurasi

---

## 📄 Lisensi

Proyek ini dilisensikan di bawah **MIT License**. Lihat file [`LICENSE`](./LICENSE) untuk detail lengkap.

---

## 📬 Kontak

**Maintainer**: [@bontiharyanto](https://github.com/bontiharyanto)
**Repositori**: <https://github.com/bontiharyanto/visman>
**Issue Tracker**: <https://github.com/bontiharyanto/visman/issues>

---

<p align="center">
  <strong>Dibangun dengan ❤️ menggunakan Microsoft Power Platform</strong><br/>
  <sub>Empowering receptionists, one visitor at a time.</sub>
</p>
