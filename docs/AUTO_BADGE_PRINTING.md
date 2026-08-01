# 🖨 VisMan — Auto-Badge Printing (v1.2)

> Blueprint sistem **cetak badge otomatis tanpa intervensi manual** — trigger otomatis setelah pre-registration approved atau check-in confirmed.
>
> Mendukung **template dinamis per visit type** (Standard / VIP / Contractor / Delivery), **print queue management** multi-printer, dan **retry logic** jika printer offline.

---

## 📖 Daftar Isi

- [1. Overview & Use Cases](#1-overview--use-cases)
- [2. Architecture Overview](#2-architecture-overview)
- [3. Badge Template Design](#3-badge-template-design)
- [4. Print Queue Management](#4-print-queue-management)
- [5. Trigger Points & Automation](#5-trigger-points--automation)
- [6. Printer Hardware & Setup](#6-printer-hardware--setup)
- [7. Retry & Fallback Logic](#7-retry--fallback-logic)
- [8. Multi-location & Load Balancing](#8-multi-location--load-balancing)
- [9. Cost & Consumables](#9-cost--consumables)
- [10. Monitoring & Alerts](#10-monitoring--alerts)
- [11. Deployment Steps](#11-deployment-steps)
- [12. Testing Checklist](#12-testing-checklist)

---

## 1. Overview & Use Cases

### 1.1. Use Cases

| # | Skenario | Actor | Alur |
|---|---|---|---|
| UC-01 | Visitor pre-registered → hari-H arrive → auto-print badge saat scan QR di kiosk | Visitor | 0 klik, badge siap sebelum sampai gate |
| UC-02 | Walk-in visitor selesai isi form receptionist → auto-print immediately | Receptionist | Zero manual step |
| UC-03 | Batch print pagi untuk semua VIP scheduled hari ini | Admin/Receptionist | 1 klik "Print all VIP today" → 50 badge tercetak |
| UC-04 | Badge printer offline → fallback ke printer backup atau digital badge | System | Automatic, visitor tidak notice |
| UC-05 | Contractor multi-hari → 1 badge extend validity (bukan reprint tiap hari) | Contractor | Reprint hanya jika badge hilang |

### 1.2. Prinsip Design

| # | Prinsip | Implementasi |
|---|---|---|
| P1 | **Zero-friction** | Cetak otomatis tanpa klik manual di 95%+ skenario |
| P2 | **Fault-tolerant** | Printer offline ≠ visitor experience terganggu; ada fallback |
| P3 | **Template-driven** | Design badge via template di SharePoint, editable tanpa deploy app |
| P4 | **Multi-format** | Support 3 ukuran: name tag (85×54mm), lanyard (100×75mm), wristband (250×30mm) |
| P5 | **Idempotent** | Print request duplikat tidak menghasilkan double-print (via idempotency key) |
| P6 | **Auditable** | Setiap print job di-log dengan status |
| P7 | **Green** | Digital badge as first option (badge fisik hanya on-demand atau untuk area required) |

---

## 2. Architecture Overview

### 2.1. Diagram

```text
┌─────────────────────────────────────────────────────────────────┐
│                        TRIGGER SOURCES                           │
│                                                                  │
│  [Kiosk App]      [Reception App]      [Portal Power Pages]     │
│  Scan QR success  Save walk-in         Pre-reg approved         │
│         │                │                    │                  │
│         └────────────────┼────────────────────┘                 │
│                          │                                       │
└──────────────────────────┼───────────────────────────────────────┘
                           │  Trigger F19_PrintBadge
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│              POWER AUTOMATE FLOW F19 — PrintBadge                │
│                                                                  │
│  1. Lookup Visit + Visitor + Host                                │
│  2. Determine template (Standard/VIP/Contractor/Delivery)        │
│  3. Populate template with data + QR code                        │
│  4. Determine target printer (based on location)                 │
│  5. Check printer status (online/offline)                        │
│  6. Enqueue print job → Universal Print                          │
│  7. Log to PrintJobs table                                       │
│  8. Return status → caller                                       │
└──────────────────────────┬───────────────────────────────────────┘
                           │
                           ▼
              ┌────────────────────────────┐
              │  Microsoft Universal Print │
              │  (cloud print queue)       │
              └────────────┬───────────────┘
                           │
              ┌────────────┼────────────┐
              ▼            ▼            ▼
        ┌─────────┐  ┌─────────┐  ┌──────────┐
        │Printer-1│  │Printer-2│  │ Backup   │
        │ Lobby   │  │  Floor 2│  │ Printer  │
        │ Zebra   │  │  Brother│  │ (fallback)│
        └─────────┘  └─────────┘  └──────────┘
```

### 2.2. Tech Stack

| Component | Tech | Rationale |
|---|---|---|
| **Print orchestration** | Power Automate Cloud Flow (F19) | Konsisten dengan flow existing |
| **Cloud print** | Microsoft Universal Print | Native M365, no on-prem print server needed |
| **Template rendering** | HTML → PDF (via Encodian atau Muhimbi connector) | Rich formatting, dinamis |
| **Template storage** | SharePoint document library | Editable non-technical staff |
| **QR generation** | HTTP action ke QR API (from v1.0 F2) | Reuse existing |
| **Printer hardware** | Zebra ZD421 (label) / Brother QL-820NWB (name tag) | Universal Print certified |
| **Fallback digital** | PDF email + QR code phone display | Zero-hardware fallback |

---

## 3. Badge Template Design

### 3.1. Badge Types

| Type | Ukuran | Material | Warna Border | Use Case |
|---|---|---|---|---|
| **Standard** | 85 × 54 mm | Paper/plastic clip | ⬜ Gray | Meeting biasa, delivery, maintenance |
| **VIP** | 100 × 75 mm (lanyard) | Premium plastic | 🟡 Gold | C-level, client important, board members |
| **Contractor** | 85 × 54 mm | Paper (warna kuning) | 🟠 Orange | Vendor multi-hari, konsultan |
| **Delivery** | 85 × 54 mm | Paper (quick print) | 🔵 Blue | Kurir, delivery driver (validity max 30 menit) |
| **Wristband** | 250 × 30 mm | Tyvek waterproof | Various | Event, mass visit |

### 3.2. Field Wajib di Setiap Badge

| Field | Location | Notes |
|---|---|---|
| **Photo** | Top left, 30×40mm | Wajib untuk badge >4 jam. Optional untuk delivery <30 min |
| **Nama Visitor** | Center, large font | Bold, min 18pt |
| **Perusahaan** | Below nama | Regular 12pt |
| **Host / Dept** | Middle | "To meet: Alice Wong (HR)" |
| **QR Code** | Bottom right, 20×20mm | Encode visit ID |
| **Badge Number** | Bottom left | Format: `B-YYYYMMDD-####` |
| **Valid Until** | Bottom center | Format: `24 Dec 2026 - 18:00` |
| **Company Logo** | Top right, watermark background | Company branding |
| **Area Allowed** | Bottom (side band) | Contoh: "Lobby + Meeting Room A" |
| **Emergency Contact** | Back side | "Emergency: ext 2000" |

### 3.3. VIP Special Additions

- 🟡 Gold border + hologram (jika hardware support)
- **VIP Badge Number**: `VIP-####` (distinct dari regular)
- **Host photo** ditambahkan (untuk security recognition)
- **Parking lot info** (Level Executive)
- **WiFi credentials premium** (network dedicated VIP)

### 3.4. Contractor Multi-day

- **Valid From** + **Valid Until** dates
- **Days permitted**: contoh "Mon-Fri only"
- **Areas restricted**: usually spesific project area only
- **Renewal date** (jika kontrak diperpanjang, badge di-extend bukan reprint)

### 3.5. Template Storage & Editing

Template disimpan di **SharePoint Document Library**:

```
sites/visman/templates/badges/
├── template_standard.html
├── template_vip.html
├── template_contractor.html
├── template_delivery.html
├── template_wristband.html
├── assets/
│   ├── logo.png
│   ├── hologram_pattern.png
│   └── icons/
└── README.md (panduan edit)
```

Template HTML pakai **Mustache-style placeholder**:

```html
<!-- template_standard.html -->
<!DOCTYPE html>
<html>
<head>
  <style>
    @page { size: 85mm 54mm; margin: 0; }
    body { font-family: 'Segoe UI', sans-serif; margin: 0; }
    .badge { width: 85mm; height: 54mm; padding: 3mm; box-sizing: border-box; }
    .header { display: flex; justify-content: space-between; }
    .photo { width: 30mm; height: 40mm; border: 1px solid #ccc; object-fit: cover; }
    .visitor-name { font-size: 14pt; font-weight: bold; margin-top: 2mm; }
    .company { font-size: 9pt; color: #666; }
    .qr { width: 15mm; height: 15mm; }
    .footer { position: absolute; bottom: 3mm; width: 79mm; display: flex; justify-content: space-between; font-size: 7pt; }
  </style>
</head>
<body>
  <div class="badge">
    <div class="header">
      <img src="data:image/png;base64,{{visitorPhotoBase64}}" class="photo"/>
      <div>
        <img src="{{companyLogoUrl}}" style="height:15mm;"/>
        <p style="font-size:7pt;text-align:right;">VISITOR</p>
      </div>
    </div>
    
    <div class="visitor-name">{{visitorName}}</div>
    <div class="company">{{visitorCompany}}</div>
    
    <p style="margin-top:2mm;font-size:9pt;">
      To meet: <strong>{{hostName}}</strong> ({{hostDept}})
    </p>
    <p style="font-size:8pt;">Area: {{areaAllowed}}</p>
    
    <img src="{{qrCodeUrl}}" class="qr" style="position:absolute; bottom:3mm; right:3mm;"/>
    
    <div class="footer">
      <span>{{badgeNumber}}</span>
      <span>Valid until: {{validUntil}}</span>
    </div>
  </div>
</body>
</html>
```

### 3.6. Populate Template — Power Automate

```text
[Action: Get file content — template_standard.html from SharePoint]
      ↓
[Action: Compose — Replace placeholders]
   - {{visitorPhotoBase64}}    → data URL photo
   - {{visitorName}}            → visit.VisitorName
   - {{visitorCompany}}         → visit.VisitorCompany
   - {{hostName}}               → visit.HostName
   - {{hostDept}}               → visit.HostDept
   - {{areaAllowed}}            → visit.AreaAllowed
   - {{qrCodeUrl}}              → visit.QRCodeUrl (from F2)
   - {{badgeNumber}}            → visit.BadgeNumber
   - {{validUntil}}             → visit.ValidUntil
   - {{companyLogoUrl}}         → env variable
      ↓
[Action: Convert HTML to PDF] (Encodian/Muhimbi/Adobe connector)
   → PDF binary
      ↓
[Send to Universal Print printer]
```

---

## 4. Print Queue Management

### 4.1. Tabel `visman_print_jobs` (baru)

| Kolom | Type | Deskripsi |
|---|---|---|
| **JobID** *(PK)* | Autonumber (PJ-000001) | PK |
| **VisitID** *(FK)* | Lookup → Visits | Link |
| **BadgeType** | Choice | Standard/VIP/Contractor/Delivery/Wristband |
| **PrinterID** | Text | Universal Print printer name |
| **PrinterLocation** | Text | Physical location (Lobby-A, Floor-2, etc) |
| **JobStatus** | Choice | `Queued` / `Printing` / `Completed` / `Failed` / `Cancelled` |
| **QueuedAt** | DateTime | Timestamp queue |
| **StartedAt** | DateTime | Actual print start |
| **CompletedAt** | DateTime | Print done |
| **FailureReason** | Text | Jika Failed |
| **RetryCount** | Number | Counter (max 3) |
| **IdempotencyKey** | Text (unique) | Prevent duplicate print (VisitID + BadgeType + Date) |
| **PDFBlobUrl** | URL | Preview PDF di SharePoint |
| **TriggeredBy** | Choice | `KioskAutoprint` / `ReceptionSave` / `AdminManual` / `BatchJob` / `Reprint` |
| **PageCount** | Number | Jumlah halaman (biasanya 1) |
| **PaperSize** | Text | 85x54 / 100x75 / dll |

### 4.2. Queue Priority

Print job di-order berdasarkan:

1. **Priority level** (VIP > Standard > Delivery)
2. **Trigger urgency** (KioskAutoprint = HIGH — visitor waiting; BatchJob = LOW)
3. **QueuedAt** timestamp (FIFO dalam priority yang sama)

### 4.3. Idempotency

Untuk prevent double-print:

```text
IdempotencyKey = SHA-256(VisitID + BadgeType + DATE(QueuedAt))

Before create PrintJob:
  Check if PrintJob dengan IdempotencyKey sama exists (Status=Completed)
    IF yes → return existing JobID (skip re-print)
    IF no → create new job
```

Contoh use case:
- Visitor scan QR di kiosk → F19 dipanggil
- Kiosk hang/tap ulang → F19 dipanggil lagi
- Idempotency check → detect duplicate → return existing job (bukan re-print)

---

## 5. Trigger Points & Automation

### 5.1. Automatic Triggers

| Trigger | Source | Badge Type | Condition |
|---|---|---|---|
| **On Check-in** (kiosk QR) | Kiosk App | Sesuai visit.VisitorType | Selalu (kecuali digital-only opt) |
| **On Walk-in Save** | Reception App | Standard (default) | Selalu |
| **On Pre-reg Approved** | Portal Power Pages | Digital badge only (email) | Auto — visitor cetak sendiri di kiosk saat arrive |
| **On VIP Approval** | Flow F3 approval complete | VIP | Auto |
| **On Auto Check-in via Face** | Kiosk face match success | Sesuai visit.VisitorType | Selalu |

### 5.2. Manual Triggers

| Trigger | UI | Use Case |
|---|---|---|
| **Batch print VIP today** | Reception app button | Pagi hari, cetak semua VIP scheduled |
| **Reprint badge** | Reception → visitor detail → menu ⋮ | Badge hilang/rusak |
| **Extend contractor badge** | Admin panel | Kontrak diperpanjang, extend badge validity date (re-issue) |
| **Print emergency badge** | Reception emergency panic → print evacuation list | Bukan badge visitor, tapi checklist headcount |

### 5.3. Flow F19 — PrintBadge (Main)

```text
[Trigger: Called from Canvas App / Reception App / Portal]
      ↓
[Input params]
   - visitID (guid)
   - badgeType (optional; default from Visit.VisitorType)
   - triggeredBy (KioskAutoprint / ReceptionSave / ...)
   - printerOverride (optional)
      ↓
[Idempotency check]
   Query PrintJobs WHERE IdempotencyKey = SHA256(visitID + badgeType + today)
   IF exists AND Status=Completed → return existing JobID
      ↓
[Get Visit + Visitor + Host records]
      ↓
[Determine template]
   Switch (badgeType):
     Standard    → template_standard.html
     VIP         → template_vip.html
     Contractor  → template_contractor.html
     Delivery    → template_delivery.html
     Wristband   → template_wristband.html
      ↓
[Get template content from SharePoint]
      ↓
[Populate template with data]
      ↓
[Get QR code URL] (from Badges table, generated by F2)
      ↓
[Convert HTML → PDF] (via Encodian/Muhimbi)
      ↓
[Determine target printer]
   IF printerOverride specified → use it
   ELSE → LookUp printer for location:
     - Kiosk location → nearest Zebra
     - Reception → Brother
     - VIP → premium printer (best quality)
      ↓
[Check printer status via Universal Print API]
   IF offline → jump to Fallback Logic (§7)
      ↓
[Enqueue to Universal Print]
      ↓
[Create PrintJob record — Status=Queued]
      ↓
[Wait for print completion] (poll status)
   IF Completed → PrintJob.Status = Completed
   IF Failed → jump to Retry Logic (§7)
      ↓
[Return status to caller]
   { success: true, jobId: PJ-000123, printerId: "Zebra-Lobby-A" }
```

---

## 6. Printer Hardware & Setup

### 6.1. Recommended Printers

| Model | Type | Media | Speed | Cost (indikatif) | Use Case |
|---|---|---|---|---|---|
| **Zebra ZD421** | Direct thermal label | Label roll 85×54 | 4 inch/sec | ~$500 | Standard/Contractor/Delivery |
| **Brother QL-820NWB** | Label thermal | Paper label DK series | 176 label/min | ~$300 | Standard (backup untuk Zebra) |
| **Zebra ZC300** | Card printer (plastic) | PVC card 85×54 mm | 30 sec/card | ~$1.500 | VIP (premium quality) |
| **Datacard SD160** | Card printer | PVC card | Fast | ~$2.000 | VIP high-volume |
| **Brother TZe wristband printer** | Continuous label | Tyvek 30mm | 60 mm/sec | ~$500 | Event wristband |

**Recommendation untuk 1 gedung tipikal**:
- 1× Zebra ZD421 (main, di lobby)
- 1× Brother QL-820NWB (backup)
- 1× Zebra ZC300 (untuk VIP, di reception)

**Total capex**: ~$2.300 hardware

### 6.2. Universal Print Setup

Universal Print = Microsoft cloud print service, native M365.

**Provisioning:**

1. Ke [Universal Print portal](https://admin.microsoft.com/#/UniversalPrint)
2. Register printer:
   - Method 1: **Universal Print connector** (software install di Windows machine, connect printer via USB/network)
   - Method 2: **Universal Print native support** (some Zebra/Brother models directly support UP without connector)
3. Assign license Universal Print (per printer)
4. Share printer ke Azure AD group `sg-visman-print-users`
5. Test print dari Power Automate

**Printer naming convention**:
```
[Location]-[Type]-[Number]
Contoh:
  LobbyA-Zebra-01
  LobbyA-Brother-02 (backup)
  Reception-ZC300-VIP
  Floor2-Zebra-01
```

### 6.3. Media Configuration

Setiap printer set-up dengan default media:

| Printer | Media Type | Loading |
|---|---|---|
| Zebra ZD421 | Label 85×54mm gap 3mm | Roll ~1.000 label |
| Brother QL-820 | Label DK-11201 (29×90mm) or DK-22205 (62mm continuous) | Roll ~400 label |
| Zebra ZC300 | PVC card 85×54mm CR80 | Cartridge 100 cards |

### 6.4. Firmware & Drivers

- Update firmware saat first install
- Setup **printer profile** di Universal Print portal:
  - Paper size (custom)
  - Print quality (600 dpi default)
  - Ribbon type (untuk thermal)
- Test print alignment grid — pastikan margins tepat

---

## 7. Retry & Fallback Logic

### 7.1. Failure Scenarios

| Failure | Cause | Handling |
|---|---|---|
| Printer offline | Cable unplugged, out of paper, power off | Retry dengan backup printer |
| Print job stuck | Driver issue, corruption | Cancel + retry |
| Media out (paper habis) | Refill needed | Alert Facility Team + fallback backup |
| Network error to Universal Print | Internet down | Retry + notify IT |
| PDF conversion failed | Template error, connector timeout | Log + fallback ke digital badge |
| Wrong media size | Loading paper salah | Manual intervention needed |

### 7.2. Retry Strategy

```text
Retry policy: 3 attempts, exponential backoff (5s, 15s, 45s)

Attempt 1 fail → Wait 5s → Retry same printer
Attempt 2 fail → Wait 15s → Try backup printer
Attempt 3 fail → Wait 45s → Try backup printer again
All 3 fail → Fallback logic
```

### 7.3. Fallback Logic

Kalau semua retry gagal:

**Fallback Level 1 — Backup Printer**
Try `[Location]-Brother-02` (jika printer utama Zebra fail)

**Fallback Level 2 — Digital Badge**
Kirim badge PDF + QR ke email visitor:
```
Subject: Your VisMan Badge (Digital)
Body:
  Halo [Name],
  
  Karena issue teknis di lobby printer, kami kirim badge digital.
  Silakan tunjukkan PDF/QR di HP Anda ke Security saat memasuki area.
  
  [PDF Badge attached]
  [Large QR code image inline]
  
  Terima kasih atas pengertiannya.
```

**Fallback Level 3 — Manual Paper Badge**
Alert Receptionist:
```
🚨 All printers unavailable. Please use manual badge template:
[Print Template PDF] (letterhead + fill by hand)
Visit: PJ-000123
Name: John Doe
```

**Fallback Level 4 — Verbal Escort**
Extreme case (rare) — Security escort visitor manually to host location, no badge issued. Log to AuditLog.

### 7.4. Auto-Alerts

Trigger Teams + Email alert ke Facility team jika:

- 🟡 Printer status `LowMedia` (< 10% paper remaining) — proactive
- 🟠 Printer offline > 5 menit
- 🔴 All lobby printers offline (critical)
- 🟠 Print job success rate < 90% dalam 1 jam (system-wide issue)

---

## 8. Multi-location & Load Balancing

### 8.1. Multi-Gedung Deployment

Enterprise dengan multiple gedung/kampus:

```text
Company HQ
├── Gedung A (main office)
│   ├── LobbyA-Zebra-01 (main)
│   ├── LobbyA-Brother-02 (backup)
│   └── LobbyA-ZC300-VIP
├── Gedung B (annex)
│   ├── LobbyB-Zebra-01
│   └── LobbyB-Brother-02
└── Gedung C (warehouse)
    └── LobbyC-Zebra-01
```

Rules:
- **Visitor default** → printer di gedung yang mereka arrive
- **Multi-gedung visitor** (contoh: visit ke Gedung A dan Gedung B same day) → cetak badge Gedung A saat check-in di A; badge extend/reprint saat move ke B
- **Cross-building printer** — kalau printer Gedung A rusak, TIDAK fallback ke Gedung B (jarak jauh); fallback ke digital badge saja

### 8.2. Load Balancing

Untuk lobby dengan >1 printer utama:

```text
Round-robin distribution:
  Print 1 → Printer 1
  Print 2 → Printer 2
  Print 3 → Printer 1
  ...
```

Atau **least-queue-first**:
```
Query current queue length via Universal Print API
Send to printer dengan queue terpendek
```

### 8.3. Rate Limiting per Printer

Untuk prevent overload:
- Max concurrent print job per printer: **5**
- Kalau exceed → queue di F19, wait for slot free
- Timeout 3 menit total wait — kalau tetap penuh → fallback

---

## 9. Cost & Consumables

### 9.1. Estimasi Cost per Visitor

**Standard badge (paper label)**:
- Media: ~$0.03 per label
- Ribbon (thermal transfer, kalau pakai): ~$0.01
- Total: ~$0.04 per badge

**VIP badge (PVC card)**:
- Card: ~$0.15
- Ribbon (color YMCKO): ~$0.35
- Total: ~$0.50 per VIP

**Digital badge**: $0 (email delivery)

### 9.2. Monthly Cost (Asumsi 2.000 visitor)

| Item | Volume | Cost |
|---|---|---|
| Standard paper badge (80%) | 1.600 | $64 |
| VIP PVC card (5%) | 100 | $50 |
| Contractor paper badge (10%) | 200 | $8 |
| Delivery paper badge (5%) | 100 | $4 |
| Universal Print license | 4 printers × $2 | $8 |
| Encodian / Muhimbi connector | Basic tier | $30 |
| **Total** | | **~$164/bulan** |

Break-even vs manual badge printing: 3-6 bulan ROI.

### 9.3. Cost Optimization

- ✅ **Digital badge as default** untuk delivery + one-time meeting (skip physical)
- ✅ **Reprint discipline** — reprint hanya jika lost/damaged, bukan re-issue harian untuk multi-day contractor
- ✅ **Bulk purchase** media (10K label roll lebih murah per unit)
- ✅ **Green initiative** — encourage digital-first, reduce paper

---

## 10. Monitoring & Alerts

### 10.1. Dashboard Metrics

Buat Power BI page atau dashboard:

| Metric | Target | Chart |
|---|---|---|
| Print success rate | > 99% | Line chart (daily) |
| Avg time (queue → complete) | < 30 detik | Line chart |
| Fallback trigger count | < 1% of prints | Bar chart per day |
| Consumable level per printer | > 10% | Gauge |
| Failure by reason | Top 3 | Pie chart |
| Cost per badge type | Budget vs actual | Bar chart |

### 10.2. Alerts (Teams + Email)

| Trigger | Severity | Notify |
|---|---|---|
| Media low (<10%) | 🟡 Warning | Facility team |
| Printer offline >5 min | 🟠 High | Facility + IT |
| All lobby printers down | 🔴 Critical | IT Manager + Ops Lead |
| Print success rate <90% in 1h | 🟠 High | IT team investigation |
| Failed >10 consecutive jobs | 🔴 Critical | Escalate to vendor |

### 10.3. Audit Log

Semua print action di-log ke `AuditLog`:

```
EventType: PRINT_JOB_CREATED / PRINT_JOB_COMPLETED / PRINT_JOB_FAILED / REPRINT / FALLBACK_USED
Data: JobID, VisitID, PrinterID, Duration, Reason
```

Retention: 90 hari (operational) atau selama audit compliance (7 tahun jika required).

---

## 11. Deployment Steps

### 11.1. Timeline: 2-3 Minggu

**Phase 1 — Hardware & Universal Print Setup (3-5 hari)**

1. Purchase printer hardware sesuai spec §6.1
2. Install physical + network setup di lobby
3. Provision Universal Print resource + license
4. Register printer via connector atau native
5. Test print direct dari Universal Print portal

**Phase 2 — Template Development (3-5 hari)**

6. Design badge template HTML (5 templates)
7. Upload ke SharePoint document library
8. Test convert HTML → PDF dengan Encodian
9. Iterate design & alignment
10. Get sign-off dari branding/marketing team

**Phase 3 — Backend Flow Development (3 hari)**

11. Buat tabel `visman_print_jobs`
12. Buat Flow F19 (PrintBadge) main
13. Buat Flow F20 (RetryFailedPrintJobs) scheduled every 5 min
14. Buat Flow F21 (PrinterHealthMonitor) scheduled every 15 min
15. Test end-to-end integration

**Phase 4 — Canvas App Integration (2 hari)**

16. Update Kiosk App: trigger F19 saat check-in success
17. Update Reception App: trigger F19 saat walk-in save
18. Update Admin panel: batch print + reprint UI
19. Test all trigger points

**Phase 5 — Testing & Rollout (3-5 hari)**

20. Load test (100 print jobs concurrent)
21. Failure simulation (printer offline, media out, network down)
22. Fallback verification
23. Pilot deployment 1 lobby
24. Full rollout after 1 week pilot success

### 11.2. Rollback Plan

Kalau ada masalah kritis:
- Disable auto-print di Kiosk/Reception (feature flag `VM_AutoBadgePrint`)
- Revert ke manual print (Receptionist klik Print button)
- Investigate + fix + re-deploy

---

## 12. Testing Checklist

### 12.1. Functional

- [ ] Kiosk QR scan → badge auto-print < 30 detik
- [ ] Walk-in registration Save → badge auto-print
- [ ] VIP visitor → cetak di VIP printer (PVC card)
- [ ] Contractor multi-day → 1 badge dengan validity range
- [ ] Delivery visitor → badge dengan expiry 30 menit
- [ ] Batch print VIP today (100 badges) → semua tercetak dalam 5 menit
- [ ] Reprint badge (lost) → new badge number, old di-void
- [ ] Extend contractor validity → reprint dengan new expiry date

### 12.2. Failure & Fallback

- [ ] Printer offline → fallback ke backup printer
- [ ] Both printers offline → fallback ke digital badge (email PDF)
- [ ] Network down → retry after network recover
- [ ] Media out → alert + fallback
- [ ] PDF conversion fail → log + notify IT
- [ ] Duplicate print request (idempotency) → tidak double-print

### 12.3. Quality

- [ ] Photo di badge jernih (>200 DPI)
- [ ] QR code readable (test scan dari 30cm)
- [ ] Nama visitor sesuai (test dengan nama unicode: Chinese, Arabic)
- [ ] Border/warna sesuai template
- [ ] Print alignment tidak crop content

### 12.4. Non-Functional

- [ ] Latency queue → complete: < 30 detik p95
- [ ] Throughput: 20 badges/menit peak
- [ ] Retry sukses rate: > 95%
- [ ] Universal Print uptime: > 99.9%

### 12.5. Security

- [ ] Print job hanya bisa di-trigger dari trusted source (Canvas App / Reception / Portal)
- [ ] Idempotency prevent duplicate
- [ ] Print job status logged di AuditLog
- [ ] PDF sensitive fields (ID number) tidak tercetak di badge (privacy)

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup (§7 Device Setup extended)
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — §4 Component + §7 Integration
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — F19-F21 baru
- [`FACE_RECOGNITION.md`](./FACE_RECOGNITION.md) — Face check-in trigger F19 auto
- [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) — Reception app integration
- [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md) — Kiosk app integration
- [Microsoft Universal Print docs](https://learn.microsoft.com/en-us/universal-print/)
- [Zebra ZD421 spec sheet](https://www.zebra.com/us/en/products/printers/desktop/zd421.html)
- [Brother QL-820NWB spec sheet](https://www.brother-usa.com/products/ql820nwb)

---

**Versi Dokumen**: 1.2
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: IT Operations Lead & Facility Manager
