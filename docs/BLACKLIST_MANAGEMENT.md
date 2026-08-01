# 🚫 VisMan — Blacklist Management (v1.1)

> Blueprint sistem **Blacklist Management** untuk memblokir visitor tertentu dari registrasi & check-in ke gedung. Cocok untuk kasus: mantan karyawan bermasalah, orang dengan security incident sebelumnya, atau visitor dengan larangan legal (restraining order).

---

## 📖 Daftar Isi

- [1. Overview & Use Cases](#1-overview--use-cases)
- [2. Data Model — Tabel Blacklist](#2-data-model--tabel-blacklist)
- [3. Business Logic — Cek Blacklist saat Registrasi](#3-business-logic--cek-blacklist-saat-registrasi)
- [4. Admin Panel — CRUD Blacklist](#4-admin-panel--crud-blacklist)
- [5. Power Automate Flow F8 — Alert Security](#5-power-automate-flow-f8--alert-security)
- [6. Security Roles & RBAC](#6-security-roles--rbac)
- [7. Audit Trail](#7-audit-trail)
- [8. Testing Checklist](#8-testing-checklist)
- [9. Deployment Steps](#9-deployment-steps)
- [10. Compliance & Legal Consideration](#10-compliance--legal-consideration)

---

## 1. Overview & Use Cases

### 1.1. Use Case Utama

| # | Skenario | Actor | Outcome |
|---|---|---|---|
| UC-01 | Mantan karyawan yang di-PHK karena misconduct mencoba masuk gedung | Receptionist | Sistem block otomatis + alert Security |
| UC-02 | Visitor sebelumnya pernah agresif ke staff | Admin | Add ke blacklist dengan expired date 1 tahun |
| UC-03 | Orang dengan restraining order legal | Admin (input via legal notice) | Permanent block + notification manager terkait |
| UC-04 | Blacklist tidak sengaja (false positive) | Visitor + Security | Bisa di-request unblock dengan approval |
| UC-05 | Visitor kompetitor bisnis mencoba masuk area sensitif | Security Officer | Block khusus area tertentu, boleh masuk lobby |

### 1.2. Prinsip Design

| # | Prinsip | Alasan |
|---|---|---|
| P1 | **Privacy-first** | Data blacklist sensitif → RBAC ketat + audit setiap CRUD |
| P2 | **Reversible** | Setiap blacklist punya `ExpiryDate` (bukan permanent unless legal) |
| P3 | **Match multi-key** | Match pakai kombinasi Name + IDNumber + Phone (agar tidak mudah dihindari) |
| P4 | **Fail-safe** | Kalau match ditemukan, **block by default** — bukan warning saja |
| P5 | **Transparency internal** | Semua Security Officer bisa lihat alasan block (untuk penanganan yang tepat) |
| P6 | **Approval untuk unblock** | Remove dari blacklist butuh dual-approval (Admin + Security Head) |

---

## 2. Data Model — Tabel Blacklist

### 2.1. Skema Tabel `visman_blacklist`

| Nama Kolom | Data Type | Required | Deskripsi |
|---|---|---|---|
| **BlacklistID** *(PK)* | Autonumber (BL-000001) | ✅ | Primary key auto-generated |
| **FullName** | Text (150) | ✅ | Nama lengkap sesuai ID |
| **IDNumber** | Text (50) | ✅ | Nomor KTP/SIM/Passport (encrypted at rest) |
| **IDType** | Choice | ✅ | KTP / SIM / Passport / Other |
| **PhoneNumber** | Phone (20) | ⬜ | Untuk cross-check tambahan |
| **Email** | Email (100) | ⬜ | Untuk cross-check tambahan |
| **Photo** | Image | ⬜ | Foto (jika ada dari kunjungan sebelumnya) |
| **Reason** | Choice | ✅ | Category alasan blacklist (lihat 2.2) |
| **ReasonDetail** | Multiline Text (1000) | ✅ | Deskripsi detail incident |
| **BlockedAreas** | Choice (Multi-select) | ⬜ | Area terlarang: `All`, `Server Room`, `Executive Floor`, `R&D Lab`, dst |
| **Severity** | Choice | ✅ | `Low` (warning only) / `Medium` (block + notify) / `High` (block + Security escort) |
| **AddedBy** | Lookup → SystemUsers | ✅ | User yang menambahkan (auto-fill) |
| **AddedDate** | DateTime | ✅ | Auto: NOW() saat create |
| **ApprovedBy** | Lookup → SystemUsers | ⬜ | Untuk severity `High`, butuh approval Manager |
| **ExpiryDate** | DateTime | ⬜ | Tanggal expired blacklist (blank = permanent) |
| **RelatedIncidentRef** | Text (100) | ⬜ | Nomor referensi incident report (link ke ITSM/security log) |
| **AttachmentEvidence** | File | ⬜ | Bukti pendukung (CCTV screenshot, laporan polisi, dll) |
| **Status** | Choice | ✅ | `Active` / `Expired` / `Removed` / `Under Review` |
| **RemovalReason** | Multiline Text (1000) | ⬜ | Alasan jika di-remove (untuk audit) |
| **RemovedBy** | Lookup → SystemUsers | ⬜ | Siapa yang remove |
| **RemovedDate** | DateTime | ⬜ | Kapan di-remove |

### 2.2. Reference Data — Blacklist Reason

Populate ke tabel `AppConfig` atau pisah ke choice set:

| Code | Label (ID) | Label (EN) | Severity Default |
|---|---|---|---|
| `MISCONDUCT` | Perilaku Tidak Pantas | Misconduct | Medium |
| `THEFT` | Pencurian | Theft | High |
| `HARASSMENT` | Pelecehan | Harassment | High |
| `VIOLENCE` | Kekerasan / Ancaman | Violence / Threat | High |
| `TRESPASS` | Percobaan Masuk Ilegal | Trespass Attempt | Medium |
| `LEGAL_ORDER` | Perintah Legal / Restraining Order | Legal Order | High (permanent) |
| `COMPETITOR` | Perwakilan Kompetitor (Area Sensitif) | Competitor (Sensitive Area) | Low |
| `EX_EMPLOYEE_FLAGGED` | Mantan Karyawan Dengan Catatan | Flagged Ex-employee | Medium |
| `OTHER` | Lainnya | Other | (custom) |

### 2.3. Relasi Antar Tabel

```text
┌──────────────────┐          ┌──────────────────┐
│    Blacklist     │          │    Visitors      │
├──────────────────┤          ├──────────────────┤
│PK BlacklistID    │          │PK VisitorID      │
│   FullName       │◄─ MATCH ►│   Name           │
│   IDNumber       │◄─ MATCH ►│   IDNumber       │
│   PhoneNumber    │◄─ MATCH ►│   Phone          │
│   Email          │◄─ MATCH ►│   Email          │
│   Reason         │          │                  │
│   Severity       │          │                  │
│   Status         │          │                  │
└──────────────────┘          └──────────────────┘
        │                              │
        │                              │ 1:N
        │                              ▼
        │                     ┌──────────────────┐
        │                     │      Visits      │
        │                     ├──────────────────┤
        │       (log block)   │FK BlacklistHitID │◄── Log jika visitor
        └─────────────────────┤   ...            │    yang dicoba adalah
                              └──────────────────┘    blacklisted
```

### 2.4. Tambahan Field di Tabel `Visits`

| Nama Kolom | Data Type | Deskripsi |
|---|---|---|
| **BlacklistHitID** *(FK)* | Lookup → Blacklist | Filled jika saat registrasi match dengan blacklist (untuk audit) |
| **BlacklistOverride** | Yes/No | True jika Admin manually override block (butuh alasan) |
| **BlacklistOverrideReason** | Multiline Text | Alasan override |

---

## 3. Business Logic — Cek Blacklist saat Registrasi

### 3.1. Kapan Cek Dijalankan

Cek blacklist dijalankan pada **3 titik**:

1. **Front-Office App** — saat Receptionist klik **Save** di form registrasi walk-in
2. **Kiosk App** — saat Visitor tap **Confirm** di form self check-in
3. **Power Pages Portal** — saat Visitor submit form pre-registration publik

### 3.2. Power Fx — Fungsi `CheckBlacklist`

Buat sebagai **component function** atau **behavior formula** di App.

```powerfx
// Component: cmpBlacklistCheck
// Property: OnCheck (behavior)

Set(
    varBlacklistHit,
    LookUp(
        'Blacklists',
        Status = 'Status (Blacklists)'.Active
        And (
            IsBlank(ExpiryDate) 
            Or ExpiryDate > Now()
        )
        And (
            // Match minimal 2 dari 3 field untuk mengurangi false positive
            (
                Lower(Trim(FullName)) = Lower(Trim(txtVisitorName.Text))
                And IDNumber = txtIDNumber.Text
            )
            Or (
                IDNumber = txtIDNumber.Text
                And PhoneNumber = txtPhone.Text
            )
            Or (
                Lower(Trim(FullName)) = Lower(Trim(txtVisitorName.Text))
                And PhoneNumber = txtPhone.Text
            )
        )
    )
);

If(
    !IsBlank(varBlacklistHit),
    // === MATCH FOUND ===
    Switch(
        varBlacklistHit.Severity,
        
        'Severity (Blacklists)'.High,
        // Severity HIGH: hard block + notify security via F8
        (
            Set(varBlockAction, "HARD_BLOCK");
            Notify(
                "🚫 Visitor is on blacklist (HIGH severity). Registration blocked. Security notified.",
                NotificationType.Error,
                10000
            );
            // Trigger F8 flow secara async
            F8_AlertSecurityBlacklistHit.Run(
                varBlacklistHit.BlacklistID,
                txtVisitorName.Text,
                txtIDNumber.Text,
                User().Email
            );
            // Log ke AuditLog
            Patch(
                'AuditLogs',
                Defaults('AuditLogs'),
                {
                    EventType: "BLACKLIST_HIT",
                    Severity: "High",
                    ActorEmail: User().Email,
                    Details: $"HIT on {varBlacklistHit.FullName} (BL: {varBlacklistHit.BlacklistID})",
                    Timestamp: Now()
                }
            )
        ),
        
        'Severity (Blacklists)'.Medium,
        // Severity MEDIUM: block + require admin override
        (
            Set(varBlockAction, "SOFT_BLOCK_OVERRIDABLE");
            Notify(
                "⚠️ Visitor is on blacklist (MEDIUM). Requires Admin override to proceed.",
                NotificationType.Warning,
                10000
            );
            Navigate(scrBlacklistOverride, ScreenTransition.None);
        ),
        
        'Severity (Blacklists)'.Low,
        // Severity LOW: warning, allow to proceed
        (
            Set(varBlockAction, "WARN_ONLY");
            Notify(
                $"ℹ️ Visitor previously flagged: {varBlacklistHit.Reason}. Proceed with caution.",
                NotificationType.Information,
                8000
            )
        )
    ),
    
    // === NO MATCH ===
    Set(varBlockAction, "PROCEED")
);
```

### 3.3. Flow di Save Button

```powerfx
// btnSaveVisitor.OnSelect
Set(varBlockAction, Blank());
cmpBlacklistCheck.OnCheck();

If(
    varBlockAction = "HARD_BLOCK",
    // Do nothing further; stay on screen
    Notify("Cannot save. Security has been notified.", NotificationType.Error),
    
    varBlockAction = "SOFT_BLOCK_OVERRIDABLE",
    // Navigation sudah handled di cmpBlacklistCheck, tunggu admin override
    false,
    
    // varBlockAction = "PROCEED" atau "WARN_ONLY"
    (
        // Save Visit as usual
        Patch(
            'Visits',
            Defaults('Visits'),
            {
                VisitorName: txtVisitorName.Text,
                // ... field lain ...
                BlacklistHitID: If(!IsBlank(varBlacklistHit), varBlacklistHit, Blank()),
                BlacklistOverride: false
            }
        );
        Navigate(scrSuccess, ScreenTransition.Fade)
    )
);
```

### 3.4. Screen Override untuk Severity Medium

**Screen**: `scrBlacklistOverride`

Isi screen:
- Label: **⚠️ Visitor Blocked**
- Detail visitor yang match
- **Reason** dari record Blacklist (readonly)
- Input **AdminPIN** (untuk verifikasi)
- Input **OverrideReason** (multiline, wajib min 20 char)
- Button **Cancel** → back to form
- Button **Override & Proceed** → validasi PIN → Save visit dengan `BlacklistOverride = true`

**Power Fx untuk Override Button:**

```powerfx
// btnOverrideProceed.OnSelect
If(
    txtAdminPIN.Text = LookUp('AppConfigs', Key = "AdminOverridePIN").Value 
    And Len(Trim(txtOverrideReason.Text)) >= 20,
    (
        Patch(
            'Visits',
            Defaults('Visits'),
            {
                VisitorName: txtVisitorName.Text,
                // ...
                BlacklistHitID: varBlacklistHit,
                BlacklistOverride: true,
                BlacklistOverrideReason: txtOverrideReason.Text
            }
        );
        // Log override ke AuditLog
        Patch(
            'AuditLogs',
            Defaults('AuditLogs'),
            {
                EventType: "BLACKLIST_OVERRIDE",
                Severity: "High",
                ActorEmail: User().Email,
                Details: $"OVERRIDE on {varBlacklistHit.FullName}. Reason: {txtOverrideReason.Text}",
                Timestamp: Now()
            }
        );
        Navigate(scrSuccess)
    ),
    Notify("Invalid PIN or reason too short (min 20 chars).", NotificationType.Error)
);
```

---

## 4. Admin Panel — CRUD Blacklist

Panel admin bisa dibuat sebagai:
- **Model-Driven App** (recommended, karena lebih cepat build & auto RBAC)
- Atau **screen tambahan** di Canvas App Front-Office (untuk admin role)

### 4.1. Screen List — `scrBlacklistList`

- Gallery dengan search bar (search by name atau ID)
- Filter: Status (`Active` / `Expired` / `Removed` / `All`)
- Filter: Severity (`Low` / `Medium` / `High`)
- Kolom tampil: Name, IDNumber (masked ****1234), Reason, Severity, ExpiryDate, AddedBy
- Tombol **➕ Add New**, **📊 Export Excel**, **🔍 Bulk Search**

### 4.2. Screen Detail — `scrBlacklistDetail`

Tab 1 — **Info**:
- Semua field dari tabel Blacklist
- Foto (jika ada)
- Attachment evidence (view + download)

Tab 2 — **History**:
- Semua Visit yang pernah trigger match ke record ini
- Status: `Blocked` / `Overridden` / `Warned`

Tab 3 — **Audit**:
- Log semua perubahan record ini (siapa edit, kapan, field apa)

Actions available:
- ✏️ **Edit** — modify field (butuh role Admin)
- 📅 **Extend Expiry** — perpanjang tanggal
- 🚫 **Remove from Blacklist** — soft delete (status `Removed`, butuh dual approval)
- 📥 **Export Record** — untuk legal audit

### 4.3. Form Add New — `scrBlacklistNew`

Field wajib:
- Full Name
- ID Type + ID Number
- Reason (dropdown category)
- Reason Detail (min 20 char)
- Severity (auto-suggested dari Reason, tapi bisa di-override)

Field optional:
- Phone, Email
- Photo (upload atau ambil dari existing Visitors table)
- Expiry Date (default: 1 tahun dari hari ini; blank = permanent)
- Blocked Areas (multi-select)
- Related Incident Ref
- Attachment Evidence

**Save Logic:**

```powerfx
// btnSaveBlacklist.OnSelect
If(
    // Validasi
    Len(Trim(txtFullName.Text)) > 3
    And Len(Trim(txtIDNumber.Text)) >= 5
    And Len(Trim(txtReasonDetail.Text)) >= 20,
    
    // Cek duplikat
    If(
        !IsBlank(
            LookUp(
                'Blacklists',
                IDNumber = txtIDNumber.Text
                And Status = 'Status (Blacklists)'.Active
            )
        ),
        Notify("This ID Number is already on active blacklist.", NotificationType.Error),
        
        // Save
        Patch(
            'Blacklists',
            Defaults('Blacklists'),
            {
                FullName: txtFullName.Text,
                IDNumber: txtIDNumber.Text,
                IDType: drpIDType.Selected.Value,
                PhoneNumber: txtPhone.Text,
                Email: txtEmail.Text,
                Reason: drpReason.Selected,
                ReasonDetail: txtReasonDetail.Text,
                Severity: drpSeverity.Selected,
                BlockedAreas: cbxBlockedAreas.SelectedItems,
                ExpiryDate: dtExpiry.SelectedDate,
                AddedBy: User(),
                AddedDate: Now(),
                Status: 'Status (Blacklists)'.Active,
                RelatedIncidentRef: txtIncidentRef.Text
            }
        );
        // Audit log
        Patch(
            'AuditLogs',
            Defaults('AuditLogs'),
            {
                EventType: "BLACKLIST_ADDED",
                Severity: "High",
                ActorEmail: User().Email,
                Details: $"Added {txtFullName.Text} (ID: {txtIDNumber.Text})",
                Timestamp: Now()
            }
        );
        Notify("Added to blacklist successfully.", NotificationType.Success);
        Navigate(scrBlacklistList)
    ),
    Notify("Please fill required fields (Name >3 chars, ID >=5 chars, Reason detail >=20 chars).", NotificationType.Warning)
);
```

### 4.4. Screen Remove — Dual Approval

Untuk remove dari blacklist butuh **dual approval**:

1. **Step 1**: Admin klik **Remove** → status jadi `Under Review` + trigger flow F8.Remove
2. **Step 2**: Security Head dapat email approval → klik Approve/Reject
3. **Step 3**: Jika approved → status jadi `Removed` + log audit

Implementasi via **Approvals connector** (built-in Power Automate).

---

## 5. Power Automate Flow F8 — Alert Security

**Nama Flow**: `VM_F8_BlacklistAlert`

**Trigger**: Manual (dipanggil dari Canvas App via `.Run()`) atau otomatis dari Dataverse trigger saat `Visits.BlacklistHitID` != null.

### 5.1. Skema Flow

```text
[Trigger: Manual from Canvas App]
      ↓
   Input params:
   - BlacklistID (string)
   - AttemptedName (string)
   - AttemptedID (string)
   - ActorEmail (string)
      ↓
[Action 1: Get Blacklist record from Dataverse]
      ↓
[Action 2: Get Security Head email from AppConfig]
      ↓
[Action 3: Compose adaptive card]
      ↓
[Parallel branch]
   ├─ [Post message to Teams channel 'Security Alerts']
   ├─ [Send email HIGH PRIORITY to Security Head + CC Admin]
   ├─ [Send SMS via Twilio ke Security Officer on duty]  (jika VM_EnableSMS = true)
   └─ [Log to Dataverse AuditLog table]
      ↓
[Action 4: Return status 'notified' ke Canvas App]
```

### 5.2. Adaptive Card Teams

```json
{
  "type": "AdaptiveCard",
  "version": "1.4",
  "body": [
    {
      "type": "TextBlock",
      "text": "🚨 BLACKLIST HIT DETECTED",
      "size": "Large",
      "weight": "Bolder",
      "color": "Attention"
    },
    {
      "type": "FactSet",
      "facts": [
        { "title": "Blacklist ID:", "value": "@{triggerBody()?['BlacklistID']}" },
        { "title": "Name Attempted:", "value": "@{triggerBody()?['AttemptedName']}" },
        { "title": "ID Number:", "value": "@{triggerBody()?['AttemptedID']}" },
        { "title": "Original Reason:", "value": "@{outputs('Get_Blacklist')?['body/Reason']}" },
        { "title": "Severity:", "value": "@{outputs('Get_Blacklist')?['body/Severity']}" },
        { "title": "Reported By:", "value": "@{triggerBody()?['ActorEmail']}" },
        { "title": "Time:", "value": "@{utcNow()}" }
      ]
    },
    {
      "type": "TextBlock",
      "text": "Immediate action required: verify visitor identity at lobby and escort out if confirmed.",
      "wrap": true,
      "color": "Warning"
    }
  ],
  "actions": [
    {
      "type": "Action.OpenUrl",
      "title": "View Full Blacklist Record",
      "url": "https://apps.powerapps.com/play/e/[env]/a/[appid]?screen=BlacklistDetail&id=@{triggerBody()?['BlacklistID']}"
    },
    {
      "type": "Action.OpenUrl",
      "title": "Contact Receptionist Now",
      "url": "sip:reception@perusahaan.com"
    }
  ]
}
```

### 5.3. Email Template

```
Subject: 🚨 [URGENT] Blacklist Hit — {AttemptedName}
From: visman@perusahaan.com
Priority: HIGH
To: security-head@perusahaan.com
CC: admin@perusahaan.com

Halo Security Team,

Sistem VisMan mendeteksi upaya registrasi visitor yang ada di daftar blacklist:

┌────────────────────────────────────────────────┐
│ NAMA:      {AttemptedName}
│ ID:        {AttemptedID}
│ SEVERITY:  {Severity}
│ ALASAN:    {Reason}
│ LOKASI:    Reception / Kiosk / Portal
│ WAKTU:     {Timestamp}
│ REPORTER:  {ActorEmail}
└────────────────────────────────────────────────┘

TINDAKAN SEGERA:
1. Konfirmasi identitas visitor di lobby
2. Jika confirmed → escort keluar gedung sesuai SOP
3. Update incident log

Detail lengkap: [View Blacklist Record]

Regards,
VisMan System
```

---

## 6. Security Roles & RBAC

Berdasarkan keputusan project: **Admin + Security Officer** yang boleh manage blacklist.

### 6.1. Update Security Role Matrix

| Role | Create Blacklist | Read Blacklist | Edit Blacklist | Remove Blacklist | View Match History |
|---|---|---|---|---|---|
| **VisMan Admin** | ✅ | ✅ (all fields) | ✅ | ✅ (initiate) | ✅ |
| **VisMan Security** | ✅ | ✅ (all fields) | ✅ (own records only) | ⬜ (approver only) | ✅ |
| **VisMan Receptionist** | ⬜ | ✅ (limited: name + severity flag only, no reason detail) | ⬜ | ⬜ | ⬜ |
| **VisMan Host** | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ |
| **VisMan Manager** | ⬜ | ✅ (aggregate stats only via BI, no PII) | ⬜ | ⬜ | ⬜ |

### 6.2. Field-Level Security (FLS)

Field sangat sensitif di-protect dengan FLS:

| Field | Read | Write |
|-------|-------|--------|
| `IDNumber` | Admin, Security | Admin, Security |
| `Photo` | Admin, Security | Admin, Security |
| `ReasonDetail` | Admin, Security | Admin, Security |
| `AttachmentEvidence` | Admin, Security Head only | Admin only |
| `Severity` | All (with FLS mask untuk Reception) | Admin, Security |

### 6.3. Row-Level Security via Business Unit

- Untuk enterprise multi-branch: Blacklist bisa scoped **per Business Unit** (contoh: Jakarta branch tidak lihat blacklist Surabaya branch)
- Atau **Global** untuk security tinggi (default v1.1)

---

## 7. Audit Trail

Setiap aksi terhadap blacklist **wajib dilog** ke tabel `AuditLog`.

### 7.1. Event Types

| EventType | Trigger | Severity | Data Logged |
|---|---|---|---|
| `BLACKLIST_ADDED` | New record created | High | Actor, target name+ID, reason |
| `BLACKLIST_EDITED` | Field changed | Medium | Field changed, old→new value |
| `BLACKLIST_REMOVED` | Status → Removed | High | Actor, approver, reason |
| `BLACKLIST_HIT` | Visitor match saat register | High | Actor (Receptionist/Visitor), Blacklist ID |
| `BLACKLIST_OVERRIDE` | Admin override severity Medium | Critical | Actor, PIN used, reason |
| `BLACKLIST_ACCESS` | User buka detail record | Low | Actor, record accessed |

### 7.2. Retention

- Audit log blacklist: **retain 7 tahun** (compliance)
- Tidak boleh di-hard-delete (immutable via Dataverse trigger)

---

## 8. Testing Checklist

### 8.1. Functional Testing

- [ ] Add new blacklist dengan semua field valid → saved sukses
- [ ] Add duplikat ID Number → error validation
- [ ] Add tanpa Reason Detail → error validation
- [ ] Match visitor dengan blacklist Severity `High` → hard block, F8 triggered
- [ ] Match visitor dengan Severity `Medium` → override screen muncul
- [ ] Match visitor dengan Severity `Low` → warning tampil, proceed OK
- [ ] Match menggunakan Name+Phone (bukan IDNumber) → tetap terdeteksi
- [ ] Override dengan PIN benar → visit tersimpan dengan flag
- [ ] Override dengan PIN salah → error
- [ ] Extend expiry date → status tetap `Active`
- [ ] Auto-expire saat ExpiryDate < NOW() (via daily scheduled flow) → status jadi `Expired`
- [ ] Remove dengan single admin only → error, butuh dual approval

### 8.2. Security Testing

- [ ] Receptionist coba akses full IDNumber → masked
- [ ] Host coba buka BlacklistList → access denied
- [ ] SQL/formula injection attempt di search → sanitized
- [ ] Concurrent add same ID (race condition) → hanya 1 record berhasil
- [ ] Export Excel oleh Admin → berhasil (dengan watermark)
- [ ] Export oleh Security → blocked (compliance policy)

### 8.3. F8 Alert Testing

- [ ] Trigger F8 → Teams message delivered < 30 detik
- [ ] Email sampai ke Security Head < 60 detik
- [ ] SMS delivered (jika `VM_EnableSMS = true`)
- [ ] Log tercatat di AuditLog dengan EventType `BLACKLIST_HIT`

---

## 9. Deployment Steps

### 9.1. Prasyarat

- ✅ VisMan v1.0 sudah deployed (semua 7 tabel core sudah ada)
- ✅ Admin punya role **System Administrator** di target env
- ✅ Approval untuk data sensitif sudah didapat dari Legal/HR

### 9.2. Langkah Deployment

1. **Buat tabel `visman_blacklist`** di Solution:
   - Solutions → VisMan → New Table
   - Import field sesuai schema di §2.1
   - Set primary field = FullName
   - Enable **Audit** di Table properties

2. **Update tabel `visman_visit`**:
   - Add field `BlacklistHitID` (Lookup)
   - Add field `BlacklistOverride` (Yes/No)
   - Add field `BlacklistOverrideReason` (Multiline text)

3. **Import Choice Sets**:
   - `visman_blacklist_reason` (9 values dari §2.2)
   - `visman_blacklist_severity` (3 values)
   - `visman_blocked_areas` (customize per company)

4. **Update Security Roles**:
   - Duplicate role `VisMan Admin` → tambah permission untuk table Blacklist
   - Duplicate role `VisMan Security` → tambah permission (with FLS)
   - Update `VisMan Receptionist` → read-only limited field

5. **Import Flow F8** (`VM_F8_BlacklistAlert`):
   - Set connection references (Teams, Outlook, Dataverse)
   - Update `Security Head email` di Environment Variable

6. **Deploy Canvas App Component** `cmpBlacklistCheck`:
   - Import ke Front-Office App & Kiosk App
   - Bind ke event `OnSave` di Save button

7. **Deploy Screen Baru**:
   - `scrBlacklistList`, `scrBlacklistDetail`, `scrBlacklistNew`, `scrBlacklistOverride`

8. **Set Environment Variables**:
   - `VM_AdminOverridePIN` (rotasi 3 bulan sekali)
   - `VM_SecurityHeadEmail`
   - `VM_BlacklistRetentionYears` (default: 7)

9. **Testing di UAT**:
   - Jalankan semua test case di §8

10. **Rollout ke Prod** dengan komunikasi ke user:
   - Receptionist training 30 menit
   - Admin training 1 jam
   - Security training 1 jam

### 9.3. Rollback Plan

Jika ada issue post-deployment:
- Uninstall Solution v1.1 → auto rollback ke v1.0
- Data blacklist tetap ter-preserve (tidak ikut hilang, karena kolom sudah ada di schema)
- Reactivate saat masalah teratasi

---

## 10. Compliance & Legal Consideration

### 10.1. UU PDP Indonesia (No. 27/2022)

⚠️ **Penting**: Blacklist berisi PII sensitif → harus comply dengan UU PDP.

Kewajiban:
- ✅ **Legal basis** yang jelas untuk memblacklist seseorang (harus documented; contoh: incident report, court order)
- ✅ **Data minimization** — hanya simpan field yang benar-benar diperlukan
- ✅ **Right to be informed** — subjek berhak tahu kalau dia di-blacklist (kecuali ada exception legal)
- ✅ **Right to erasure** — jika alasan sudah tidak valid → subjek bisa minta di-hapus (dengan legal review)
- ✅ **Retention limit** — 7 tahun default; setelah itu wajib hard-delete atau anonymize
- ✅ **Cross-border transfer** — jika Dataverse region beda dengan lokasi visitor → notifikasi

### 10.2. Internal Policy Requirements

Sebelum go-live, siapkan dokumen berikut (di-review Legal):

1. **Blacklist Policy Document** — kriteria kapan seseorang boleh di-blacklist
2. **Data Protection Impact Assessment (DPIA)** — untuk feature blacklist
3. **Escalation Matrix** — untuk kasus dispute (visitor claim salah blacklist)
4. **Removal Criteria** — kondisi kapan seseorang boleh di-remove
5. **Training material** untuk staff yang bisa akses fitur ini

### 10.3. Notification Requirement

- Signage di lobby: **"Kunjungan Anda terekam dan dicocokkan dengan database keamanan sesuai UU PDP No. 27/2022"**
- Consent checkbox di form registrasi
- Privacy notice di email pre-registration

### 10.4. Special Cases

| Case | Handling |
|---|---|
| Legal restraining order | Attach dokumen legal di `AttachmentEvidence`. Set expiry = tanggal expired order |
| False positive (name similar) | Provide **appeal channel** via email `privacy@perusahaan.com` |
| Visitor request removal | Ticket ke Admin → review dokumen → dual approval → hapus |
| Data subject request (UU PDP) | Response max **72 jam** — via Data Protection Officer (DPO) |

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview project
- [`../DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Skema Dataverse (akan di-update)
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup end-to-end (Phase 12: Security & Compliance)
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — Section 8: Security Architecture
- [`USER_GUIDE.md`](./USER_GUIDE.md) — Section 5: Panduan Security Officer
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — Blueprint 7 flows existing (F8 baru)
- [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) — Front-Office app (akan di-extend)

---

**Versi Dokumen**: 1.1
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: Solution Architect & Data Protection Officer
