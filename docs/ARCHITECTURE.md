# 🏛 VisMan — Architecture Document

> Dokumen arsitektur teknis **Visitor Management System (VisMan)** yang mendeskripsikan komponen, data flow, integrasi, keamanan, dan pertimbangan non-functional. Ditujukan untuk **Solution Architect**, **IT Manager**, **Security Officer**, dan **developer** yang akan meng-extend sistem.

---

## 📖 Daftar Isi

- [1. Executive Summary](#1-executive-summary)
- [2. Architecture Principles](#2-architecture-principles)
- [3. High-Level Architecture Diagram](#3-high-level-architecture-diagram)
- [4. Component Breakdown](#4-component-breakdown)
- [5. Data Flow Scenarios](#5-data-flow-scenarios)
- [6. Data Model & Storage](#6-data-model--storage)
- [7. Integration Architecture](#7-integration-architecture)
- [8. Security Architecture](#8-security-architecture)
- [9. Non-Functional Requirements](#9-non-functional-requirements)
- [10. Deployment Topology](#10-deployment-topology)
- [11. Technology Stack Summary](#11-technology-stack-summary)
- [12. Architectural Decision Records (ADR)](#12-architectural-decision-records-adr)

---

## 1. Executive Summary

**VisMan** adalah sistem manajemen visitor berbasis **Microsoft Power Platform** yang dibangun dengan pendekatan **low-code / no-code** dan **cloud-native**. Sistem ini memanfaatkan komponen-komponen native Microsoft 365 (Dataverse, Power Apps, Power Automate, Power BI, Teams, Outlook) sehingga tidak memerlukan infrastruktur on-premise tambahan.

### 1.1. Business Goals

| # | Goal | KPI |
|---|---|---|
| 1 | Digitalisasi proses kunjungan (dari buku tamu manual) | 100% kunjungan tercatat digital |
| 2 | Mempercepat waktu check-in visitor | < 2 menit per visitor |
| 3 | Meningkatkan security & compliance | 0 insiden data breach; 100% NDA signed |
| 4 | Menyediakan visibility ke management | Dashboard real-time; report bulanan |
| 5 | Menekan operational cost | -60% biaya cetak buku tamu & badge manual |

### 1.2. Scope

**In Scope:**
- Pre-registration, walk-in registration, check-in/out, badge generation
- Notifikasi Host (Teams + Email)
- VIP approval workflow
- Dashboard analytics & reporting
- Integrasi Outlook calendar
- Multi-tenant single environment

**Out of Scope (v1.0):**
- Face recognition (planned v1.2)
- Voice command (planned v2.0)
- Integrasi turnstile/access control (planned v1.1 via custom connector)
- Mobile native app (menggunakan Power Apps mobile)

---

## 2. Architecture Principles

Prinsip yang menjadi acuan setiap keputusan arsitektur:

| # | Prinsip | Implikasi |
|---|---|---|
| P1 | **Low-code first** | Utamakan Power Platform native; hindari custom code kecuali unavoidable |
| P2 | **Cloud-native only** | Tidak ada komponen on-premise; kecuali printer & tablet kiosk |
| P3 | **Single source of truth** | Semua data visitor di **Dataverse**; tidak ada duplikasi ke sistem lain |
| P4 | **Security by design** | RBAC via Dataverse security roles + Azure AD groups; audit log wajib |
| P5 | **Delegation aware** | Power Fx formula harus delegation-friendly (support >2000 rows) |
| P6 | **Progressive enhancement** | Fitur baru tidak boleh break fitur lama; feature flag di Environment Variables |
| P7 | **ALM through solutions** | Semua komponen bundled ke Power Platform Solution untuk Dev→UAT→Prod |
| P8 | **Observability** | Setiap flow log ke Application Insights + Dataverse `AuditLog` |

---

## 3. High-Level Architecture Diagram

```text
                            ┌──────────────────────────────────────────────┐
                            │            MICROSOFT 365 TENANT              │
                            │       (tenant-perusahaan.onmicrosoft.com)    │
                            └──────────────────────────────────────────────┘
                                              │
       ┌──────────────────────────────────────┼──────────────────────────────────────┐
       │                                      │                                      │
       ▼                                      ▼                                      ▼
┌─────────────────┐              ┌─────────────────────────┐              ┌─────────────────┐
│   PRESENTATION  │              │      BUSINESS LOGIC     │              │      DATA       │
│      LAYER      │              │         LAYER           │              │      LAYER      │
├─────────────────┤              ├─────────────────────────┤              ├─────────────────┤
│                 │              │                         │              │                 │
│ ┌─────────────┐ │              │  ┌───────────────────┐  │              │  ┌───────────┐  │
│ │ Canvas App  │ │              │  │  Power Automate   │  │              │  │ Dataverse │  │
│ │Front-Office │ ├──── CRUD ───►│  │   Cloud Flows     │◄─┤              │  │ (7 tables)│  │
│ │(Reception)  │ │              │  │                   │  │              │  │           │  │
│ └─────────────┘ │              │  │ • Notify Host     │  │              │  │ • Visitors│  │
│                 │              │  │ • Generate QR     │  │◄──── read/   │  │ • Visits  │  │
│ ┌─────────────┐ │              │  │ • VIP Approval    │  │      write   │  │ • Hosts   │  │
│ │  Kiosk App  │ │              │  │ • Auto Check-out  │  │              │  │ • Badges  │  │
│ │(Self svc)   │ ├──── CRUD ───►│  │ • Daily Digest    │  │              │  │ • Logs    │  │
│ └─────────────┘ │              │  │ • Send Reminder   │  │              │  │ • Audit   │  │
│                 │              │  │ • Sync Calendar   │  │              │  │ • Config  │  │
│ ┌─────────────┐ │              │  └───────────────────┘  │              │  └───────────┘  │
│ │  Power BI   │◄├──── read────┤                         │              │       ▲         │
│ │  Dashboard  │ │              └─────────────────────────┘              │       │         │
│ └─────────────┘ │                        │                              │       │         │
│                 │                        │                              │       │         │
│ ┌─────────────┐ │                        ▼                              │       │         │
│ │ Teams Bot   │◄├───────────── notif ─── ┤ (adaptive cards)              │       │         │
│ │ (Host UX)   │ │                        │                              │       │         │
│ └─────────────┘ │                        ▼                              │       │         │
│                 │              ┌─────────────────────────┐              │       │         │
│ ┌─────────────┐ │              │      INTEGRATION        │              │       │         │
│ │  Outlook    │◄├─── email ────┤       LAYER             │              │       │         │
│ └─────────────┘ │              │                         │              │       │         │
└─────────────────┘              │ • Teams connector       │              │       │         │
                                 │ • O365 Outlook          │              │       │         │
                                 │ • Universal Print       ├──────────────┼───────┘         │
                                 │ • SharePoint (archive)  │              │                 │
                                 │ • Custom conn: HRIS/AD  │              └─────────────────┘
                                 └─────────────────────────┘
                                              │
                        ┌─────────────────────┼─────────────────────┐
                        │                     │                     │
                        ▼                     ▼                     ▼
                ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
                │  Azure AD    │     │   HRIS       │     │   Printer    │
                │  (identity)  │     │  (host list) │     │ (badge)      │
                └──────────────┘     └──────────────┘     └──────────────┘
```

---

## 4. Component Breakdown

### 4.1. Presentation Layer

| Komponen | Teknologi | Users | Deskripsi |
|---|---|---|---|
| **Canvas App Front-Office** | Power Apps Canvas | Receptionist, Security | Aplikasi tablet/desktop untuk manajemen visitor aktif, walk-in registration, emergency, reprint badge. Blueprint: [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) |
| **Kiosk App** | Power Apps Canvas | Visitor (self service) | Aplikasi tablet lobby untuk self check-in/out via QR + walk-in registration. Berjalan di kiosk mode (Intune managed). Blueprint: [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md) |
| **Power BI Dashboard** | Power BI Service | Manager, Executive | 5 report page untuk analytics, trends, compliance. Blueprint: [`POWER_BI_DASHBOARD.md`](./POWER_BI_DASHBOARD.md) |
| **Teams Bot** | Adaptive Card (via Power Automate) | Host (karyawan) | Notifikasi interaktif "Your visitor arrived" dengan tombol action (on-the-way, delay, call) |
| **Outlook Email** | O365 Outlook Connector | Semua users | Notifikasi, badge digital, pre-registration link, daily digest |

### 4.2. Business Logic Layer

| Flow | Trigger | Target Response Time | Deskripsi |
|---|---|---|---|
| **F1 — Notify Host on Check-in** | Dataverse: Visit status=`Checked-in` | < 30 sec | Kirim Teams adaptive card + email ke Host |
| **F2 — Generate QR Badge** | Dataverse: Visit created (Scheduled/Checked-in) | < 5 sec | Generate QR pakai `QR Code Generator API` connector + save ke Badge table |
| **F3 — VIP Approval Workflow** | Dataverse: Visit `IsVIP=true` | < 24 jam | Approval request ke manager Host via Teams; approve → send VIP invitation |
| **F4 — Auto Check-out** | Schedule: setiap hari 22:00 WIB | Batch | Cari Visit `Checked-in` > 10 jam → set status `Auto-checkout` + alert Security |
| **F5 — Daily Digest** | Schedule: setiap hari 07:00 WIB | Batch | Kirim email summary kunjungan hari sebelumnya ke IT Manager + Security Head |
| **F6 — Send Pre-reg Reminder** | Schedule: setiap jam | Batch | H-1 kunjungan, kirim reminder email dengan QR code ke visitor |
| **F7 — Sync Outlook Calendar** | Outlook: new meeting with external attendee | < 60 sec | Auto-create Visit record `Scheduled` untuk visitor eksternal di calendar |

Detail lengkap: [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md)

### 4.3. Data Layer

**Storage utama**: Microsoft Dataverse (per-environment).

**7 tabel utama** (lihat [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) untuk skema lengkap):

| # | Tabel | Deskripsi | Est. Volume (5 tahun) |
|---|---|---|---|
| 1 | **Visitors** | Master data visitor (nama, kontak, ID, foto) | ~50.000 records |
| 2 | **Hosts** | Master data karyawan host | ~5.000 records |
| 3 | **Visits** | Transaksi kunjungan | ~500.000 records |
| 4 | **Badges** | Log badge yang di-generate | ~500.000 records |
| 5 | **CheckInOutLogs** | Log detail check-in/out event | ~1.000.000 records |
| 6 | **AuditLog** | Audit trail semua CRUD sensitif | ~2.000.000 records |
| 7 | **AppConfig** | Config aplikasi (feature flag, threshold, contact info) | < 100 records |

**Storage archive**: SharePoint List (record > 2 tahun dipindah untuk cost optimization).

### 4.4. Integration Layer

Semua integrasi menggunakan **connector Power Platform** (built-in atau custom):

| Sistem Target | Tipe Connector | Purpose |
|---|---|---|
| **Microsoft Teams** | Built-in | Kirim adaptive card, panggilan bot |
| **Outlook / Exchange Online** | Built-in | Email notification, calendar read |
| **Universal Print** | Built-in | Cetak badge fisik |
| **SharePoint Online** | Built-in | Archive record lama, template dokumen |
| **Azure AD (Entra ID)** | Built-in | User authentication, group lookup |
| **HRIS (SAP SuccessFactors)** | Custom Connector | Sync master data karyawan → Hosts table |
| **QR Code Generator API** | HTTP Action | Generate QR untuk badge |
| **SMS Gateway (Twilio)** | Custom Connector | SMS emergency, OTP walk-in visitor |
| **Access Control System** | Custom Connector *(v1.1)* | Grant/revoke access badge di turnstile |

---

## 5. Data Flow Scenarios

### 5.1. Scenario: Pre-Registration & Check-in

```text
┌──────────┐   1. Meeting invite    ┌──────────┐   2. Detect external   ┌────────────┐
│   Host   ├───────────────────────►│ Outlook  ├───────────────────────►│  Flow F7   │
└──────────┘                        └──────────┘                        └─────┬──────┘
                                                                              │
                                                                              │ 3. Create Visit
                                                                              │    status=Scheduled
                                                                              ▼
┌──────────┐   6. Email + QR       ┌──────────┐   4. Create record    ┌────────────┐
│ Visitor  │◄───────────────────────┤ Flow F6  │◄──────────────────────┤ Dataverse  │
│          │                       │(H-1 rmnd)│                       │ Visits tbl │
└─────┬────┘                       └──────────┘                       └────────────┘
      │                                                                     ▲
      │ 7. Arrive at lobby, scan QR at Kiosk                                 │
      ▼                                                                     │
┌──────────┐   8. Update Visit      ┌────────────┐                          │
│  Kiosk   ├───────────────────────►│  Dataverse ├──────────────────────────┘
│  App     │      status=Checked-in │            │
└──────────┘                        └─────┬──────┘
                                          │
                                          │ 9. Trigger F1
                                          ▼
                                    ┌────────────┐   10. Adaptive card    ┌──────────┐
                                    │  Flow F1   ├───────────────────────►│   Host   │
                                    │            │                        │  (Teams) │
                                    └────────────┘                        └──────────┘
```

**Latency budget:**
- Step 7 → 10 (visitor scan QR → Host receive notif): **< 30 detik**

### 5.2. Scenario: Walk-in Registration

```text
Visitor arrive → Receptionist input form → Save to Dataverse → Trigger F1 (notify)
                                            │
                                            ├─ Trigger F2 (generate QR)
                                            │
                                            └─ Trigger printer (Universal Print)
```

**Latency budget:**
- Form save → badge printed: **< 15 detik**

### 5.3. Scenario: Auto Check-out (Batch)

```text
Schedule 22:00 → F4 query Dataverse:
                    Visits WHERE status='Checked-in'
                       AND CheckInTime < NOW() - 10h
                    ↓
                    For each: 
                      - Update status='Auto-checkout'
                      - CheckOutTime = NOW()
                      - Send alert to Security email
                    ↓
                    Log to AuditLog
```

---

## 6. Data Model & Storage

Diagram Entity-Relationship (sederhana):

```text
┌─────────────┐          ┌─────────────┐          ┌─────────────┐
│  Visitors   │          │   Visits    │          │    Hosts    │
├─────────────┤          ├─────────────┤          ├─────────────┤
│PK VisitorID │──1:N────►│PK VisitID   │◄───N:1───│PK HostID    │
│   Name      │          │FK VisitorID │          │   Name      │
│   Email     │          │FK HostID    │          │   Email     │
│   Phone     │          │   Status    │          │   Dept      │
│   IDNumber  │          │   CheckIn   │          │   Manager   │
│   Photo     │          │   CheckOut  │          │   IsActive  │
└─────────────┘          │   IsVIP     │          └─────────────┘
                         └──────┬──────┘
                                │ 1:1
                                ▼
                         ┌─────────────┐
                         │   Badges    │
                         ├─────────────┤
                         │PK BadgeID   │
                         │FK VisitID   │
                         │   QRCode    │
                         │   ValidTo   │
                         │   Status    │
                         └─────────────┘
                                │
                                │ 1:N
                                ▼
                         ┌─────────────────┐
                         │ CheckInOutLogs  │
                         ├─────────────────┤
                         │PK LogID         │
                         │FK VisitID       │
                         │   EventType     │
                         │   Timestamp     │
                         │   Location      │
                         └─────────────────┘
```

Detail lengkap: [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md)

### 6.1. Data Volume & Growth

| Tabel | Growth per bulan | Kapasitas Dataverse (default) |
|---|---|---|
| Visitors | ~500 | 10 GB → ~5M records |
| Visits | ~8.000 | 10 GB → ~3M records |
| CheckInOutLogs | ~16.000 | 10 GB → ~5M records |

**Retention policy** (via Power Automate cleanup flow):
- Photos: **7 hari** (kecuali VIP: 90 hari)
- Detail visits: **2 tahun** di Dataverse
- Archive: **5 tahun** di SharePoint (compressed)
- Setelah 5 tahun: **hard delete** (compliance)

---

## 7. Integration Architecture

### 7.1. Diagram Integrasi Sistem Eksternal

```text
                        ┌───────────────────────────────┐
                        │       VisMan (Dataverse)      │
                        └───────────────┬───────────────┘
                                        │
        ┌───────────────┬───────────────┼───────────────┬───────────────┐
        │               │               │               │               │
        ▼               ▼               ▼               ▼               ▼
   ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌───────────┐
   │  Teams  │    │ Outlook │    │Universal│    │  HRIS   │    │Access Ctrl│
   │  API    │    │ Graph   │    │ Print   │    │  API    │    │ (v1.1)    │
   └─────────┘    └─────────┘    └─────────┘    └─────────┘    └───────────┘
        │               │               │               │               │
        │  OAuth 2.0    │  OAuth 2.0    │  OAuth 2.0    │  API Key +    │  Client Cert
        │  (native)     │  (native)     │  (Azure AD)   │  IP allowlist │  + mTLS
        │               │               │               │               │
        ▼               ▼               ▼               ▼               ▼
   [Adaptive]      [Email SMTP    [IPP printer]   [SAP SF API]    [HID Origo API]
   [ Card    ]      + Calendar]                    [OData v4]      [REST/JSON]
```

### 7.2. API Rate Limits & Handling

| Connector | Rate Limit | Strategi |
|---|---|---|
| Teams | 30 msg/sec/user | Retry policy exponential; batch adaptive card |
| Outlook | 10.000 email/day | Batching di daily digest |
| Dataverse | 6.000 req/user/5min | Server-side flow (bukan per-user); use bulk operations |
| HRIS Custom | 100 req/min | Cache 24 jam di Dataverse `Hosts` table |
| QR Generator | 1.000 req/day | Cache QR di Dataverse Badge table |

---

## 8. Security Architecture

### 8.1. Identity & Authentication

- **Provider**: Azure AD (Entra ID) tenant perusahaan
- **Protocol**: OpenID Connect / OAuth 2.0
- **MFA**: **Wajib** untuk semua staff role (Admin, Receptionist, Host)
- **Kiosk mode**: Menggunakan **service account dedicated** (`kiosk-visman@perusahaan.com`) dengan **Conditional Access policy**: hanya bisa login dari device kiosk terdaftar (Intune enrolled + IP allowlist lobby)

### 8.2. Authorization (RBAC)

Role di Dataverse security roles:

| Role | Permissions | Assigned To (Azure AD Group) |
|---|---|---|
| **VisMan Admin** | Full CRUD semua tabel + config | `sg-visman-admins` |
| **VisMan Receptionist** | Read/Write Visitors, Visits, Badges | `sg-visman-reception` |
| **VisMan Security** | Read Visitors, Visits; Write CheckInOutLogs | `sg-visman-security` |
| **VisMan Host** | Read Visits (own only via row-level filter); Write Pre-reg | `sg-visman-all-hosts` |
| **VisMan Manager** | Read all (BI dashboard access only) | `sg-visman-managers` |
| **VisMan Kiosk** | Write Visits, CheckInOutLogs; Read Badges | `sg-visman-kiosk` (service acct only) |

### 8.3. Row-Level Security (RLS)

- Host hanya bisa lihat Visit dengan `HostID = _currentuser().hostid`
- Manager per departemen hanya lihat visitor Host di departemennya
- Diterapkan via **Dataverse Business Unit** + custom filter di Power BI (RLS role)

### 8.4. Data Protection

| Aspek | Kontrol |
|---|---|
| **Encryption at rest** | Dataverse: AES-256 (default Microsoft) |
| **Encryption in transit** | TLS 1.2+ untuk semua koneksi |
| **PII masking** | Foto & ID number di-mask untuk role non-privileged di UI |
| **DLP policy** | Power Platform DLP: block business data (Dataverse) → non-business connectors (Twitter, Gmail personal, dll) |
| **Audit log** | Semua CRUD Visits & Visitors di-log ke `AuditLog` table + Microsoft Purview |

### 8.5. Compliance

- ✅ **UU PDP Indonesia** (No. 27/2022): consent visitor, right to erasure, data minimization
- ✅ **ISO 27001**: audit trail, access control, incident response
- ✅ **Microsoft Trust Center**: inherit compliance dari M365 (SOC 2, ISO 27018, GDPR)

Detail policy: [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) Section 12.

---

## 9. Non-Functional Requirements

### 9.1. Performance

| Metric | Target | Measurement |
|---|---|---|
| Kiosk check-in end-to-end | < 30 detik | Timer di app + Application Insights |
| Canvas app load time | < 3 detik | First screen render |
| Host notification latency | < 30 detik | Timestamp check-in → Teams msg |
| Dashboard refresh | < 5 menit | Power BI incremental refresh |
| Concurrent users | 200 simultan | Load test Power Apps Test Studio |

### 9.2. Availability

- **Target**: 99.5% uptime (mengikuti SLA Microsoft 365 → 99.9%)
- **Planned downtime**: Jendela maintenance Sabtu 22:00–06:00 WIB
- **Fallback offline** (untuk kiosk): 
  - Kiosk cache visitor data lokal (LocalStorage)
  - Saat offline, tetap bisa scan QR & print badge (data sync saat online)

### 9.3. Scalability

- **Horizontal**: Dataverse auto-scale (Microsoft managed)
- **Concurrent kiosks**: Support hingga **50 kiosks** per environment (throttle Power Apps)
- **Growth**: Dari 500 → 5.000 visitor/bulan tanpa perubahan arsitektur

### 9.4. Maintainability

- **Solution-based ALM**: Semua komponen dalam Solution → export .zip → deploy Dev/UAT/Prod
- **Environment Variables**: Konfigurasi tenant-specific (email, printer IP) tanpa edit source
- **Documentation**: Blueprint per komponen di folder `docs/`
- **Naming convention**: `visman_[entity]` untuk tabel, `VM_[FlowName]` untuk flows

### 9.5. Usability

- **Kiosk**: Touch-friendly, tombol ≥ 60×60 px, kontras WCAG AA
- **Multi-language**: Bahasa Indonesia (default) + Bahasa Inggris toggle (v1.0), Mandarin/Jepang (v1.1)
- **Accessibility**: Screen reader friendly (Power Apps native support NVDA/JAWS)

---

## 10. Deployment Topology

### 10.1. Environment Strategy

```text
┌────────────────────┐      ┌────────────────────┐      ┌────────────────────┐
│  VisMan-Dev        │      │  VisMan-UAT        │      │  VisMan-Prod       │
│  (Sandbox)         │      │  (Production copy) │      │  (Live)            │
├────────────────────┤      ├────────────────────┤      ├────────────────────┤
│ • Trial users      │      │ • UAT team         │      │ • All users        │
│ • Test data        │      │ • Prod-like data   │      │ • Real data        │
│ • Feature dev      │      │ • Regression test  │      │ • MFA enforced     │
│ • Unmanaged Sol    │      │ • Managed Sol      │      │ • Managed Sol      │
│ • No DLP           │      │ • DLP applied      │      │ • Full DLP         │
└─────────┬──────────┘      └──────────▲─────────┘      └──────────▲─────────┘
          │                            │                           │
          │  Export unmanaged .zip     │  Export managed .zip      │
          └────────────────────────────┴───────────────────────────┘
                        (via Azure DevOps pipeline)
```

### 10.2. Physical Infrastructure

**Cloud (Microsoft-managed):**
- Dataverse database
- Power Automate execution
- Power BI service
- Azure AD

**On-premise (Customer-managed):**
| Device | Qty | Purpose |
|---|---|---|
| Tablet Kiosk (Windows 11 / iPad Pro) | 1–5 | Self check-in di lobby |
| Badge printer (Zebra ZD421 / Brother QL-820) | 1–2 | Cetak badge fisik |
| Receptionist PC | 1–2 | Front-office app |
| Router/Switch (LAN kiosk area) | 1 | Konektivitas kiosk |

Detail hardware: [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) Section 7.

---

## 11. Technology Stack Summary

| Layer | Technology | Version | License |
|---|---|---|---|
| **Data** | Microsoft Dataverse | Current | Microsoft (Power Apps license) |
| **Business Logic** | Power Automate Cloud Flows | Current | Microsoft (Premium license) |
| **UI (Reception)** | Power Apps Canvas | Current | Microsoft (Per-user/Per-app) |
| **UI (Kiosk)** | Power Apps Canvas (kiosk mode) | Current | Microsoft |
| **Analytics** | Power BI Premium (PPU) | Current | Microsoft |
| **Bot** | Adaptive Card via Power Automate | v1.6 schema | Open Standard |
| **Auth** | Azure AD (Entra ID) | Current | Microsoft (M365 bundled) |
| **Device Mgmt** | Microsoft Intune / MEM | Current | Microsoft |
| **Print** | Universal Print | Current | Microsoft |
| **CI/CD** | Azure DevOps + Power Platform Build Tools | Latest | Microsoft |
| **Monitoring** | Application Insights + Purview | Latest | Microsoft (Azure) |

Total dependencies external: **0 non-Microsoft** (kecuali HRIS & printer hardware).

---

## 12. Architectural Decision Records (ADR)

### ADR-001: Pilih Dataverse over SharePoint List

- **Status**: Accepted
- **Context**: Butuh data storage untuk 500K+ records visits dengan relasi
- **Decision**: Gunakan **Dataverse** sebagai primary storage
- **Rationale**:
  - Relational (SharePoint List lookup terbatas)
  - Delegation friendly untuk large dataset
  - Native RBAC & audit log
  - Business Unit untuk multi-tenant
- **Consequence**: Butuh Power Apps Premium license (~$20/user/bulan). SharePoint List di-consider hanya untuk deployment <1.000 visitor/bulan.

### ADR-002: Canvas App vs Model-Driven App

- **Status**: Accepted
- **Context**: Butuh UI untuk Receptionist & Kiosk
- **Decision**: **Canvas App** untuk keduanya
- **Rationale**:
  - Canvas: fleksibel UI (kiosk butuh full-screen customized)
  - Model-driven: too rigid untuk kiosk experience
  - Reception butuh gallery & panic button non-standar → canvas
- **Consequence**: Butuh maintenance UI manual (tidak auto-generate dari schema)

### ADR-003: Teams Adaptive Card vs Native Bot

- **Status**: Accepted
- **Context**: Notifikasi Host butuh interaksi (I'm coming / Delay / Call)
- **Decision**: **Adaptive Card** via Power Automate (bukan native Bot Framework)
- **Rationale**:
  - Adaptive Card cukup untuk use case (button + input); no need conversational AI
  - Zero code, cepat deploy
  - Native Bot butuh Azure Bot Service (extra cost & complexity)
- **Consequence**: Terbatas untuk interaction complex; upgrade ke Copilot Studio jika butuh chatbot conversational (planned v2.0)

### ADR-004: Auto Check-out di 22:00

- **Status**: Accepted
- **Context**: Banyak visitor lupa self check-out
- **Decision**: Auto set status `Auto-checkout` untuk Visit `Checked-in` > 10 jam
- **Rationale**:
  - Menjaga data akurat (tidak ada dangling Checked-in)
  - Alert Security untuk investigasi
  - Compliance: badge harus expired otomatis
- **Consequence**: Data `CheckOutTime` untuk `Auto-checkout` kurang akurat → dashboard punya filter untuk exclude
- **Alternative rejected**: Threshold 8 jam (business decision — kadang meeting sampai malam)

### ADR-005: Retention 2 Tahun Dataverse → SharePoint

- **Status**: Accepted
- **Context**: Data volume growth ~200K records/tahun; Dataverse storage cost tinggi
- **Decision**: Archive record > 2 tahun ke SharePoint via Power Automate scheduled flow
- **Rationale**:
  - SharePoint 40× lebih murah per GB
  - Compliance retention 5 tahun terpenuhi
  - Dashboard tetap ke Dataverse (data hot 2 tahun) → performa optimal
- **Consequence**: Dashboard tidak bisa drill-down > 2 tahun (butuh open SharePoint archive manual)

### ADR-006: Multi-Environment via Managed Solution

- **Status**: Accepted
- **Context**: Butuh promotion Dev → UAT → Prod tanpa breaking changes
- **Decision**: Gunakan **Managed Solution** di UAT & Prod (bukan unmanaged)
- **Rationale**:
  - Managed Solution readonly di target env → prevent hotfix di prod
  - Support Solution Layers untuk override konfigurasi tenant
  - Best practice Microsoft ALM
- **Consequence**: Perubahan hanya bisa via re-export dari Dev → import ke UAT/Prod (tidak bisa edit langsung di Prod)

---

## 📚 Dokumentasi Terkait

- [`README.md`](../README.md) — Overview project
- [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Skema Dataverse lengkap
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup & deployment
- [`USER_GUIDE.md`](./USER_GUIDE.md) — Panduan end-user
- [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) — Blueprint Front-Office
- [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md) — Blueprint Kiosk
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — Blueprint 7 flows
- [`POWER_BI_DASHBOARD.md`](./POWER_BI_DASHBOARD.md) — Blueprint dashboard

---

**Versi Dokumen**: 1.0
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: Solution Architect — VisMan Project
