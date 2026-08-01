# 👤 VisMan — Face Recognition (v1.2)

> Blueprint **face recognition** untuk mempercepat check-in visitor (khususnya *returning visitor* & VIP) dan meningkatkan security lewat verifikasi biometrik.
>
> **Tech stack**: **Azure AI Face API** (Cognitive Services)
> **Retention**: Face template disimpan max **12 bulan** untuk returning visitor, dengan **consent renewal setiap 6 bulan**. Session-only untuk visitor umum yang tidak opt-in.

---

## 📖 Daftar Isi

- [1. Overview & Use Cases](#1-overview--use-cases)
- [2. ⚠️ Prasyarat Legal & Ethical](#2--prasyarat-legal--ethical)
- [3. Architecture Overview](#3-architecture-overview)
- [4. Azure Face API Setup](#4-azure-face-api-setup)
- [5. Data Model — Face Enrollment](#5-data-model--face-enrollment)
- [6. Enrollment Flow — Registering a Face](#6-enrollment-flow--registering-a-face)
- [7. Verification Flow — Check-in Match](#7-verification-flow--check-in-match)
- [8. Confidence Threshold & Fallback](#8-confidence-threshold--fallback)
- [9. Consent Management](#9-consent-management)
- [10. Data Retention & Deletion](#10-data-retention--deletion)
- [11. Security & Anti-Spoofing](#11-security--anti-spoofing)
- [12. Fairness & Bias Testing](#12-fairness--bias-testing)
- [13. Cost Estimation](#13-cost-estimation)
- [14. Deployment Steps](#14-deployment-steps)
- [15. Testing Checklist](#15-testing-checklist)
- [16. Compliance & DPIA](#16-compliance--dpia)

---

## 1. Overview & Use Cases

### 1.1. Use Cases

| # | Skenario | Actor | Benefit |
|---|---|---|---|
| UC-01 | Returning VIP visitor tiba di lobby | Visitor | Auto-recognize di kiosk, ~5 detik check-in tanpa scan QR/isi form |
| UC-02 | Konsultan yang datang mingguan | Consultant | Enrollment 1× di visit pertama, check-in otomatis kunjungan berikutnya |
| UC-03 | Blacklisted person mencoba masuk pakai identitas berbeda | Security | Face match dengan record blacklist → alert Security via F8 |
| UC-04 | Verifikasi identitas walk-in visitor dengan ID card | Receptionist | Match face di ID card dengan face live untuk deteksi ID palsu |
| UC-05 | Emergency headcount saat evakuasi | Security | Cross-check face vs foto badge untuk verifikasi visitor yang hadir |

### 1.2. Prinsip Design

| # | Prinsip | Implementasi |
|---|---|---|
| P1 | **Consent-first** | Face enrollment **wajib opt-in eksplisit**. Default = tidak enroll. |
| P2 | **Purpose limitation** | Face template **HANYA** untuk verifikasi masuk gedung. Tidak untuk marketing/profiling/AI training. |
| P3 | **Data minimization** | Simpan **face template (embedding)** — bukan foto asli. Foto asli di-delete setelah embedding. |
| P4 | **Time-bound** | Retention max 12 bulan; auto-delete jika visitor tidak kunjungan > 6 bulan. |
| P5 | **Right to opt-out** | Visitor bisa hapus enrollment kapan saja via email `privacy@perusahaan.com`. |
| P6 | **Fallback graceful** | Face match gagal → fallback ke QR / manual check-in. Tidak ada visitor yang **ditolak** karena face saja. |
| P7 | **No profiling** | Sistem tidak track behavior/pattern dari face. Face = key untuk match saja. |
| P8 | **Fairness aware** | Test bias across gender, age, ethnicity. Threshold tidak boleh diskriminatif. |
| P9 | **Anti-spoofing** | Live detection (bukan foto/video/mask) via Azure Face liveness. |
| P10 | **Auditable** | Setiap face match/enrollment di-log audit. Full traceability. |

---

## 2. ⚠️ Prasyarat Legal & Ethical

**PENTING**: Face recognition = **biometric data** = paling sensitif menurut UU PDP No. 27/2022. **JANGAN DEPLOY** sebelum:

### 2.1. Legal Prerequisites

- ✅ **DPIA (Data Protection Impact Assessment)** completed & signed off by DPO
- ✅ **Legal basis** documented: **explicit consent** (bukan legitimate interest)
- ✅ **Privacy Policy** updated dengan section face recognition
- ✅ **Retention policy** documented (12 bulan + auto-delete)
- ✅ **Data subject rights** procedure ready (access, deletion, portability)
- ✅ **Breach notification plan** (72 jam ke Kementerian Kominfo jika terjadi kebocoran)
- ✅ **Cross-border transfer disclosure** — Azure region location visible ke visitor

### 2.2. Ethical Prerequisites

- ✅ **Fairness audit** planned (test akurasi across gender, age, skin tone)
- ✅ **Human oversight** — semua HIGH severity match butuh human confirmation (bukan fully automated)
- ✅ **Alternative available** — visitor yang refuse face recognition tetap bisa masuk via QR/manual (equal service)
- ✅ **Transparency** — signage di lobby jelas menjelaskan penggunaan face recognition + tempat akses lebih detail
- ✅ **No discriminatory rejection** — face match gagal ≠ reject visitor (fallback always available)

### 2.3. Governance

Bentuk **Face Recognition Governance Committee** dengan anggota:
- 🎯 IT Security Lead
- ⚖️ Data Protection Officer (DPO)
- 🏛 Legal Counsel
- 👥 HR / People Ops (untuk employee/host)
- 🧑‍💼 Business Sponsor

Rapat review **quarterly**:
- Statistik false positive/negative rate
- Bias metrics per demographic
- Data subject requests received & handled
- Insiden atau near-miss

---

## 3. Architecture Overview

### 3.1. Component Diagram

```text
┌───────────────────────────────────────────────────────────────┐
│                     KIOSK / RECEPTION                          │
│                                                                │
│  ┌────────────────┐   ┌────────────────┐   ┌───────────────┐  │
│  │ Camera capture │──►│ Liveness check │──►│ Face detect   │  │
│  │ (webcam/kiosk) │   │ (Azure Face)   │   │ (Azure Face)  │  │
│  └────────────────┘   └────────────────┘   └───────┬───────┘  │
│                                                     │          │
└─────────────────────────────────────────────────────┼──────────┘
                                                      │
                                     HTTPS + Managed Identity
                                                      │
                                                      ▼
                              ┌─────────────────────────────────┐
                              │  Azure AI Face API              │
                              │  (Cognitive Services)           │
                              │                                 │
                              │  • DetectFace                   │
                              │  • VerifyFaceToFace             │
                              │  • IdentifyFaceInPersonGroup    │
                              │  • Liveness (anti-spoofing)     │
                              └────────────┬────────────────────┘
                                           │
                                           ▼
                              ┌─────────────────────────────────┐
                              │  Azure PersonGroup Storage      │
                              │  (managed by Azure Face)        │
                              │                                 │
                              │  PersonGroup: "visman-enrolled" │
                              │   ├─ Person: visitor_[id]       │
                              │   │   └─ Face template (blob)   │
                              │   ├─ Person: vip_[id]           │
                              │   └─ Person: blacklist_[id]     │
                              └────────────┬────────────────────┘
                                           │
                        Sync metadata      │       Face template
                        via Power Automate │       stays in Azure
                                           ▼
                              ┌─────────────────────────────────┐
                              │  Dataverse (VisMan)             │
                              │                                 │
                              │  Table: FaceEnrollments 🆕     │
                              │  • VisitorID (FK)               │
                              │  • AzurePersonID                │
                              │  • ConsentDate, ConsentRenewal  │
                              │  • EnrolledAt, ExpiresAt        │
                              │  • Status                       │
                              └─────────────────────────────────┘
```

### 3.2. Key Architectural Decisions

- ✅ **Face template STAYS in Azure Face** (Microsoft-managed, encrypted). Tidak disimpan di Dataverse atau file lokal.
- ✅ **Dataverse hanya simpan metadata** (Person ID reference, consent info, timestamps) — bukan biometric data.
- ✅ **No image retention** — foto asli di-delete dari kiosk memory setelah embedding generated. Tidak ada blob storage untuk raw photo.
- ✅ **Managed Identity** untuk auth ke Azure Face API — no API key hardcoded.
- ✅ **Regional data residency** — Azure Face API region = **Southeast Asia** (Singapore) untuk minimize cross-border transfer.

### 3.3. Data Flow untuk Enrollment vs Verification

**Enrollment** (visit pertama, opt-in):
```
Camera → Detect → Liveness → Consent screen → Send to Azure Face → PersonGroup create → Save metadata di Dataverse
```

**Verification** (visit berikutnya, otomatis):
```
Camera → Detect → Liveness → Query Azure Face Identify → Match confidence → If ≥0.8: Success → Auto check-in
                                                                          → If <0.8: Fallback to QR/manual
```

---

## 4. Azure Face API Setup

### 4.1. Resource Provisioning

```bash
# Login ke Azure
az login

# Set subscription
az account set --subscription <sub-id>

# Create resource group
az group create --name rg-visman-face-prod --location southeastasia

# Create Cognitive Services (Face) resource
az cognitiveservices account create \
  --name cog-visman-face-prod \
  --resource-group rg-visman-face-prod \
  --kind Face \
  --sku S0 \
  --location southeastasia \
  --yes

# Enable Managed Identity
az cognitiveservices account identity assign \
  --name cog-visman-face-prod \
  --resource-group rg-visman-face-prod

# Get endpoint
az cognitiveservices account show \
  --name cog-visman-face-prod \
  --resource-group rg-visman-face-prod \
  --query "properties.endpoint" -o tsv
# → https://cog-visman-face-prod.cognitiveservices.azure.com/
```

### 4.2. Enable Limited Access Features

Face API di Azure adalah **Limited Access feature** (per Microsoft Responsible AI policy). Butuh **application form**:

1. Buka [https://aka.ms/facerecognition](https://aka.ms/facerecognition)
2. Isi form dengan:
   - Use case description (Visitor Management)
   - Consent mechanism
   - Retention policy
   - Bias mitigation plan
3. Submit → tunggu approval Microsoft (biasanya 5-10 hari kerja)
4. Setelah approved → enable features: `Identification`, `Verification`, `Liveness`

### 4.3. Buat PersonGroup

PersonGroup = kumpulan "Person" (visitor enrolled). VisMan pakai 2 group:

```http
PUT https://cog-visman-face-prod.cognitiveservices.azure.com/face/v1.0-preview/persongroups/visman-enrolled
Content-Type: application/json
{
  "name": "VisMan Enrolled Visitors",
  "userData": "Production enrollment for returning visitors",
  "recognitionModel": "recognition_04"
}
```

Group kedua khusus **blacklist visual match**:
```http
PUT .../persongroups/visman-blacklist
{
  "name": "VisMan Blacklist Visual Match",
  "recognitionModel": "recognition_04"
}
```

### 4.4. Recognition Model

**Recommended**: `recognition_04` (paling akurat, released 2021, support ekstensif untuk semua demographic).

Jangan pakai `recognition_01`/`02` (deprecated).

---

## 5. Data Model — Face Enrollment

### 5.1. Skema Tabel `visman_face_enrollment`

| Nama Kolom | Data Type | Required | Deskripsi |
|---|---|---|---|
| **EnrollmentID** *(PK)* | Autonumber (FE-000001) | ✅ | PK |
| **VisitorID** *(FK)* | Lookup → Visitors | ✅ | Link ke record Visitor |
| **AzurePersonID** | Text (50) | ✅ | UUID dari Azure PersonGroup |
| **AzurePersonGroup** | Choice | ✅ | `visman-enrolled` / `visman-blacklist` |
| **ConsentDate** | DateTime | ✅ | Tanggal consent diberikan |
| **ConsentDocumentUrl** | URL | ✅ | Link ke signed consent form (SharePoint) |
| **ConsentVersion** | Text (10) | ✅ | Version privacy policy saat consent (contoh: `v2.3`) |
| **ConsentRenewalDue** | DateTime | ✅ | ConsentDate + 6 bulan (auto-calc) |
| **EnrolledAt** | DateTime | ✅ | Timestamp enrollment |
| **EnrolledByEmail** | Email | ✅ | Siapa yang facilitate enrollment (Receptionist/self) |
| **ExpiresAt** | DateTime | ✅ | EnrolledAt + 12 bulan |
| **LastMatchedAt** | DateTime | ⬜ | Auto-update saat successful match |
| **MatchCount** | Number | ⬜ | Counter successful matches (untuk analytics) |
| **Status** | Choice | ✅ | `Active` / `ConsentPending` / `Expired` / `Revoked` / `AutoDeleted` |
| **RevokedReason** | Multiline | ⬜ | Jika Status=Revoked: alasan |
| **RevokedAt** | DateTime | ⬜ | Kapan revoked |
| **RevokedBy** | Email | ⬜ | Yang initiate revocation |
| **DemographicMetadata** | Multiline (JSON) | ⬜ | Age range, gender inferred (untuk bias monitoring — anonymized) |

### 5.2. Skema Tabel `visman_face_match_log`

Log setiap face match attempt (untuk audit + bias monitoring):

| Nama Kolom | Data Type | Deskripsi |
|---|---|---|
| **LogID** *(PK)* | Autonumber | PK |
| **Timestamp** | DateTime | Waktu attempt |
| **Location** | Text | Kiosk ID / Reception PC |
| **DetectedFace** | Yes/No | True kalau ada wajah terdeteksi |
| **LivenessResult** | Choice | `RealFace` / `Spoof` / `Uncertain` |
| **MatchAttempted** | Yes/No | True kalau proceed ke Identify |
| **MatchResult** | Choice | `Success` / `NoMatch` / `LowConfidence` / `Error` |
| **MatchedEnrollmentID** | Lookup → FaceEnrollments | Jika match, referenced record |
| **Confidence** | Decimal (0-1) | Score confidence dari Azure |
| **FallbackUsed** | Choice | `None` / `QR` / `Manual` / `Refused` |
| **ProcessingTimeMs** | Number | Latency total (untuk performance monitoring) |
| **DemographicInferred** | Multiline (JSON) | Age/gender inferred (untuk bias analysis, anonymized) |

### 5.3. Extend Tabel `Visitors`

| Kolom | Type | Deskripsi |
|---|---|---|
| **FaceEnrollmentID** *(FK)* | Lookup | Link ke enrollment record (jika ada) |
| **FaceConsentStatus** | Choice | `NotAsked` / `Refused` / `Consented` / `Expired` |

### 5.4. Extend Tabel `Visits`

| Kolom | Type | Deskripsi |
|---|---|---|
| **CheckInMethod** | Choice | `QR` / `FaceRecognition` / `Manual` / `PortalReg` |
| **FaceMatchConfidence** | Decimal | Score jika check-in via face |

---

## 6. Enrollment Flow — Registering a Face

Enrollment adalah **opt-in eksplisit** — visitor harus setuju.

### 6.1. When to Offer Enrollment

Enrollment ditawarkan pada:
- ✅ Setelah **visit ke-3** dari visitor sama (indicator returning visitor)
- ✅ Saat **VIP designation** oleh Host
- ✅ Manual trigger oleh Receptionist untuk consultant/vendor rutin
- ❌ **BUKAN** untuk one-time visitor (data minimization)

### 6.2. Consent Screen (Kiosk atau Reception App)

**Screen**: `scrFaceConsent`

**Layout**:
```
┌──────────────────────────────────────────────────────┐
│  🎯 Faster Check-in Next Time?                        │
│                                                      │
│  Enroll your face for auto check-in on future visits.│
│  You'll skip the QR code / form steps.               │
│                                                      │
│  ✅ Faster check-in (~5 seconds)                     │
│  🔒 Face template stored securely in Microsoft cloud │
│  🕐 Auto-deleted after 12 months of inactivity       │
│  ↩️ You can revoke consent anytime                   │
│                                                      │
│  ⚠️ Your face template is BIOMETRIC data. We only    │
│     use it to verify your identity at our building.  │
│     We do NOT use it for marketing, profiling,       │
│     or AI training.                                  │
│                                                      │
│  📖 [Read Full Privacy Policy]                        │
│                                                      │
│  Consent version: v2.3 dated 2026-08-01              │
│                                                      │
│  ☐ I have read and understood the Privacy Policy    │
│  ☐ I consent to face template storage for 12 months │
│  ☐ I understand I can revoke consent anytime         │
│                                                      │
│                                                      │
│  [  Skip - Keep using QR  ]  [  Yes, Enroll Me  ]   │
└──────────────────────────────────────────────────────┘
```

### 6.3. Capture Flow

Setelah consent:

1. **Camera positioning guide** — tampilan wajah harus centered, distance 40-60cm, cukup pencahayaan
2. **Live preview** dengan overlay oval
3. **Multi-angle capture** — capture 3 foto: frontal, slight left, slight right (untuk robustness)
4. **Liveness check** — Azure Face liveness API detect real face (bukan foto/video)
5. **Preview & confirm** — tunjukkan 3 foto, minta konfirmasi
6. **Upload ke Azure Face** — create Person + add faces to PersonGroup

### 6.4. Power Fx untuk Enrollment

```powerfx
// btnEnrollFace.OnSelect
Set(varEnrollmentStatus, "processing");

// 1. Verify consent checkboxes
If(
    chkPrivacyRead.Value 
    And chkConsentStorage.Value 
    And chkRevokeAware.Value,
    
    // 2. Create Person in Azure PersonGroup (via F11 flow)
    Set(
        varAzurePersonResult,
        F11_CreateFacePerson.Run(
            varCurrentVisitor.VisitorID,
            varCurrentVisitor.Name,
            "visman-enrolled"
        )
    );
    
    // 3. Add captured face(s) ke Person
    ForAll(
        colCapturedFaces,
        F12_AddFaceToPerson.Run(
            varAzurePersonResult.personId,
            ThisRecord.imageBase64
        )
    );
    
    // 4. Train PersonGroup (async, biasanya <5 detik)
    F13_TrainPersonGroup.Run("visman-enrolled");
    
    // 5. Save enrollment metadata di Dataverse
    Patch(
        'FaceEnrollments',
        Defaults('FaceEnrollments'),
        {
            VisitorID: varCurrentVisitor,
            AzurePersonID: varAzurePersonResult.personId,
            AzurePersonGroup: "visman-enrolled",
            ConsentDate: Now(),
            ConsentDocumentUrl: F14_GenerateConsentPDF.Run(varCurrentVisitor.VisitorID),
            ConsentVersion: LookUp('AppConfig', Key = "PrivacyPolicyVersion").Value,
            ConsentRenewalDue: DateAdd(Now(), 6, TimeUnit.Months),
            EnrolledAt: Now(),
            EnrolledByEmail: User().Email,
            ExpiresAt: DateAdd(Now(), 12, TimeUnit.Months),
            Status: 'Status (FaceEnrollments)'.Active
        }
    );
    
    // 6. Update Visitor record
    Patch(
        'Visitors',
        varCurrentVisitor,
        {
            FaceConsentStatus: 'FaceConsentStatus'.Consented
        }
    );
    
    // 7. Delete captured photos from local memory
    Clear(colCapturedFaces);
    
    Notify("Face enrolled successfully! Next time, check-in is automatic.", NotificationType.Success);
    Navigate(scrEnrollmentSuccess),
    
    Notify("Please accept all consent items to proceed.", NotificationType.Warning)
);
```

### 6.5. Consent PDF Generation

Setiap enrollment generate PDF consent form:
- Signed by visitor (touch signature via kiosk)
- Include full privacy policy text (versioned)
- Include Person ID + timestamp
- Uploaded ke SharePoint document library (encrypted, restricted access)
- URL disimpan di `FaceEnrollments.ConsentDocumentUrl`

Retention: sama seperti FaceEnrollment (12 bulan), atau 7 tahun untuk **audit compliance** (yang mana lebih lama).

---

## 7. Verification Flow — Check-in Match

### 7.1. Trigger Points

Face verification aktif di:
- ✅ **Kiosk App** — Screen check-in awal (button "Face check-in")
- ✅ **Reception App** — Saat receptionist verifikasi walk-in visitor
- ⬜ **Portal Power Pages** — TIDAK (portal is remote, face verification butuh device kamera di lobby)

### 7.2. UX Flow di Kiosk

```
1. Kiosk homepage → button "Face Check-in" (tambahan option, bukan default)
2. Camera live preview (5 detik countdown)
3. Auto-capture saat wajah stable & centered
4. Loading (~3-5 detik):
   - Send frame ke Azure Face API Identify
   - Query PersonGroup "visman-enrolled"
5. Hasil:
   a. Match confidence ≥ 0.8 → "Welcome back, [Name]!" → auto proceed check-in
   b. Match confidence 0.6-0.8 → "Please confirm identity via QR/ID"
   c. Match confidence < 0.6 atau no match → "No match found. Use QR or walk-in registration."
6. Also check Blacklist PersonGroup in parallel:
   - Match ≥ 0.7 → Silent alert F8 to Security, block registration
```

### 7.3. Power Fx untuk Verification

```powerfx
// btnFaceCheckin.OnSelect
Set(varFaceCheckinStart, Now());
Set(varDetectedImage, camCapture.Image);

// 1. Liveness check
Set(
    varLiveness,
    F15_CheckLiveness.Run(varDetectedImage)
);

If(
    varLiveness.result <> "RealFace",
    // Spoofing detected
    (
        Notify("Please look directly at the camera. Photos/videos not accepted.", NotificationType.Error);
        // Log to face_match_log
        Patch('FaceMatchLogs', Defaults('FaceMatchLogs'), {
            Timestamp: Now(),
            Location: varKioskID,
            DetectedFace: true,
            LivenessResult: varLiveness.result,
            MatchAttempted: false,
            MatchResult: 'MatchResult'.Error
        })
    ),
    
    // Real face - proceed
    (
        // 2. Identify di enrolled PersonGroup
        Set(
            varMatchResult,
            F16_IdentifyFace.Run(
                varDetectedImage,
                "visman-enrolled"
            )
        );
        
        // 3. ALSO check blacklist (parallel)
        Set(
            varBlacklistMatch,
            F17_IdentifyFace.Run(
                varDetectedImage,
                "visman-blacklist"
            )
        );
        
        // 4. Handle blacklist first (highest priority)
        If(
            varBlacklistMatch.confidence >= 0.7,
            (
                // Silent alert to security
                F8_AlertSecurityBlacklistHit.Run(
                    varBlacklistMatch.personId,
                    "FACE_MATCH",
                    varKioskID
                );
                Notify(
                    "System error. Please contact reception.",  // Don't alert visitor
                    NotificationType.Error
                );
                // Log
                Patch('FaceMatchLogs', Defaults('FaceMatchLogs'), {
                    Timestamp: Now(),
                    Location: varKioskID,
                    LivenessResult: "RealFace",
                    MatchAttempted: true,
                    MatchResult: "BlacklistHit",
                    Confidence: varBlacklistMatch.confidence,
                    ProcessingTimeMs: DateDiff(varFaceCheckinStart, Now(), TimeUnit.Milliseconds)
                })
            ),
            
            // 5. Not blacklisted - check enrolled match
            If(
                varMatchResult.confidence >= 0.8,
                // MATCH: auto check-in
                (
                    Set(varMatchedVisitor, LookUp('Visitors', 
                        FaceEnrollmentID.AzurePersonID = varMatchResult.personId));
                    
                    Notify($"Welcome back, {varMatchedVisitor.Name}!", NotificationType.Success);
                    
                    // Create Visit record
                    Patch('Visits', Defaults('Visits'), {
                        VisitorID: varMatchedVisitor,
                        CheckInMethod: 'CheckInMethod'.FaceRecognition,
                        FaceMatchConfidence: varMatchResult.confidence,
                        CheckInTime: Now(),
                        Status: 'Status (Visits)'.CheckedIn
                    });
                    
                    // Update enrollment counters
                    Patch('FaceEnrollments', varMatchedVisitor.FaceEnrollmentID, {
                        LastMatchedAt: Now(),
                        MatchCount: varMatchedVisitor.FaceEnrollmentID.MatchCount + 1
                    });
                    
                    // Trigger F1 (notify host)
                    // (existing flow, tidak berubah)
                    
                    Navigate(scrCheckinSuccess)
                ),
                
                // 6. Low confidence or no match → fallback
                (
                    If(
                        varMatchResult.confidence >= 0.6,
                        Notify("Almost a match — please confirm identity with QR or ID card.", NotificationType.Information),
                        Notify("No face match found. Please use QR code or walk-in registration.", NotificationType.Information)
                    );
                    Navigate(scrFallbackCheckin)
                )
            )
        );
        
        // 7. Log match attempt (untuk audit + bias monitoring)
        Patch('FaceMatchLogs', Defaults('FaceMatchLogs'), {
            Timestamp: Now(),
            Location: varKioskID,
            DetectedFace: true,
            LivenessResult: "RealFace",
            MatchAttempted: true,
            MatchResult: If(
                varMatchResult.confidence >= 0.8, "Success",
                varMatchResult.confidence >= 0.6, "LowConfidence",
                "NoMatch"
            ),
            MatchedEnrollmentID: If(varMatchResult.confidence >= 0.8, LookUp('FaceEnrollments', AzurePersonID = varMatchResult.personId), Blank()),
            Confidence: varMatchResult.confidence,
            FallbackUsed: If(varMatchResult.confidence >= 0.8, "None", "QR"),
            ProcessingTimeMs: DateDiff(varFaceCheckinStart, Now(), TimeUnit.Milliseconds)
        })
    )
);
```

### 7.4. Power Automate Flows Face (F11–F17)

| Flow | Purpose | Type |
|---|---|---|
| **F11** — CreateFacePerson | Create new Person in PersonGroup | HTTP POST /face/v1.0/persongroups/{group}/persons |
| **F12** — AddFaceToPerson | Upload face image to Person | HTTP POST /persons/{id}/persistedFaces |
| **F13** — TrainPersonGroup | Trigger training (async) | HTTP POST /persongroups/{group}/train |
| **F14** — GenerateConsentPDF | Create signed consent document | Word template + PDF conversion |
| **F15** — CheckLiveness | Anti-spoofing check | HTTP POST /face/v1.0-preview/liveness |
| **F16** — IdentifyFace | Match live face to PersonGroup | HTTP POST /face/v1.0/identify |
| **F17** — DeletePerson | Remove Person + face templates | HTTP DELETE /persons/{id} |

All flows menggunakan **Managed Identity** untuk auth ke Azure Face API (no API key stored).

---

## 8. Confidence Threshold & Fallback

### 8.1. Threshold Table

| Confidence Range | Action | UX Message |
|---|---|---|
| **≥ 0.8** | ✅ Auto check-in success | "Welcome back, [Name]!" |
| **0.6 – 0.79** | ⚠️ Require additional verification | "Please confirm identity via QR or ID card" |
| **0.4 – 0.59** | ❌ No match — offer fallback | "No confident match. Use QR code or walk-in registration." |
| **< 0.4** | ❌ No match — no mention of face | "Please use QR code or walk-in registration" |
| **Blacklist ≥ 0.7** | 🚨 Alert Security silently | Show generic error to visitor; F8 triggered |

**Rationale**:
- 0.8 threshold = ~1 in 100.000 false positive rate (per Microsoft Face API benchmark)
- Fallback range (0.6-0.8) untuk skenario twin, close family, atau environmental factor (lighting, mask, glasses)
- Blacklist threshold lebih rendah (0.7) untuk **security-first** — better false positive than missed detection

### 8.2. Fallback Behavior

Fallback **HARUS** graceful. Visitor experience tidak boleh terganggu.

```
Face gagal → QR/manual selalu tersedia sebagai option primary
                     ↓
No visitor ever REJECTED because of face recognition alone
```

### 8.3. Multi-factor Verification (Optional Enhancement v1.3)

Untuk VIP atau area sensitif:
```
Face match ≥ 0.8 + QR scan → Enter server room
                (dual factor)
```

---

## 9. Consent Management

### 9.1. Consent Lifecycle

```text
[Not enrolled]
      │
      ▼
[Consent requested at visit #3+]
      │
      ├─ [Refused] ──► [FaceConsentStatus: Refused]
      │                (don't ask again for 90 days)
      │
      └─ [Consented] ──► [Enrolled, Active]
                                │
                                │  (6 months later)
                                ▼
                        [ConsentRenewalDue reached]
                                │
                                ├─ [Renewed] ──► [Active, new renewal date]
                                │
                                ├─ [Refused renewal] ──► [Auto-delete]
                                │
                                └─ [No visit in 6 months + no renewal] ──► [Auto-delete]
                                │
                                │  (12 months from enrollment)
                                ▼
                        [ExpiresAt reached] ──► [Auto-delete]
                        [Status: AutoDeleted]
```

### 9.2. Consent Renewal Flow

Setiap 6 bulan, visitor yang enrolled akan diminta renew consent (di visit berikutnya):

```
Visit ke-N (>6 bulan since consent):
  1. Face match successful
  2. Screen: "Your face enrollment consent needs renewal (last: 2026-02-01)"
  3. Show updated privacy policy summary (highlight changes if any)
  4. 3 options:
     a. Renew for another 6 months → continue check-in
     b. Delete enrollment → auto-delete now, fallback to QR
     c. Postpone (max 30 days grace period) → will ask again next visit
```

### 9.3. Consent Withdrawal

Visitor bisa withdraw consent kapan saja via:

- 📧 Email `privacy@perusahaan.com` dengan subject "Face Enrollment Deletion"
- 🌐 Portal Power Pages `/privacy-request` (self-service form)
- 📞 Contact IT Support ext. 2000
- 🚶 Datang langsung ke reception + isi form

**SLA**: Deletion dalam **72 jam** (per UU PDP).

---

## 10. Data Retention & Deletion

### 10.1. Auto-Delete Triggers

Face enrollment akan **auto-deleted** jika:

| # | Trigger | Kondisi |
|---|---|---|
| 1 | **Hard expiry** | `ExpiresAt < NOW()` (12 bulan dari enrollment) |
| 2 | **Inactivity** | `LastMatchedAt < NOW() - 6 months` AND `EnrolledAt < NOW() - 6 months` |
| 3 | **Consent expired** | `ConsentRenewalDue < NOW() - 30 days grace` |
| 4 | **Visitor withdrew** | Manual request via privacy channel |
| 5 | **Legal request** | Court order / regulator |

### 10.2. Deletion Flow F18 — Purge Face Enrollment

Daily scheduled flow (03:00 WIB):

```text
[Trigger: Schedule daily 03:00]
      ↓
[Query FaceEnrollments WHERE Status=Active AND (
    ExpiresAt < NOW() 
    OR (LastMatchedAt < NOW()-6mo AND EnrolledAt < NOW()-6mo)
    OR (ConsentRenewalDue < NOW()-30days)
)]
      ↓
[For each expired record:]
   ├─ [Call Azure Face DeletePerson API]  (removes template from Azure)
   ├─ [Update Dataverse record: Status=AutoDeleted]
   ├─ [Keep audit log 7 years, but delete PII fields]
   ├─ [Send notification to visitor email: "Your face enrollment was deleted..."]
   └─ [Log to AuditLog: EventType=FACE_AUTO_DELETED]
      ↓
[Weekly summary email to DPO with count deleted]
```

### 10.3. Hard Delete (Right to Erasure)

Untuk visitor request "delete all my data":

1. Delete face enrollment (immediate)
2. Delete face match logs (anonymize retained)
3. Delete visitor record (jika minta full erasure)
4. Confirmation email dalam 72 jam per UU PDP

**Exception** — data yang **tidak boleh dihapus**:
- Audit log (retention 7 tahun untuk compliance)
- Financial records (if applicable)
- Records under active litigation

Tapi PII di dalam retained records **wajib di-anonymize**.

---

## 11. Security & Anti-Spoofing

### 11.1. Anti-Spoofing (Liveness Detection)

Azure Face **Liveness Detection** melindungi dari:

| Attack Vector | Detection Method |
|---|---|
| **Photo attack** — visitor tunjukin foto ke kamera | Texture analysis + depth cue |
| **Video attack** — play video visitor lain | Motion + micro-expression analysis |
| **Mask attack** — pakai mask 3D | Depth + skin texture |
| **Screen replay** — HP layar reflection | Moire pattern + reflection detection |
| **Deepfake video** | AI-generated content detection |

Implementation:
```
Kiosk kamera → Azure Face Liveness API → binary result: RealFace | Spoof
```

**Handling spoof**:
- ❌ Reject immediately, tampilkan "Please look directly at camera"
- 📸 **Silent** capture snapshot untuk security review (with visible signage per UU PDP)
- 🚨 Trigger F8 alert Security jika spoof attempt >3x dari lokasi/IP sama dalam 1 jam

### 11.2. Data Protection

| Layer | Control |
|---|---|
| **In transit** | TLS 1.3 (HTTPS) ke Azure Face API |
| **At rest** | Azure Face API encrypts templates (Microsoft-managed keys, AES-256) |
| **Access** | Managed Identity only, no API key hardcoded |
| **Network** | Optional: Private Endpoint (VNet-only access, no public IP) |
| **Region** | Southeast Asia (Singapore) — closest to Indonesia; NOT US/EU regions |

### 11.3. Key Rotation

- API keys tidak dipakai (Managed Identity), tapi Azure enforce rotation setiap 90 hari
- Managed Identity secrets di-rotate otomatis oleh Azure

### 11.4. Threat Model

| Threat | Mitigation |
|---|---|
| Photo/mask spoofing | Liveness detection |
| Face template leak from Dataverse | Templates NOT stored di Dataverse (only PersonID metadata) |
| Unauthorized enrollment (someone enroll visitor's face without consent) | Consent screen wajib + audit log; face capture require visitor tap "Confirm" di kiosk |
| Face recognition abuse by staff | RBAC ketat: hanya Admin + Security bisa akses match logs |
| Model bias against certain demographics | Fairness testing pre-launch + quarterly monitoring |
| Regulatory audit | Full audit trail 7 tahun + DPIA + signed consent docs |

---

## 12. Fairness & Bias Testing

### 12.1. Bias Metrics

Track quarterly:

| Metric | Definition | Target |
|---|---|---|
| **False Match Rate (FMR)** | % non-matches yang salah dinilai match | < 0.001% |
| **False Non-Match Rate (FNMR)** | % genuine visitor yang gagal match | < 3% |
| **Demographic Parity** | FNMR difference across gender/age/skin tone | < 2 percentage points |
| **Equalized Odds** | FMR & FNMR equal across demographics | Statistical parity |

### 12.2. Test Dataset

Buat internal test set:
- Min **500 test subjects**
- Balanced across:
  - Gender (male, female, non-binary self-identify)
  - Age (18-30, 31-50, 51+)
  - Skin tone (Fitzpatrick scale 1-6)
  - Wearables (glasses, headscarf/hijab, cap)

**Sumber test data** (dengan consent):
- Employee voluntary (with opt-in)
- Public datasets (contoh: [FairFace](https://github.com/dchen236/FairFace)) untuk augmentasi

### 12.3. Bias Mitigation

If metric exceeds target:
1. **Recalibrate threshold per demographic** (with caveat: bisa introduce reverse bias)
2. **Retrain PersonGroup** dengan additional samples
3. **Fallback more liberal** untuk demographic yang under-perform
4. **Manual override** — semua HIGH-severity match butuh human confirmation (regardless of demographic)

### 12.4. Transparent Reporting

Publish **annual fairness report** (public):
- Aggregate FMR/FNMR
- Demographic breakdown
- Actions taken to reduce bias
- Community feedback response

---

## 13. Cost Estimation

### 13.1. Azure Face API Pricing (Southeast Asia)

Per Aug 2026 (perkirakan):

| Transaction | Free Tier | Standard S0 |
|---|---|---|
| Face Detect | 30K/month | $1 per 1K after free tier |
| Face Verify | Included | $1 per 1K |
| Face Identify | Included | $1 per 1K |
| Liveness | Not free | $10 per 1K |
| PersonGroup storage | 1K persons free | Additional $0.01/person/month |

### 13.2. Estimasi Bulanan VisMan

Asumsi:
- 2.000 visitor per bulan
- 30% adalah returning (600 visitor pakai face)
- Setiap check-in: 1 liveness + 1 identify + 1 blacklist identify = 3 transactions
- Enrollment: 1× per visitor enrolled (~50 new enrollment/bulan)

| Item | Volume/month | Cost |
|---|---|---|
| Face Detect | 2.000 × 3 = 6.000 | ~$5 (setelah free 30K) |
| Face Identify | 600 × 2 = 1.200 | ~$2 |
| Liveness | 600 | ~$6 |
| Enrollment (Detect + AddFace) | 50 × 2 = 100 | ~$0 (dalam free tier) |
| PersonGroup storage | 800 persons | ~$0 (dalam 1K free tier) |
| **Total Azure Face** | | **~$13/bulan** |

Tambah:
- Storage consent PDF di SharePoint: $0.01/GB/month → negligible
- Compute Power Automate premium (F11-F18): already licensed
- **Grand total incremental**: **~$15-20/bulan**

Cost-effective untuk 2.000 visitor/bulan. Scale linearly.

### 13.3. Cost Optimization

- ✅ Cache blacklist result 24 jam (jangan re-query kalau visitor yang sama datang lagi dalam sehari)
- ✅ Batch training PersonGroup (1× per hari, bukan setiap enrollment)
- ✅ Use `recognition_04` (paling akurat, harga sama)
- ✅ Free tier 30K detect/month cukup untuk deployment kecil (<10K visitor)

---

## 14. Deployment Steps

### 14.1. Timeline: 6-8 Minggu

**Phase 1 — Legal & Governance (2 minggu, PARALEL dengan tech)**

1. Draft & approve DPIA
2. Update Privacy Policy → publish
3. Signed off oleh DPO + Legal + Business Sponsor
4. Update User Guide dengan section face enrollment

**Phase 2 — Azure Setup (1 minggu)**

5. Apply Face API Limited Access (submit form) → wait approval
6. Provision Face resource + PersonGroups
7. Configure Managed Identity + RBAC
8. Enable Private Endpoint (opsional)

**Phase 3 — Backend Development (2 minggu)**

9. Buat 8 Power Automate flows (F11-F18)
10. Buat tabel Dataverse: FaceEnrollments, FaceMatchLogs
11. Extend Visitors + Visits table
12. Test API integration end-to-end

**Phase 4 — App Development (2 minggu)**

13. Kiosk: add "Face Check-in" button + consent screens + capture flow
14. Reception: add "Face verify" untuk walk-in visitor
15. Admin panel: face enrollment management + revocation
16. Privacy portal integration (via Power Pages `/privacy-request`)

**Phase 5 — Fairness Testing (1 minggu)**

17. Bias test dengan internal test set 500+ subjects
18. Iterate threshold jika ada bias significant
19. Document baseline metrics

**Phase 6 — Pilot Deployment (1 minggu)**

20. Deploy ke 1 lobby pilot
21. Invite 20-30 volunteer users
22. Monitor metrics harian
23. Collect feedback UX & privacy concern

**Phase 7 — Production Rollout**

24. Full rollout ke semua lokasi
25. Signage & poster jelas di lobby
26. Communication kampanye ke employee + Host
27. Ongoing monitoring

### 14.2. Rollback Plan

Jika ada masalah kritis (bias significant, breach, legal complaint):
1. Disable "Face Check-in" button di Kiosk App (feature flag)
2. Fallback semua check-in ke QR/manual
3. Investigate root cause
4. Fix + re-test
5. Communicate delay ke stakeholder

---

## 15. Testing Checklist

### 15.1. Functional

- [ ] Consent screen tampil sesuai spec (checkboxes, privacy link)
- [ ] Camera capture works (Windows Kiosk & iPad Kiosk)
- [ ] Liveness detection reject foto/video/mask
- [ ] Enrollment create Person di Azure PersonGroup
- [ ] Training PersonGroup selesai < 30 detik
- [ ] Match visitor enrolled → success confidence ≥ 0.8
- [ ] Match visitor tidak enrolled → no match, fallback ke QR
- [ ] Blacklist face match → F8 alert triggered (silent to visitor)
- [ ] Consent renewal reminder muncul di 6 bulan
- [ ] Auto-delete flow F18 hapus enrollment yang expired
- [ ] Withdraw consent → Azure Person deleted + Dataverse status updated

### 15.2. Non-Functional

- [ ] Latency total (capture → match result): < 5 detik p95
- [ ] Liveness accuracy: reject 99% spoof attempts
- [ ] False Match Rate: < 0.001%
- [ ] False Non-Match Rate: < 3%
- [ ] Bias: FNMR difference across demographic < 2pp
- [ ] Uptime Azure Face: > 99.9% (Microsoft SLA)

### 15.3. Security

- [ ] Face templates NOT stored di Dataverse (verify via schema audit)
- [ ] Face templates NOT stored di lokasi kiosk (verify tidak ada blob/file)
- [ ] API auth via Managed Identity (verify di Azure logs)
- [ ] TLS 1.3 for all API calls
- [ ] Audit log complete untuk enrollment + match + delete

### 15.4. Privacy

- [ ] Consent PDF generated & saved ke SharePoint per enrollment
- [ ] Withdraw request processed dalam 72 jam
- [ ] Auto-delete runs daily 03:00 WIB
- [ ] Retention exactly 12 bulan (verify with test enrollments)
- [ ] Cross-border transfer disclosed di privacy policy

### 15.5. Accessibility

- [ ] Kiosk face capture accessible untuk wheelchair user (camera height/angle)
- [ ] Alternative untuk visitor yang tidak bisa hadap kamera (voice-guided QR fallback)
- [ ] Bahasa consent screen sesuai visitor language preference (dari v1.1 i18n)

---

## 16. Compliance & DPIA

### 16.1. DPIA (Data Protection Impact Assessment)

Template DPIA VisMan Face Recognition:

**Section 1 — Necessity**
- Why face recognition needed? (faster check-in, security)
- Alternative considered? (QR only) — why insufficient? (returning visitor UX)
- Necessity vs privacy cost — is this proportionate?

**Section 2 — Data Description**
- Data collected: face template (biometric embedding, not raw image)
- Data subject: visitor (opt-in only)
- Data volume: ~800 enrolled visitor concurrent

**Section 3 — Legal Basis**
- UU PDP Art. 20: Explicit consent (bukan legitimate interest untuk biometric)

**Section 4 — Retention**
- 12 bulan hard expiry
- 6 bulan inactivity auto-delete
- Consent renewal every 6 bulan

**Section 5 — Risks & Mitigations**

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Template leak | Low | High | Templates di Azure only (encrypted) |
| Bias discrimination | Medium | High | Fairness testing + fallback always available |
| Consent fatigue | Medium | Low | Simple UX + renew reminder |
| Regulatory audit | Low | Medium | Full audit trail 7 years |
| Employee misuse | Low | High | RBAC + audit log + quarterly review |

**Section 6 — Rights**
- Access: visitor can request enrollment info
- Erasure: 72 hour SLA
- Portability: N/A (biometric template not portable)
- Restriction: pause enrollment via customer service

**Section 7 — Sign-off**
- DPO: ______
- Legal: ______
- Business Owner: ______
- Date: ______

### 16.2. UU PDP Compliance Checklist

- ✅ Explicit consent (Art. 20)
- ✅ Purpose limitation (Art. 21)
- ✅ Data minimization (Art. 21)
- ✅ Storage limitation — 12 bulan (Art. 21)
- ✅ Right to erasure — 72h SLA (Art. 12)
- ✅ Right to access (Art. 9)
- ✅ DPO appointed (Art. 45)
- ✅ Breach notification 72h (Art. 47)
- ✅ Cross-border transfer disclosure (Art. 55)

### 16.3. Additional Compliance (Optional)

Jika ekspansi ke pasar internasional:

- 🇪🇺 **GDPR** — Art. 9 special category data (biometric) — similar requirements
- 🇺🇸 **BIPA (Illinois)** — written consent + retention <3 tahun
- 🇸🇬 **PDPA Singapore** — deemed consent tidak berlaku untuk biometric

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview project
- [`../DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Skema akan di-update
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup end-to-end
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — §8 Security Architecture
- [`USER_GUIDE.md`](./USER_GUIDE.md) — Section untuk visitor consent + revocation
- [`BLACKLIST_MANAGEMENT.md`](./BLACKLIST_MANAGEMENT.md) — F8 flow integrated dengan face blacklist match
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — F11-F18 baru
- [Microsoft docs — Azure AI Face](https://learn.microsoft.com/en-us/azure/ai-services/computer-vision/overview-identity)
- [Microsoft Responsible AI Standard v2](https://www.microsoft.com/en-us/ai/principles-and-approach/)

---

**Versi Dokumen**: 1.2
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: Solution Architect, Data Protection Officer, IT Security Lead
