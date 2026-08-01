# 🧠 VisMan — ML Anomaly Detection (v1.2)

> Blueprint sistem **deteksi otomatis pola anomali** pada data visit — potensi security threat, unusual patterns, atau operational issue.
>
> **Approach**: **Hybrid** — kombinasi **Rule-based** (untuk critical alerts deterministik) + **Azure Anomaly Detector** (ML-based untuk pattern discovery adaptive).

---

## 📖 Daftar Isi

- [1. Overview & Objectives](#1-overview--objectives)
- [2. Anomaly Categories](#2-anomaly-categories)
- [3. Architecture Overview](#3-architecture-overview)
- [4. Rule-Based Detection](#4-rule-based-detection)
- [5. ML-Based Detection (Azure Anomaly Detector)](#5-ml-based-detection-azure-anomaly-detector)
- [6. Alert Actions](#6-alert-actions)
- [7. Data Model](#7-data-model)
- [8. Integration dengan Power BI Dashboard](#8-integration-dengan-power-bi-dashboard)
- [9. False Positive Handling](#9-false-positive-handling)
- [10. Cost Estimation](#10-cost-estimation)
- [11. Deployment Steps](#11-deployment-steps)
- [12. Testing Checklist](#12-testing-checklist)

---

## 1. Overview & Objectives

### 1.1. Objectives

VisMan v1.2 anomaly detection bertujuan untuk:

1. **🚨 Deteksi security threat** — Attempt masuk mencurigakan, pola access anomali
2. **📊 Operational optimization** — Deteksi bottleneck di lobby, unusual load, printer issue
3. **📈 Business insight** — Trend spike, pattern kunjungan yang butuh perhatian
4. **🔧 Preemptive alert** — Warning sebelum masalah membesar (proactive vs reactive)

### 1.2. KPI Success Metrics

| Metric | Target |
|---|---|
| **True positive rate** | > 85% (alert yang valid) |
| **False positive rate** | < 15% |
| **Mean time to detect (MTTD)** | < 5 menit untuk critical alert |
| **Mean time to respond (MTTR)** | < 30 menit (dari alert ke action) |
| **Alerts per day** | 5-20 (baseline; too high = tune down, too low = tune up) |

### 1.3. Prinsip Design

| # | Prinsip | Implementasi |
|---|---|---|
| P1 | **Hybrid approach** | Rule-based untuk explicit critical + ML untuk adaptive pattern |
| P2 | **Actionable alerts** | Setiap alert punya suggested action; bukan noise |
| P3 | **Feedback loop** | User bisa flag "false positive" → sistem belajar |
| P4 | **Non-blocking** | Anomaly detection tidak menghalangi visitor experience; alert async |
| P5 | **Privacy-preserving** | Deteksi pattern aggregate, bukan individual profiling |
| P6 | **Explainable** | Setiap alert include "why triggered" untuk transparency |

---

## 2. Anomaly Categories

### 2.1. Security-Related

| # | Anomaly | Deteksi | Severity |
|---|---|---|---|
| S1 | Visitor mencoba masuk pakai identitas berbeda (nama beda, IDNumber sama) | Rule-based | 🔴 Critical |
| S2 | Registrasi burst dari IP sama di portal (>5 dalam 1 menit) | Rule-based | 🟠 High |
| S3 | Blacklist hit multiple times (kemungkinan orang yang sama coba masuk berkali-kali) | Rule-based | 🟠 High |
| S4 | Face match confidence marginal (0.6-0.79) berulang di visitor sama | Rule-based | 🟡 Medium |
| S5 | Access attempt di luar jam operasional (weekend, malam) | Rule-based | 🟡 Medium |
| S6 | Visitor "loitering" — masih Checked-in >8 jam padahal purpose="Delivery" (30 min) | Rule-based | 🟡 Medium |
| S7 | Multiple failed OTP attempts dari IP sama (portal) | Rule-based | 🟡 Medium |
| S8 | Anomali pola visit dibanding baseline (ML) | Azure Anomaly Detector | 🟡 Medium |

### 2.2. Data-Quality Related

| # | Anomaly | Deteksi | Severity |
|---|---|---|---|
| D1 | Visitor dengan email/phone yang sama tapi nama berbeda-beda | Rule-based | 🟡 Medium |
| D2 | Visit tanpa Host (dangling) | Rule-based | 🟡 Medium |
| D3 | Visit dengan CheckIn > CheckOut (impossible timeline) | Rule-based | 🟡 Medium |
| D4 | Visitor record duplikat (same IDNumber, different VisitorID) | Rule-based | 🟡 Medium |

### 2.3. Operational

| # | Anomaly | Deteksi | Severity |
|---|---|---|---|
| O1 | Spike visitor > 2× baseline harian (mungkin event tidak plan) | Azure Anomaly Detector | 🟡 Medium |
| O2 | No-show rate spike > 20% (mungkin phishing pre-reg?) | Rule-based + ML | 🟠 High |
| O3 | Check-in time avg meningkat drastis (bottleneck lobby) | Azure Anomaly Detector | 🟡 Medium |
| O4 | Printer failure rate spike (masalah hardware batch) | Rule-based | 🟠 High |
| O5 | Face recognition FNMR spike (model degradation) | Azure Anomaly Detector | 🟡 Medium |
| O6 | Host response time meningkat (bottleneck approval) | Azure Anomaly Detector | 🟢 Low |

### 2.4. Compliance-Related

| # | Anomaly | Deteksi | Severity |
|---|---|---|---|
| C1 | Consent renewal expired tanpa revocation ada | Rule-based | 🟡 Medium |
| C2 | PII field accessed berulang tanpa business justification | Rule-based | 🟠 High |
| C3 | Blacklist override rate spike (bisa jadi PIN compromised) | Rule-based | 🔴 Critical |
| C4 | Data retention exceeded (record > 2 tahun tapi belum di-archive) | Rule-based | 🟡 Medium |

---

## 3. Architecture Overview

### 3.1. Diagram

```text
┌───────────────────────────────────────────────────────────────┐
│                    DATA SOURCES                                │
│  Dataverse Tables: Visits, Visitors, AuditLog, Blacklist,     │
│  FaceMatchLogs, PrintJobs, EmailOTP                            │
└───────────────────────────┬───────────────────────────────────┘
                            │
              ┌─────────────┴────────────┐
              │                          │
              ▼                          ▼
┌──────────────────────┐    ┌──────────────────────────┐
│  RULE-BASED ENGINE   │    │  ML-BASED ENGINE         │
│  (Power Automate)    │    │  (Azure Anomaly Detector)│
│                      │    │                          │
│  Scheduled flows:    │    │  Time-series analysis:   │
│  - F22: Every 5 min  │    │  - F23: Hourly aggregate │
│  - F24: Hourly       │    │  - Send to Azure API     │
│  - F26: Daily        │    │  - Receive anomaly score │
│                      │    │  - Threshold-based alert │
│  Real-time triggers: │    │                          │
│  - Blacklist hit     │    │  Models trained:         │
│  - OTP failures      │    │  - Visitor volume        │
│  - Face marginal     │    │  - Check-in latency      │
│                      │    │  - No-show rate          │
└──────────┬───────────┘    └──────────┬───────────────┘
           │                            │
           └────────────┬───────────────┘
                        │
                        ▼
            ┌─────────────────────────┐
            │  ANOMALY DECISIONS      │
            │  Table: AnomalyAlerts   │
            └───────────┬─────────────┘
                        │
              ┌─────────┴─────────┐
              ▼                   ▼
     ┌────────────────┐  ┌─────────────────┐
     │  Alert         │  │  Auto Actions   │
     │  Notifications │  │  (via flows)    │
     │                │  │                 │
     │  - Teams msg   │  │  - Trigger F8   │
     │  - Email       │  │    (blacklist)  │
     │  - SMS         │  │  - Block IP     │
     │  - PBI drill   │  │  - Freeze user  │
     └────────────────┘  └─────────────────┘
```

### 3.2. Tech Stack

| Component | Tech |
|---|---|
| **Rule engine** | Power Automate scheduled flows |
| **ML engine** | Azure AI Anomaly Detector (managed service) |
| **Data source** | Dataverse (via Power Automate connector) |
| **Alert delivery** | Teams + Outlook + SMS (Twilio) |
| **Dashboard** | Power BI (page baru: Anomaly Insights) |
| **Feedback loop** | Custom Canvas App form for reviewer |

---

## 4. Rule-Based Detection

### 4.1. Rule Catalog

Semua rule di-definisikan di **tabel `visman_anomaly_rules`** (bukan hardcode di flow):

| RuleID | Category | Rule Name | Query/Condition | Severity | Enabled |
|---|---|---|---|---|---|
| R-S1 | Security | Same ID different names | Visitors WHERE IDNumber shared >1 Name | 🔴 Critical | ✅ |
| R-S2 | Security | Portal registration burst | Portal registrations WHERE Same IP, >5 in 60 sec | 🟠 High | ✅ |
| R-S3 | Security | Repeated blacklist hits | AuditLog WHERE EventType=BLACKLIST_HIT, same TargetName >3 in 24h | 🟠 High | ✅ |
| R-S4 | Security | Face marginal repeated | FaceMatchLogs WHERE Confidence 0.6-0.79, same visitor >3 times | 🟡 Medium | ✅ |
| R-S5 | Security | After-hours access | Visits WHERE CheckInTime NOT BETWEEN 07:00-19:00 | 🟡 Medium | ✅ |
| R-S6 | Security | Loitering | Visits WHERE Status=CheckedIn AND (NOW - CheckInTime) > ExpectedDuration + 4h | 🟡 Medium | ✅ |
| R-S7 | Security | OTP brute force | EmailOTP WHERE Same IP, >10 failed in 1h | 🟡 Medium | ✅ |
| R-D1 | DataQuality | Email/phone shared multiple names | Visitors WHERE (Email OR Phone) shared >1 distinct Name | 🟡 Medium | ✅ |
| R-D2 | DataQuality | Visit without host | Visits WHERE HostID IS NULL | 🟡 Medium | ✅ |
| R-D3 | DataQuality | Impossible timeline | Visits WHERE CheckInTime > CheckOutTime | 🟡 Medium | ✅ |
| R-D4 | DataQuality | Duplicate visitor | Visitors WHERE IDNumber shared >1 VisitorID | 🟡 Medium | ✅ |
| R-O2 | Operational | No-show spike | Visits WHERE Status=No-show, count(today) > 1.5 × avg(last 30 days) | 🟠 High | ✅ |
| R-O4 | Operational | Printer failure spike | PrintJobs WHERE Status=Failed, count(1h) > 5 | 🟠 High | ✅ |
| R-C1 | Compliance | Consent expired active | FaceEnrollments WHERE ConsentRenewalDue < NOW - 30d, Status=Active | 🟡 Medium | ✅ |
| R-C2 | Compliance | PII access frequent | AuditLog WHERE EventType=BLACKLIST_ACCESS, same user >20 in 1h | 🟠 High | ✅ |
| R-C3 | Compliance | Override rate spike | AuditLog WHERE EventType=BLACKLIST_OVERRIDE, count(1h) > 3 | 🔴 Critical | ✅ |
| R-C4 | Compliance | Retention exceeded | Visits WHERE VisitDate < NOW - 730d, NOT Archived | 🟡 Medium | ✅ |

### 4.2. Flow F22 — Rule Evaluator (Real-time)

**Trigger**: Scheduled every 5 menit (fast rules)

```text
[Trigger: Recurrence every 5 min]
      ↓
[Get enabled rules WHERE Frequency = "5min" AND Enabled = true]
      ↓
[For each rule:]
   ├─ Execute query via Dataverse connector
   ├─ Count matches
   ├─ IF count > 0:
   │    - Create AnomalyAlert record
   │    - Determine action based on severity
   │    - Trigger F25 (Alert Delivery)
   └─ Log execution to AuditLog
      ↓
[Return summary: N rules evaluated, M alerts created]
```

Contoh query untuk R-S3 (Repeated blacklist hits):

```
Query: 
  List records from AuditLog
  Filter: EventType eq 'BLACKLIST_HIT' AND createdon ge {NOW - 24h}
  Group by: TargetName
  Filter groups: count > 3
```

### 4.3. Flow F24 — Rule Evaluator (Hourly)

**Trigger**: Scheduled every hour

Untuk rules yang butuh window lebih besar:
- R-D1: Email/phone shared names (query batch)
- R-D4: Duplicate visitor
- R-S6: Loitering
- R-O4: Printer failure spike
- R-C2: PII access frequent

### 4.4. Flow F26 — Rule Evaluator (Daily)

**Trigger**: Scheduled daily 06:00 WIB

Untuk rules retrospective:
- R-C1: Consent expired active
- R-C4: Retention exceeded
- R-O2: No-show spike (dibanding avg 30 hari)

### 4.5. Definisi Rule di Dataverse

Rules di-definisi sebagai **konfigurasi**, bukan code. Struktur tabel `visman_anomaly_rules`:

| Kolom | Type | Deskripsi |
|---|---|---|
| **RuleID** | Text (10) | R-S1, R-S2, dst |
| **Category** | Choice | Security / DataQuality / Operational / Compliance |
| **RuleName** | Text | Human-readable |
| **Description** | Multiline | Full description |
| **QueryDefinition** | Multiline (JSON) | Query definition (table, filter, group, aggregate) |
| **Threshold** | Number | Trigger threshold |
| **Frequency** | Choice | 5min / hourly / daily |
| **Severity** | Choice | Low / Medium / High / Critical |
| **Enabled** | Yes/No | Feature flag |
| **NotifyChannels** | Multi-choice | Teams / Email / SMS |
| **NotifyRecipients** | Multiline | Comma-separated emails/groups |
| **AutoActionFlow** | Text | Optional flow name for auto action |
| **SuppressDurationMin** | Number | De-dup: kalau alert sama muncul dalam X min, suppress |

Admin bisa **edit/add/disable** rule via Admin panel tanpa deploy new code.

---

## 5. ML-Based Detection (Azure Anomaly Detector)

### 5.1. Azure Anomaly Detector — Overview

**Azure AI Anomaly Detector** = managed service untuk time-series anomaly detection.

**Advantages** vs rule-based:
- ✅ Adaptive — belajar dari baseline history, tidak perlu hardcode threshold
- ✅ Seasonal-aware — kenal pattern harian (peak jam 9 pagi), mingguan (rendah weekend)
- ✅ Multivariate — bisa correlate multiple metric
- ✅ No labeled training data required (unsupervised)

**Model options**:
- **Univariate** — 1 metric per time-series (contoh: visitor count per hour)
- **Multivariate** — banyak metric bersamaan (contoh: visitor + check-in latency + no-show rate)

### 5.2. Metrics untuk ML Detection

Metric yang di-monitor via Azure Anomaly Detector:

| Metric ID | Metric | Granularity | Model |
|---|---|---|---|
| M1 | Visitor count per hour | Hourly | Univariate |
| M2 | Check-in latency avg per hour | Hourly | Univariate |
| M3 | No-show rate per day | Daily | Univariate |
| M4 | Face match failure rate per day | Daily | Univariate |
| M5 | Print job failure rate per hour | Hourly | Univariate |
| M6 | OTP failure rate per hour | Hourly | Univariate |
| M7 | **Composite** — Visitor + Latency + No-show + Failure | Hourly | **Multivariate** |

### 5.3. Data Preparation

Time-series data di-aggregate dari Dataverse → send ke Azure:

```powerfx
// Flow F23 — Prep & Send to Azure Anomaly Detector (hourly)

[Trigger: Recurrence every 1 hour]
      ↓
[Query Visits — last 90 days aggregate per hour]
   → Format: [{"timestamp":"2026-08-01T10:00:00Z","value":45}, ...]
      ↓
[Call Azure Anomaly Detector API]
   Endpoint: POST /anomalydetector/v1.1-preview/timeseries/last/detect
   Body: {
     "series": [{time, value}, ...],
     "granularity": "hourly",
     "sensitivity": 95
   }
   Response: {
     "isAnomaly": true/false,
     "expectedValue": 42,
     "upperMargin": 5,
     "lowerMargin": 5,
     "severity": 0.87
   }
      ↓
[IF isAnomaly = true]:
   Create AnomalyAlert record
   Trigger F25 (Alert Delivery)
      ↓
[Log to AuditLog]
```

### 5.4. Sensitivity Tuning

Azure Anomaly Detector `sensitivity` parameter (0-100):
- **Low (30-50)** — Deteksi hanya anomali besar (recommended production)
- **Medium (60-80)** — Balance
- **High (85-100)** — Sensitif, banyak alerts (untuk debugging awal)

Initial deployment: mulai dengan **sensitivity = 95** (agak sensitif) → tune down setelah baseline established (target: 5-20 alerts/hari).

### 5.5. Multivariate Analysis

Untuk deteksi pattern kompleks (M7), gunakan Azure Anomaly Detector **Multivariate** endpoint:

```
POST /anomalydetector/v1.1-preview/multivariate/detect
Body:
  - Multiple time-series (visitor, latency, no-show, failure)
  - Model reference (trained per bulan)

Response:
  - Interpretasi correlation antar metric
  - Top contributor metrics untuk anomaly
```

Contoh insight:
> "Visitor spike at 14:00 correlated with print failure spike — possible printer bottleneck causing check-in delay."

---

## 6. Alert Actions

### 6.1. Alert Delivery — Flow F25

**Trigger**: Called from F22, F23, F24, F26

```text
[Input: alertRecord]
   - AnomalyID
   - Category
   - Severity
   - Details
   - Suggested Action
      ↓
[Determine channels + recipients from rule definition]
      ↓
[Parallel branch]:
   ├─ [Post Teams adaptive card ke channel]
   │   channel = "Security Alerts" untuk S* + C*
   │   channel = "Ops Alerts" untuk D* + O*
   │
   ├─ [Send email]
   │   To: recipients from rule config
   │   Priority: High untuk Critical, Normal untuk Medium
   │
   └─ [SMS via Twilio] (jika Severity=Critical AND VM_EnableSMS=true)
      ↓
[Log to AuditLog]
      ↓
[Update AnomalyAlert record: Status = Notified]
```

### 6.2. Adaptive Card Template

```json
{
  "type": "AdaptiveCard",
  "version": "1.4",
  "body": [
    {
      "type": "TextBlock",
      "text": "🚨 Anomaly Detected: @{alertRecord.RuleName}",
      "size": "Large",
      "weight": "Bolder",
      "color": "@{if(severity='Critical','Attention','Warning')}"
    },
    {
      "type": "FactSet",
      "facts": [
        { "title": "Category:", "value": "@{alertRecord.Category}" },
        { "title": "Severity:", "value": "@{alertRecord.Severity}" },
        { "title": "Detected at:", "value": "@{alertRecord.DetectedAt}" },
        { "title": "Details:", "value": "@{alertRecord.Details}" },
        { "title": "Occurrences:", "value": "@{alertRecord.OccurrenceCount}" }
      ]
    },
    {
      "type": "TextBlock",
      "text": "**Suggested Action**: @{alertRecord.SuggestedAction}",
      "wrap": true
    }
  ],
  "actions": [
    { "type": "Action.OpenUrl", "title": "🔍 Investigate", "url": "..." },
    { "type": "Action.Submit", "title": "✓ Acknowledge", "data": { "alertId": "@{alertRecord.AnomalyID}" } },
    { "type": "Action.Submit", "title": "❌ False Positive", "data": { "alertId": "@{alertRecord.AnomalyID}", "action": "flag_fp" } }
  ]
}
```

### 6.3. Auto Actions

Untuk anomaly tertentu, sistem bisa auto-respond (tidak perlu manual):

| Anomaly | Auto Action |
|---|---|
| R-S2 (Portal burst) | Auto-block IP for 1 hour (add to WAF blocklist) |
| R-S3 (Blacklist hits repeated) | Escalate ke Security Head via F8 |
| R-S7 (OTP brute force) | Block email untuk request OTP baru selama 24h |
| R-C3 (Override rate spike) | **Force PIN rotation** — invalidate current admin PIN, require new |
| R-O4 (Printer failure) | Auto-disable printer di UP + trigger fallback |

Untuk lain-lain: hanya alert, tidak auto action (butuh human judgment).

---

## 7. Data Model

### 7.1. Tabel `visman_anomaly_alerts`

| Kolom | Type | Deskripsi |
|---|---|---|
| **AlertID** *(PK)* | Autonumber (AL-000001) | PK |
| **RuleID** *(FK)* | Lookup → AnomalyRules | Which rule fired |
| **Category** | Choice | Security/DataQuality/Operational/Compliance |
| **Severity** | Choice | Low/Medium/High/Critical |
| **DetectedAt** | DateTime | Timestamp detect |
| **DetectedBy** | Choice | RuleBased / ML |
| **Title** | Text | Short title |
| **Details** | Multiline | Full detail |
| **AffectedRecords** | Multiline (JSON) | Array of record IDs terkait |
| **OccurrenceCount** | Number | Berapa kali (untuk agregasi) |
| **SuggestedAction** | Multiline | Rekomendasi apa yang harus dilakukan |
| **Status** | Choice | New / Notified / Acknowledged / Investigating / Resolved / FalsePositive |
| **AssignedTo** | Lookup → SystemUsers | Yang di-assign untuk investigasi |
| **ResolvedAt** | DateTime | Kapan resolved |
| **Resolution** | Multiline | Apa yang dilakukan |
| **FeedbackLabel** | Choice | Valid / FalsePositive / NeedTuning |
| **FeedbackNote** | Multiline | Alasan feedback |

### 7.2. Tabel `visman_anomaly_rules`

(Sudah didefinisikan di §4.5)

### 7.3. Metric Time-series Storage

Untuk ML analysis, aggregate metric disimpan di:

**Option A** — Dataverse table `visman_metric_snapshots`:
- Kolom: MetricID, Timestamp, Value, Metadata
- Retention: 2 tahun (untuk train ML baseline)

**Option B** — Azure Table Storage (lebih murah untuk high-volume):
- Untuk enterprise dengan volume tinggi
- Cost-effective untuk time-series

**Recommended untuk VisMan**: Option A (Dataverse), karena volume manageable (~500 records/hari) dan konsisten dengan data lain.

---

## 8. Integration dengan Power BI Dashboard

### 8.1. Page Baru — Anomaly Insights

Tambah **1 page baru** ke Power BI Dashboard existing (dari v0.5):

**Anomaly Insights Page**:

| Widget | Content |
|---|---|
| **Alert Count (Today)** | KPI card total alerts hari ini |
| **Alert by Severity** | Donut chart |
| **Alert Trend (30 days)** | Line chart |
| **Top Rules Triggered** | Bar chart Top 10 |
| **Alert Heatmap** | Time-of-day × Day-of-week |
| **Unresolved Alerts** | Table dengan filter |
| **False Positive Rate** | KPI + trend |
| **Anomaly Detector Confidence** | Line chart ML anomaly score |
| **Drill-through** | Klik alert → detail visit + audit log |

### 8.2. DAX Measures

```dax
Alert Count Today = 
CALCULATE(
    COUNTROWS('AnomalyAlerts'),
    'AnomalyAlerts'[DetectedAt] >= TODAY()
)

Critical Alerts Unresolved = 
CALCULATE(
    COUNTROWS('AnomalyAlerts'),
    'AnomalyAlerts'[Severity] = "Critical",
    'AnomalyAlerts'[Status] <> "Resolved"
)

False Positive Rate = 
DIVIDE(
    CALCULATE(COUNTROWS('AnomalyAlerts'), 'AnomalyAlerts'[FeedbackLabel] = "FalsePositive"),
    CALCULATE(COUNTROWS('AnomalyAlerts'), NOT ISBLANK('AnomalyAlerts'[FeedbackLabel]))
)

Alert Detection Latency (min) = 
AVERAGEX(
    'AnomalyAlerts',
    DATEDIFF(
        'AnomalyAlerts'[DetectedAt],
        'AnomalyAlerts'[ResolvedAt],
        MINUTE
    )
)
```

### 8.3. Row-Level Security

Restrict access:
- **Admin + Security** → All alerts
- **Manager** → Only Operational + DataQuality categories
- **DPO** → Only Compliance category
- **Others** → No access

---

## 9. False Positive Handling

### 9.1. Feedback Mechanism

Setiap alert punya button **"Flag as False Positive"** di:
- Teams adaptive card
- Power BI dashboard drill-through
- Admin panel alert detail screen

Flow F27 — Process Feedback:

```text
[Trigger: User klik "False Positive"]
      ↓
[Update AnomalyAlert]:
   - FeedbackLabel = "FalsePositive"
   - FeedbackNote = user input
   - Status = "FalsePositive"
      ↓
[If ML-based rule]:
   → Feed feedback to Azure Anomaly Detector as label
   → Improve future predictions
      ↓
[If rule-based]:
   → Increment "FP counter" per rule
   → IF FP rate > 30% → alert Admin to review rule threshold
      ↓
[Log ke AuditLog]
```

### 9.2. Rule Tuning

Weekly review meeting untuk tune rules:

1. **False positive rate** per rule (target < 15%)
2. **Missed alerts** — feedback dari incident manual yang tidak ter-detect (adjust threshold)
3. **Alert fatigue** — kalau > 50 alerts/hari untuk 1 rule → tighten threshold

### 9.3. Auto-Tuning

Untuk ML-based, Azure Anomaly Detector belajar dari feedback:
- Semakin banyak feedback "false positive" untuk pattern tertentu → model adjust sensitivity
- Batch retrain multivariate model bulanan dengan data 90 hari

---

## 10. Cost Estimation

### 10.1. Azure Anomaly Detector Pricing

Per Aug 2026 (perkirakan):

| Tier | Transactions | Cost |
|---|---|---|
| Free (F0) | 20K/month | $0 |
| Standard (S0) | 100K/month | $0.20 per 1K after free |

### 10.2. Estimasi Bulanan VisMan

Asumsi 24 metric detection calls per hari × 30 hari = 720 calls univariate/bulan
Plus 1 multivariate call/hari = 30 calls/bulan

Total: ~750 transactions/bulan (well under free tier)

**Cost**: **$0/bulan** (dalam free tier)

Kalau scale ke enterprise (multiple locations, higher frequency):
- 5 lokasi × 24 metric × 30 hari = 3.600 calls/bulan
- Masih dalam free tier

### 10.3. Additional Cost

- Power Automate premium: already licensed
- Dataverse storage untuk alerts: ~negligible
- **Total incremental**: **$0-5/bulan** ✅ Very cost-effective

---

## 11. Deployment Steps

### 11.1. Timeline: 2-3 Minggu

**Phase 1 — Setup (3 hari)**

1. Provision Azure Anomaly Detector resource
2. Buat tabel `visman_anomaly_rules`, `visman_anomaly_alerts`, `visman_metric_snapshots`
3. Import initial rule catalog (17 rules dari §4.1)

**Phase 2 — Build Rule Engine (5 hari)**

4. Buat Flow F22 (Real-time rule eval, 5-min)
5. Buat Flow F24 (Hourly rule eval)
6. Buat Flow F26 (Daily rule eval)
7. Buat Flow F25 (Alert delivery)
8. Test dengan data existing

**Phase 3 — Build ML Engine (3 hari)**

9. Buat Flow F23 (ML detection hourly)
10. Configure metrics M1-M7
11. Initial baseline training (dari 30-90 hari data historis)
12. Test sensitivity tuning

**Phase 4 — Feedback & Dashboard (3 hari)**

13. Buat Flow F27 (False positive feedback processor)
14. Extend Power BI dashboard dengan Anomaly Insights page
15. Configure alert channels (Teams, Email, SMS)

**Phase 5 — Tuning & Rollout (3-5 hari)**

16. Soft launch — enable alerts tapi hanya kirim ke IT team (not stakeholders)
17. Monitor 1 minggu, tune rules & sensitivity
18. Rollout ke Security team + Ops team
19. Training user tentang cara handle alerts + false positive feedback

---

## 12. Testing Checklist

### 12.1. Functional

- [ ] Rule R-S1 (same ID different names) → alert triggered
- [ ] Rule R-S3 (repeated blacklist hits) → alert + F8 escalation
- [ ] Rule R-C3 (override rate spike) → PIN rotation auto-triggered
- [ ] Rule R-D2 (visit without host) → daily digest email
- [ ] ML M1 (visitor volume) → anomaly detected saat inject spike test
- [ ] Multivariate → correlation insight generated
- [ ] Alert deliver ke Teams + email dalam 30 detik
- [ ] SMS delivered untuk Critical severity
- [ ] Feedback "False Positive" update record + retrain ML

### 12.2. Non-Functional

- [ ] Rule eval F22 latency < 30 detik per run
- [ ] ML detection F23 latency < 60 detik per run
- [ ] MTTD < 5 menit untuk critical alerts
- [ ] Uptime rule engine > 99%
- [ ] Azure Anomaly Detector uptime > 99.9%

### 12.3. Tuning

- [ ] Baseline established untuk semua metric setelah 30 hari
- [ ] False positive rate < 15% setelah tuning phase
- [ ] Alert fatigue check: no rule > 20 alerts/hari
- [ ] All alerts have suggested action

### 12.4. Integration

- [ ] Anomaly alerts di Power BI dashboard ter-refresh setiap 15 menit
- [ ] Drill-through dari alert ke detail Visit/Visitor works
- [ ] RLS applied: Manager tidak lihat Compliance alerts
- [ ] Feedback loop close (feedback → rule tune → next eval)

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — Section 8 Security + 9 NFR
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — F22-F27 baru
- [`POWER_BI_DASHBOARD.md`](./POWER_BI_DASHBOARD.md) — Anomaly Insights page baru
- [`BLACKLIST_MANAGEMENT.md`](./BLACKLIST_MANAGEMENT.md) — F8 integration
- [`FACE_RECOGNITION.md`](./FACE_RECOGNITION.md) — Face marginal + FNMR rules
- [`AUTO_BADGE_PRINTING.md`](./AUTO_BADGE_PRINTING.md) — Printer failure rules
- [Azure AI Anomaly Detector docs](https://learn.microsoft.com/en-us/azure/ai-services/anomaly-detector/)

---

**Versi Dokumen**: 1.2
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: Solution Architect, Security Analyst, Data Engineer
