# VisMan Power BI — Analytics Report

Git-friendly **Power BI Project (PBIP)** source untuk VisMan analytics dashboard.

## 📁 Struktur

```
powerbi/
├── README.md                                   ← file ini
├── VisMan.Analytics.pbip                       ← Power BI project file (entry point)
├── VisMan.Analytics.SemanticModel/             ← Semantic model (dataset)
│   ├── definition.pbism                        ← Model settings
│   ├── model.tmdl                              ← Full model (TMDL — tabular model)
│   ├── definition/
│   │   ├── tables/
│   │   │   ├── FactVisit.tmdl                  ← Fact table
│   │   │   ├── DimVisitor.tmdl                 ← Visitor dimension
│   │   │   ├── DimHost.tmdl                    ← Host dimension
│   │   │   ├── DimDate.tmdl                    ← Date dimension (auto-gen)
│   │   │   ├── FactCheckIn.tmdl                ← Check-in events
│   │   │   ├── FactFaceMatch.tmdl              ← Face match log
│   │   │   ├── FactAnomalyAlert.tmdl           ← Anomaly alerts
│   │   │   └── FactBotMessage.tmdl             ← Bot conversation metrics
│   │   ├── relationships.tmdl                  ← All FK relationships
│   │   ├── measures/
│   │   │   ├── VisitorMetrics.tmdl             ← Total visitors, VIP, walk-ins, etc
│   │   │   ├── SecurityMetrics.tmdl            ← Blacklist hits, face fails
│   │   │   ├── OperationalMetrics.tmdl         ← Avg check-in duration, SLA
│   │   │   ├── BotMetrics.tmdl                 ← Handoff rate, cost, satisfaction
│   │   │   └── TimeIntelligence.tmdl           ← YoY, MoM, rolling averages
│   │   └── perspectives/
│   │       ├── Executive.tmdl                  ← Perspective: exec-only measures
│   │       └── Security.tmdl                   ← Perspective: security team
│   └── DataSources.tmdl                        ← Dataverse connection string template
│
├── VisMan.Analytics.Report/                    ← Report visual pages
│   ├── definition.pbir                         ← Report settings
│   ├── report.json                             ← Report structure
│   ├── definition/
│   │   ├── pages/                              ← Individual dashboard pages
│   │   │   ├── ExecutiveOverview.json
│   │   │   ├── DailyOperations.json
│   │   │   ├── SecurityDashboard.json
│   │   │   ├── VisitorInsights.json
│   │   │   ├── BotAnalytics.json
│   │   │   └── AnomalyDetection.json
│   │   └── bookmarks/                          ← Reusable bookmark states
│   └── StaticResources/
│       └── SharedResources/BaseThemes/
│           └── VisManTheme.json                ← Corporate colors & fonts
│
└── deploy/
    ├── deploy-workspace.ps1                    ← Deploy PBIP to workspace via PowerShell
    ├── refresh-dataset.ps1                     ← Trigger dataset refresh
    ├── set-rls.ps1                              ← Row-level security setup
    └── azure-devops-pipeline.yml               ← CI/CD template
```

---

## 🚀 Quick Start

### Prerequisites

- Power BI Desktop **v2.128+** (Feb 2024 or newer) — supports PBIP + TMDL
- Power BI service workspace access
- (Optional) `pbi-tools` for CLI operations: `npm i -g pbi-tools`

### Open in Power BI Desktop

1. Open **Power BI Desktop**
2. File → Open → Browse to `solutions/powerbi/VisMan.Analytics.pbip`
3. Sign in to your tenant
4. Connect to Dataverse:
   - Get Data → Dataverse
   - Server URL: `https://YOUR-ENV.crm.dynamics.com`
   - Connection mode: **DirectQuery** (recommended for real-time) or Import
   - Select tables: `visman_visit`, `visman_visitor`, `visman_host`, etc.
5. Refresh & explore

### Publish to Service

```powershell
cd solutions/powerbi
.\deploy\deploy-workspace.ps1 -WorkspaceId "abc-def-123" -PbipPath ".\VisMan.Analytics.pbip"
```

---

## 📊 Report Pages

| Page | Audience | Key Visuals |
|------|----------|-------------|
| **Executive Overview** | C-level, Ops director | KPI cards (Visitors/day/mo/yr, VIP count), YoY trend, Top hosts, Building utilization heatmap |
| **Daily Operations** | Reception, Ops manager | Today's visitors list, Active check-ins (real-time), Check-out overdue, Avg dwell time |
| **Security Dashboard** | Security team, CISO | Blacklist hits (last 30d), Face match failures, Anomaly alerts by severity, Escort compliance |
| **Visitor Insights** | Marketing, HR | Company distribution, Purpose word-cloud, Repeat visitors, Conversion funnel |
| **Bot Analytics** | Product owner | Sessions/day, Handoff rate, LLM token cost trend, Top intents, Language mix |
| **Anomaly Detection** | Security ops | Alerts timeline, Rule-triggered vs ML-detected, False positive rate, MTTA/MTTR |

---

## 🧮 Semantic Model — Measures Preview

Full DAX code di `SemanticModel/definition/measures/*.tmdl`. Contoh key measures:

### Visitor Metrics

```dax
Total Visitors = 
DISTINCTCOUNT(FactVisit[VisitId])

Total Visitors Today = 
CALCULATE(
    [Total Visitors],
    FactVisit[VisitDate] = TODAY()
)

VIP Visitors YoY % = 
VAR CurrentYear = CALCULATE([Total Visitors], FactVisit[IsVIP] = TRUE())
VAR PriorYear = CALCULATE([Total Visitors], SAMEPERIODLASTYEAR(DimDate[Date]), FactVisit[IsVIP] = TRUE())
RETURN DIVIDE(CurrentYear - PriorYear, PriorYear)

Avg Check-in Duration (min) = 
AVERAGEX(
    FILTER(FactVisit, NOT ISBLANK(FactVisit[ActualDeparture])),
    DATEDIFF(FactVisit[ActualArrival], FactVisit[ActualDeparture], MINUTE)
)
```

### Security Metrics

```dax
Blacklist Hits (30d) = 
CALCULATE(
    COUNTROWS(FactAnomalyAlert),
    FactAnomalyAlert[RuleKey] = "BLACKLIST_MATCH",
    DATESINPERIOD(DimDate[Date], TODAY(), -30, DAY)
)

Face Match Success Rate = 
DIVIDE(
    CALCULATE(COUNTROWS(FactFaceMatch), FactFaceMatch[Matched] = TRUE()),
    COUNTROWS(FactFaceMatch)
) * 100

Face Match Median Confidence = 
MEDIAN(FactFaceMatch[Confidence])
```

### Bot Metrics

```dax
Bot Handoff Rate = 
DIVIDE(
    CALCULATE(DISTINCTCOUNT(FactBotMessage[SessionId]), FactBotMessage[Handoff] = TRUE()),
    DISTINCTCOUNT(FactBotMessage[SessionId])
) * 100

LLM Cost Daily (USD) = 
SUMX(
    FactBotMessage,
    FactBotMessage[TokensUsed] * 0.000015  // GPT-4o input rate
)
```

---

## 🎨 VisMan Theme

`StaticResources/BaseThemes/VisManTheme.json`:

```json
{
  "name": "VisMan Corporate",
  "dataColors": ["#0F4C81", "#4A90D9", "#0FA564", "#F5A623", "#D0021B", "#8B2C7B"],
  "background": "#F8FAFC",
  "foreground": "#1A1A1A",
  "tableAccent": "#0F4C81",
  "fontFamily": "Segoe UI"
}
```

---

## 🔐 Row-Level Security (RLS)

3 roles didefinisi di semantic model:

| Role | DAX Filter |
|------|------------|
| **Global Admin** | (no filter — all data) |
| **Building Manager** | `[BuildingId] = USERNAME() lookup` |
| **Host** | `[HostEmail] = USERNAME()` (see own visits) |
| **Security Team** | (all visits + anomaly alerts) |

Setup via `deploy/set-rls.ps1` after publish.

---

## 🔗 References

- Blueprint: [`docs/POWER_BI_DASHBOARD.md`](../../docs/POWER_BI_DASHBOARD.md)
- Model docs: [Semantic Model README](./VisMan.Analytics.SemanticModel/README.md)
- PBIP format: [Microsoft docs](https://learn.microsoft.com/power-bi/developer/projects/projects-overview)
- TMDL syntax: [Microsoft docs](https://learn.microsoft.com/analysis-services/tmdl/tmdl-overview)
