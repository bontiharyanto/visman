# VisMan Cloud Flows — Development Package

Folder ini berisi **JSON definitions** untuk 46 cloud flows (F01-F46) sebagai sumber code Git-friendly. F01-F34 = v1.x + v2.0 (existing), F35-F46 = v2.1 Agent tool-flows (planned — lihat [`docs/COPILOT_AGENT.md`](../../../docs/COPILOT_AGENT.md)).

## 📋 Flow Catalog

### v1.0 Core Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| **F01** | [NotifyHostVisitorArrived](./F01_NotifyHostVisitorArrived.json) | Dataverse: Visit.status = CheckedIn | ✅ Full template |
| **F02** | [GenerateQRCode](./F02_GenerateQRCode.json) | Instant (PowerApp trigger) | ✅ Full template |
| **F03** | [VIPApproval](./F03_VIPApproval.json) | Dataverse: Visit.isVIP = true | ✅ Full template |
| **F04** | [SendEmailOTP](./F04_SendEmailOTP.json) | HTTP (button trigger from apps) | ✅ Full template |
| **F05** | [PreRegistrationApproval](./F05_PreRegistrationApproval.json) | Dataverse: Visit created | ✅ Full template |
| **F06** | [AnomalyDetection](./F06_AnomalyDetection.json) | Recurrent (15 min) | ✅ Full template |
| F07 | ReminderVisitTomorrow | Recurrent (daily 4PM) | 📝 Skeleton |

### v1.1 Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| **F08** | [BlacklistAlert](./F08_BlacklistAlert.json) | HTTP from F05 | ✅ Full template |
| F09 | EmailOTP (portal-specific) | HTTP from Portal | 📝 Skeleton |
| F10 | PortalRegistration | HTTP from Portal | 📝 Skeleton |
| **F11** | [DataRetentionPurge](./F11_DataRetentionPurge.json) | Recurrent (daily 2AM SGT) | ✅ Full template |

### v1.2 Face Recognition Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| ~~F11~~ | (Moved to v1.1) DataRetentionPurge | Recurrent (daily 2AM) | ✅ Full template above |
| F12 | AddFace | HTTP | 📝 Skeleton |
| F13 | TrainFaceModel | HTTP | 📝 Skeleton |
| F14 | GenerateConsentPDF | HTTP | 📝 Skeleton |
| F15 | CheckLiveness | HTTP | 📝 Skeleton |
| **F16** | [FaceVerification](./F16_FaceVerification.json) | HTTP from Kiosk/Reception | ✅ Full template |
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
| **F22** | [UniversalPrintBadge](./F22_UniversalPrintBadge.json) | HTTP from Kiosk/Reception | ✅ Full template |
| F23 | MLDetectionHourly | Recurrent (hourly) | 📝 Skeleton |
| F24 | RuleEvaluatorHourly | Recurrent (hourly) | 📝 Skeleton |
| F25 | AlertDelivery | HTTP from F22/F23/F24 | 📝 Skeleton |
| F26 | RuleEvaluatorDaily | Recurrent (daily) | 📝 Skeleton |
| F27 | FalsePositiveFeedback | HTTP | 📝 Skeleton |

### v2.0 Bot Flows

| ID | Nama | Trigger | Status |
|----|------|---------|--------|
| **F28** | [CopilotBotOrchestrator](./F28_CopilotBotOrchestrator.json) | HTTP from Copilot Studio (bot messages) | ✅ Full template |
| F29 | EmergencyDispatch | HTTP from Bot/Voice | 📝 Skeleton |
| F30 | BotHandoffOrchestrator | HTTP | 📝 Skeleton |
| F31 | WhatsAppInboundHandler | HTTP webhook from Twilio | 📝 Skeleton |
| F32 | BotAnalyticsCollector | Recurrent (5 min) | 📝 Skeleton |
| F33 | BotFeedbackHandler | HTTP from Bot | 📝 Skeleton |
| F34 | BotProactiveNotify | Called from F01, F05 | 📝 Skeleton |

### v2.1 Agent Tool-Flows

> 🚧 **Planned** — Epic 1 (Copilot Agent) di [`docs/ROADMAP_v2.1.md`](../../../docs/ROADMAP_v2.1.md#epic-1-agentic-ai-assistant-copilot-agent----flagship). Blueprint lengkap di [`docs/COPILOT_AGENT.md`](../../../docs/COPILOT_AGENT.md).
>
> Semua flow di kelompok ini adalah **tools** yang dipanggil Copilot Agent runtime (bukan bot topics). Naming convention: `Agent*`. Setiap flow wajib panggil `F46 AgentLogAction` sebagai step terakhir.

| ID | Nama | Kategori | Destruktif? | Requires Approval | Trigger | Status |
|----|------|---------|:---:|:---:|---------|--------|
| F35 | AgentCreateVisit | Write | ✅ | Optional (per policy) | HTTP | 🚧 Planned (v2.1) |
| F36 | AgentUpdateVisit | Write | ✅ | ✅ Always | HTTP | 🚧 Planned (v2.1) |
| F37 | AgentCancelVisit | Write | ✅ | ✅ Always | HTTP | 🚧 Planned (v2.1) |
| F38 | AgentSearchOrCreateVisitor | Write (idempotent) | ⚠ | Optional | HTTP | 🚧 Planned (v2.1) |
| F39 | AgentBlacklistVisitor | Write | ✅ | ✅ Always (critical) | HTTP | 🚧 Planned (v2.1) |
| F40 | AgentEmergencyBroadcast | Write | ✅ | ✅ Always (critical) | HTTP | 🚧 Planned (v2.1) |
| F41 | AgentLookupHost | Read | ❌ | No | HTTP | 🚧 Planned (v2.1) |
| F42 | AgentSendInvitation | Write (side-effect: email) | ✅ | Optional | HTTP | 🚧 Planned (v2.1) |
| F43 | AgentBulkPreRegister | Write (bulk) | ✅ | ✅ if >5 rows | HTTP | 🚧 Planned (v2.1) |
| F44 | AgentCheckAvailability | Read | ❌ | No | HTTP | 🚧 Planned (v2.1) |
| F45 | AgentApprovePreRegistration | Write | ✅ | Optional (batch >3) | HTTP | 🚧 Planned (v2.1) |
| F46 | AgentLogAction | Write (audit only) | ❌ | No | HTTP | 🚧 Planned (v2.1) |

**Related new entities** (v2.1):
- `visman_agent_action_log` — audit trail per tool call
- `visman_agent_plan_cache` — planner output cache (24h TTL)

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
- v2.1 agent → [`../../../docs/COPILOT_AGENT.md`](../../../docs/COPILOT_AGENT.md)

## ⚠️ Notes

- **Skeleton files** (📝) berisi struktur minimal + comment referensi. Detail action harus dibuat di Power Automate designer atau ditulis dari template blueprint dokumentasi.
- 3 full templates (F01, F02, F05) bisa dipakai sebagai reference untuk build flow lain dengan copy-paste struktur.
- Untuk production: replace hardcoded URLs (spt F05 → F08 trigger URL) dengan Environment Variables.
