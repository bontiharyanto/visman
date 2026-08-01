# 📋 VisMan Solution — Changelog

Semua perubahan penting pada Power Platform Solution package didokumentasikan di file ini.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), dan versioning mengikuti [Semantic Versioning](https://semver.org/spec/v2.0.0.html) yang disesuaikan dengan konvensi Dataverse (`major.minor.patch.build`).

---

## [1.0.0.0] — 2026-08-XX (Planned Initial Release)

### Added
- **7 Dataverse tables**: Visitors, Hosts, Visits, Badges, CheckInOutLogs, AuditLog, AppConfig
- **2 Canvas Apps**: VisMan Front-Office (Receptionist), VisMan Kiosk (Self-service)
- **7 Cloud Flows**:
  - F1: Notify Host on Check-in (Teams + Email)
  - F2: Generate QR Code Badge
  - F3: VIP Approval Workflow
  - F4: Auto Check-out Scheduler (daily 22:00 WIB)
  - F5: Daily Digest to IT Manager
  - F6: Send Pre-registration Reminder (H-1)
  - F7: Sync Outlook Calendar for External Attendees
- **6 Security Roles**: Admin, Receptionist, Security, Host, Manager, Kiosk (service account)
- **12 Environment Variables** untuk konfigurasi per-environment (SMTP, printer, retention, feature flags)
- **8 Connection References**: Dataverse, Teams, Outlook, SharePoint, HTTP, Universal Print, Power BI, Approvals
- **1 Model-Driven App**: Admin Panel untuk manage AppConfig & AuditLog

### Reference Data
- 8 Visit Purposes (Meeting, Interview, Delivery, Maintenance, Audit, Training, Tour, Other)
- 3 Badge Types (Standard, VIP, Contractor)
- 15 Departments (sample; customize per company)
- 20 App Config defaults

### Known Limitations (v1.0)
- ❌ Belum ada face recognition (planned v1.2)
- ❌ Belum ada blacklist management (planned v1.1)
- ❌ Belum ada portal pre-registration publik (planned v1.1 via Power Pages)
- ❌ Multi-language hanya EN + ID (Mandarin/Jepang planned v1.1)

---

## [Unreleased] — Future

### v1.1.0.0 (Planned Q4 2026)
- Blacklist Management (block visitor tertentu)
- Multi-language (Mandarin, Jepang, Arab)
- Pre-registration Portal via Power Pages
- Integration Custom Connector untuk Access Control (HID Origo, Suprema)

### v1.2.0.0 (Planned Q1 2027)
- Face Recognition via Azure Cognitive Services
- Auto-badge printing tanpa intervensi (untuk pre-registered)
- Advanced Analytics dengan ML anomaly detection

### v2.0.0.0 (Planned Q3 2027)
- Copilot Studio bot conversational untuk Host
- Voice command di kiosk (accessibility)
- Native mobile app (bukan Power Apps wrapper)
- Breaking: Schema Visitors table di-normalize (split kontak ke tabel terpisah)

---

**Format Version**: 1.0
**Terakhir Diperbarui**: Agustus 2026
