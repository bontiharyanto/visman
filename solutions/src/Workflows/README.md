# VisMan Cloud Flows — Development Package

Folder ini berisi **JSON definitions** untuk 34 cloud flows (F01-F34) sebagai sumber code Git-friendly.

## 📋 Flow Catalog

### v1.0 Core Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| **F01** | [NotifyHostVisitorArrived](./F01_NotifyHostVisitorArrived.json) | Dataverse: Visit.status = CheckedIn | ✅ Full template |
| **F02** | [GenerateQRCode](./F02_GenerateQRCode.json) | Instant (PowerApp trigger) | ✅ Full template |
| F03 | VIPApproval | Dataverse: Visit.isVIP = true | 📝 Skeleton (see F05 as reference) |
| F04 | AutoCheckout | Recurrent (hourly) | 📝 Skeleton |
| **F05** | [PreRegistrationApproval](./F05_PreRegistrationApproval.json) | Dataverse: Visit created | ✅ Full template |
| F06 | DailySummary | Recurrent (daily 6PM) | 📝 Skeleton |
| F07 | ReminderVisitTomorrow | Recurrent (daily 4PM) | 📝 Skeleton |

### v1.1 Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| F08 | BlacklistAlert | HTTP from F05 | 📝 Skeleton |
| F09 | EmailOTP | HTTP from Portal | 📝 Skeleton |
| F10 | PortalRegistration | HTTP from Portal | 📝 Skeleton |

### v1.2 Face Recognition Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| F11 | CreateFacePerson | HTTP | 📝 Skeleton |
| F12 | AddFace | HTTP | 📝 Skeleton |
| F13 | TrainFaceModel | HTTP | 📝 Skeleton |
| F14 | GenerateConsentPDF | HTTP | 📝 Skeleton |
| F15 | CheckLiveness | HTTP | 📝 Skeleton |
| F16 | IdentifyFace | HTTP | 📝 Skeleton |
| F17 | DeleteFacePerson | HTTP | 📝 Skeleton |
| F18 | AutoDeleteExpiredEnrollments | Recurrent (daily) | 📝 Skeleton |

### v1.2 Auto-Badge Print Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| F19 | PrintBadge | Dataverse: Visit.status = CheckedIn | 📝 Skeleton |
| F20 | RetryFailedPrintJobs | Recurrent (5 min) | 📝 Skeleton |
| F21 | PrinterHealthMonitor | Recurrent (hourly) | 📝 Skeleton |

### v1.2 Anomaly Detection Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| F22 | RuleEvaluator5Min | Recurrent (5 min) | 📝 Skeleton |
| F23 | MLDetectionHourly | Recurrent (hourly) | 📝 Skeleton |
| F24 | RuleEvaluatorHourly | Recurrent (hourly) | 📝 Skeleton |
| F25 | AlertDelivery | HTTP from F22/F23/F24 | 📝 Skeleton |
| F26 | RuleEvaluatorDaily | Recurrent (daily) | 📝 Skeleton |
| F27 | FalsePositiveFeedback | HTTP | 📝 Skeleton |

### v2.0 Bot Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| F28 | CreateVisitFromBot | HTTP from Copilot Studio | 📝 Skeleton |
| F29 | EmergencyDispatch | HTTP from Bot/Voice | 📝 Skeleton |
| F30 | BotHandoffOrchestrator | HTTP | 📝 Skeleton |
| F31 | WhatsAppInboundHandler | HTTP webhook from Twilio | 📝 Skeleton |
| F32 | BotAnalyticsCollector | Recurrent (5 min) | 📝 Skeleton |
| F33 | BotFeedbackHandler | HTTP from Bot | 📝 Skeleton |
| F34 | BotProactiveNotify | Called from F01, F05 | 📝 Skeleton |

## 🛠 How to Use These Files

### Import via `pac` CLI

```bash
# Setelah authenticate ke environment target:
pac auth create --url https://YOUR-ENV.crm.dynamics.com

# Pack seluruh solution (butuh solution.xml, customizations.xml, entities dulu):
pac solution pack --zipfile ../../VisMan_2_0_0_0.zip --folder ../src --packagetype Unmanaged

# Atau import individual flow:
pac flow import --path F01_NotifyHostVisitorArrived.json
```

### Manual Import via Portal

1. Buka [Power Automate](https://make.powerautomate.com/)
2. **My flows** → **Import** → **Import package (legacy)**
3. Upload file `.json` yang sudah dipack menjadi `.zip`
4. Set connection references (Dataverse, Office 365, Teams)
5. Turn on flow

### Convert JSON to Solution Format

File `.json` di sini adalah **Logic Apps schema** (unpacked). Untuk masuk ke solution.zip, mereka perlu di-wrap:

```
Workflows/
├── F01_NotifyHostVisitorArrived-{GUID}.json     # Flow definition
├── F01_NotifyHostVisitorArrived-{GUID}.xml      # Metadata (name, description, connection refs)
```

Script `../scripts/pack.ps1` akan handle konversi ini otomatis.

## 🔗 Connection References Required

Semua flow ini menggunakan **connection references** (bukan direct connection). Sebelum import:

1. Environment variables sudah dibuat (`../EnvironmentVariables/`)
2. Connection references sudah ada:
   - `visman_shareddataverse` — Dataverse (Current Environment)
   - `visman_sharedoffice365` — Office 365 Outlook
   - `visman_sharedteams` — Microsoft Teams
   - `visman_sharedazureblob` — Azure Blob Storage
   - `visman_sharedapprovals` — Approvals
   - `visman_sharedazureopenai` — Azure OpenAI (v2.0 only)
3. Setelah import, mapping connection ke actual user connection dilakukan otomatis via `pac solution import`

## 📚 Referensi Struktur Detail

Lihat blueprint document untuk logic bisnis lengkap:
- v1.0 flows → [`../../../docs/POWER_AUTOMATE_FLOWS.md`](../../../docs/POWER_AUTOMATE_FLOWS.md)
- v1.1 flows → [`../../../docs/BLACKLIST_MANAGEMENT.md`](../../../docs/BLACKLIST_MANAGEMENT.md), [`POWER_PAGES_PORTAL.md`](../../../docs/POWER_PAGES_PORTAL.md)
- v1.2 face → [`../../../docs/FACE_RECOGNITION.md`](../../../docs/FACE_RECOGNITION.md)
- v1.2 badge → [`../../../docs/AUTO_BADGE_PRINTING.md`](../../../docs/AUTO_BADGE_PRINTING.md)
- v1.2 anomaly → [`../../../docs/ML_ANOMALY_DETECTION.md`](../../../docs/ML_ANOMALY_DETECTION.md)
- v2.0 bot → [`../../../docs/COPILOT_BOT.md`](../../../docs/COPILOT_BOT.md)

## ⚠️ Notes

- **Skeleton files** (📝) berisi struktur minimal + comment referensi. Detail action harus dibuat di Power Automate designer atau ditulis dari template blueprint dokumentasi.
- 3 full templates (F01, F02, F05) bisa dipakai sebagai reference untuk build flow lain dengan copy-paste struktur.
- Untuk production: replace hardcoded URLs (spt F05 → F08 trigger URL) dengan Environment Variables.
