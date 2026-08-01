# 📊 VisMan — Power BI Dashboard Blueprint

> Dokumen ini adalah **cetak biru teknis** untuk membangun **Dashboard Power BI** VisMan yang menyajikan **visualisasi real-time** aktivitas kunjungan, **tren historis**, dan **analitik operasional** — untuk Reception Manager, HR, Security, dan Facility Manager.
>
> Dashboard dirancang **mobile-friendly**, mendukung **Row-Level Security** (RLS), dan bisa di-**embed di Microsoft Teams**.

---

## 📖 Daftar Isi

- [1. Overview & Audience](#1-overview--audience)
- [2. Prasyarat](#2-prasyarat)
- [3. Arsitektur Data](#3-arsitektur-data)
- [4. Setup Koneksi Dataverse](#4-setup-koneksi-dataverse)
- [5. Data Model (Star Schema)](#5-data-model-star-schema)
- [6. Calculated Columns & Tabel Bantu](#6-calculated-columns--tabel-bantu)
- [7. DAX Measures](#7-dax-measures)
- [8. Report Pages](#8-report-pages)
  - [8.1. Page 1 — Overview Hari Ini](#81-page-1--overview-hari-ini)
  - [8.2. Page 2 — Trend Historis](#82-page-2--trend-historis)
  - [8.3. Page 3 — Host Analytics](#83-page-3--host-analytics)
  - [8.4. Page 4 — Company & Purpose](#84-page-4--company--purpose)
  - [8.5. Page 5 — Security & Compliance](#85-page-5--security--compliance)
  - [8.6. Page 6 — Operational Health](#86-page-6--operational-health)
  - [8.7. Page 7 — Mobile Layout](#87-page-7--mobile-layout)
- [9. Row-Level Security (RLS)](#9-row-level-security-rls)
- [10. Refresh Strategy](#10-refresh-strategy)
- [11. Publishing & Distribution](#11-publishing--distribution)
- [12. Embed di Microsoft Teams](#12-embed-di-microsoft-teams)
- [13. Alert & Subscription](#13-alert--subscription)
- [14. Testing Checklist](#14-testing-checklist)
- [15. Next Steps](#15-next-steps)

---

## 1. Overview & Audience

| Aspek | Detail |
|---|---|
| **Nama Report** | `VisMan Analytics` |
| **Format** | 7 halaman (6 desktop + 1 mobile-optimized) |
| **Data Source** | Dataverse (VisMan environment) |
| **Refresh Mode** | Hybrid: DirectQuery untuk "Today", Import untuk historis |
| **Target Workspace** | `VisMan - Production` |
| **Distribution** | Power BI App + Teams tab + Email subscription |

### Audience & Kebutuhan

| Persona | Page yang Relevan | Kebutuhan Utama |
|---|---|---|
| 👔 **Reception Manager** | Overview, Operational Health | Monitor visitor aktif, kinerja resepsionis |
| 👥 **HR Department** | Host Analytics, Company | Track interview candidate, vendor visits |
| 🛡 **Security Officer** | Security & Compliance | Audit blacklist, visit after-hours, durasi ekstrem |
| 🏢 **Facility Manager** | Trend Historis, Operational | Kapasitas lobby, planning resource |
| 💼 **C-Level (Executive)** | Overview + Mobile | KPI ringkas: total kunjungan, top companies |

---

## 2. Prasyarat

1. **Milestone v0.1–v0.4 live** — tabel Dataverse sudah terisi data operasional minimal 30 hari.
2. **Power BI Desktop** versi terbaru (min. **June 2026**).
3. **Power BI Pro / Premium Per User** lisensi untuk workspace target.
4. Akun dengan role:
   - **System Administrator** di Dataverse (untuk baca semua tabel)
   - **Workspace Admin** di Power BI Service
5. Untuk **RLS**: daftar email host + admin, atau AAD Security Groups.

---

## 3. Arsitektur Data

```
┌──────────────────────────────────────────────────────────────┐
│                      DATAVERSE                               │
│  ┌──────────┐ ┌────────┐ ┌───────┐ ┌────────┐ ┌───────────┐│
│  │Visitors  │ │ Hosts  │ │Visits │ │Badges  │ │Blacklist  ││
│  └──────────┘ └────────┘ └───────┘ └────────┘ └───────────┘│
│                      │                                       │
└──────────────────────┼───────────────────────────────────────┘
                       │
                       │ Dataverse Connector
                       ▼
┌──────────────────────────────────────────────────────────────┐
│                POWER BI DATASET                              │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  FACT TABLE:  factVisits (import)                    │   │
│  │  ────────────────────────────────                    │   │
│  │  DIMENSIONS:                                         │   │
│  │  ├─ dimVisitor (import)                              │   │
│  │  ├─ dimHost (import)                                 │   │
│  │  ├─ dimDate (calculated)                             │   │
│  │  ├─ dimTime (calculated)                             │   │
│  │  ├─ dimPurpose (calculated)                          │   │
│  │  └─ dimStatus (calculated)                           │   │
│  │                                                      │   │
│  │  LIVE (DirectQuery) — hanya untuk "Today" page:      │   │
│  │  └─ factVisitsLive                                   │   │
│  └──────────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│                POWER BI REPORT (7 pages)                     │
│  Desktop layout (16:9)  +  Mobile layout (portrait)          │
└──────────────────────────────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│    DISTRIBUTION:                                              │
│    • Power BI App  • Teams Tab  • Email Subscription         │
│    • Alert Rules   • Mobile App (iOS/Android)                │
└──────────────────────────────────────────────────────────────┘
```

---

## 4. Setup Koneksi Dataverse

### 4.1. Import Data (untuk Historical Analysis)

1. **Power BI Desktop** → **Home** → **Get Data** → **Power Platform** → **Dataverse**
2. **Environment URL**: `https://<orgname>.crm5.dynamics.com` *(cek di Power Platform Admin Center)*
3. **Connection Mode**: **Import** (untuk performa optimal)
4. **Navigator** → pilih tabel:
   - ✅ `bc_visits` *(sesuaikan prefix publisher)*
   - ✅ `bc_visitors`
   - ✅ `bc_hosts`
   - ✅ `bc_badges`
   - ✅ `bc_blacklist`
   - ✅ `bc_logs`
5. Klik **Transform Data** untuk masuk **Power Query**.

### 4.2. Query Transformations (Power Query M)

Di **Power Query Editor**, terapkan langkah berikut untuk setiap tabel:

#### `bc_visits` → rename ke `factVisits`

```m
let
    Source = Dataverse.Contents(...),
    Visits = Source{[Schema="bc",Item="visits"]}[Data],
    #"Removed Columns" = Table.RemoveColumns(Visits, {
        "createdon", "modifiedon", "createdby", "modifiedby",
        "importsequencenumber", "overriddencreatedon", "timezoneruleversionnumber"
    }),
    #"Renamed Columns" = Table.RenameColumns(#"Removed Columns", {
        {"bc_visitid",       "visitId"},
        {"bc_visitcode",     "visitCode"},
        {"bc_visitpurpose",  "visitPurpose"},
        {"bc_scheduledat",   "scheduledAt"},
        {"bc_checkinat",     "checkInAt"},
        {"bc_checkoutat",    "checkOutAt"},
        {"bc_durationminutes","durationMinutes"},
        {"bc_visitstatus",   "visitStatus"},
        {"bc_visittype",     "visitType"},
        {"bc_approvalstatus","approvalStatus"},
        {"_bc_visitorid_value", "visitorId"},
        {"_bc_hostid_value",    "hostId"}
    }),
    #"Filtered Recent" = Table.SelectRows(#"Renamed Columns", each 
        [checkInAt] >= Date.AddYears(DateTime.LocalNow(), -2))
in
    #"Filtered Recent"
```

> 💡 **Tip performa**: Filter hanya **2 tahun terakhir** untuk import — data lebih lama diarsipkan ke Azure Blob dan diakses via DirectQuery jika perlu.

#### `bc_visitors` → `dimVisitor`

```m
Table.RenameColumns(Visitors, {
    {"bc_visitorid", "visitorId"},
    {"bc_fullname", "fullName"},
    {"bc_company", "company"},
    {"bc_email", "email"},
    {"bc_phone", "phone"},
    {"bc_photourl", "photoUrl"},
    {"bc_isblacklisted", "isBlacklisted"}
})
```

#### `bc_hosts` → `dimHost`

```m
Table.RenameColumns(Hosts, {
    {"bc_hostid", "hostId"},
    {"bc_fullname", "fullName"},
    {"bc_email", "email"},
    {"bc_department", "department"},
    {"bc_jobtitle", "jobTitle"},
    {"bc_officelocation", "officeLocation"}
})
```

---

## 5. Data Model (Star Schema)

### 5.1. Relationships

Di **Model view**, buat relasi:

| From (Many) | To (One) | Cardinality | Cross Filter |
|---|---|---|---|
| `factVisits[visitorId]` | `dimVisitor[visitorId]` | Many → One | Single |
| `factVisits[hostId]` | `dimHost[hostId]` | Many → One | Single |
| `factVisits[dateCheckIn]` | `dimDate[Date]` | Many → One | Both |
| `factVisits[visitStatus]` | `dimStatus[statusCode]` | Many → One | Single |
| `factVisits[visitPurpose]` | `dimPurpose[purposeCode]` | Many → One | Single |

### 5.2. Diagram Model

```
                    ┌──────────┐
                    │ dimDate  │
                    └─────┬────┘
                          │
              ┌───────────┼───────────┐
              │           │           │
        ┌─────┴───┐ ┌─────┴─────┐ ┌───┴────┐
        │dimHost  │ │factVisits │ │dimStatus│
        └─────────┘ └─┬─────────┘ └────────┘
                      │
              ┌───────┴────────┐
              │                │
        ┌─────┴────┐     ┌─────┴─────┐
        │dimVisitor│     │dimPurpose │
        └──────────┘     └───────────┘
```

---

## 6. Calculated Columns & Tabel Bantu

### 6.1. Tabel `dimDate` (Calendar Table)

Buat via **Modeling → New Table**:

```dax
dimDate =
ADDCOLUMNS(
    CALENDAR(DATE(2025, 1, 1), DATE(2027, 12, 31)),
    "Year",         YEAR([Date]),
    "Quarter",      "Q" & QUARTER([Date]),
    "Month",        MONTH([Date]),
    "MonthName",    FORMAT([Date], "mmm", "id-ID"),
    "MonthYear",    FORMAT([Date], "mmm yyyy", "id-ID"),
    "Day",          DAY([Date]),
    "DayOfWeek",    WEEKDAY([Date], 2),
    "DayName",      FORMAT([Date], "dddd", "id-ID"),
    "IsWeekend",    IF(WEEKDAY([Date], 2) > 5, TRUE, FALSE),
    "IsToday",      IF([Date] = TODAY(), TRUE, FALSE),
    "WeekNum",      WEEKNUM([Date], 2),
    "FiscalYear",   IF(MONTH([Date]) >= 4, YEAR([Date]), YEAR([Date]) - 1)
)
```

> **Sort MonthName** by `Month` column agar urutan bulan benar di visual.

### 6.2. Calculated Columns di `factVisits`

```dax
dateCheckIn = 
    DATE(YEAR(factVisits[checkInAt]), MONTH(factVisits[checkInAt]), DAY(factVisits[checkInAt]))

hourCheckIn = 
    HOUR(factVisits[checkInAt])

isAfterHours = 
    IF(
        OR(
            factVisits[hourCheckIn] < 8,
            factVisits[hourCheckIn] >= 18
        ),
        "After Hours",
        "Business Hours"
    )

durationCategory = 
    SWITCH(TRUE(),
        ISBLANK(factVisits[durationMinutes]),   "Still Active",
        factVisits[durationMinutes] <= 30,      "Short (≤30 min)",
        factVisits[durationMinutes] <= 120,     "Medium (30 min–2 h)",
        factVisits[durationMinutes] <= 240,     "Long (2–4 h)",
        "Very Long (>4 h)"
    )

isCheckOutMethod = 
    // Baca dari tabel Logs dengan RELATED, atau simpan denormalized di factVisits
    // Placeholder — implementasi tergantung skema Logs
    "Kiosk"  // atau "Manual", atau "AutoCheckOut"
```

### 6.3. Tabel Bantu `dimStatus` & `dimPurpose`

```dax
dimStatus = 
DATATABLE(
    "statusCode", STRING,
    "statusLabel", STRING,
    "sortOrder", INTEGER,
    "colorHex", STRING,
    {
        {"Scheduled",  "Terjadwal",       1, "#0078D4"},
        {"CheckedIn",  "Sedang Berkunjung", 2, "#107C10"},
        {"CheckedOut", "Selesai",         3, "#605E5C"},
        {"Cancelled",  "Dibatalkan",      4, "#F7630C"},
        {"NoShow",     "Tidak Hadir",     5, "#D13438"}
    }
)

dimPurpose = 
DATATABLE(
    "purposeCode", STRING,
    "purposeLabel", STRING,
    "sortOrder", INTEGER,
    {
        {"Meeting",   "Meeting",     1},
        {"Interview", "Interview",   2},
        {"Delivery",  "Pengiriman",  3},
        {"Vendor",    "Vendor",      4},
        {"Audit",     "Audit",       5},
        {"Other",     "Lainnya",     6}
    }
)
```

---

## 7. DAX Measures

Buat semua measures di **1 measure table dedicated** bernama `_Measures` untuk kerapihan.

### 7.1. Core Measures

```dax
// Jumlah kunjungan (semua status)
Total Visits = COUNTROWS(factVisits)

// Kunjungan hari ini
Visits Today = 
CALCULATE(
    [Total Visits],
    dimDate[IsToday] = TRUE
)

// Visitor sedang aktif (belum check-out)
Active Visitors Now = 
CALCULATE(
    [Total Visits],
    factVisits[visitStatus] = "CheckedIn"
)

// Rata-rata durasi visit (menit)
Avg Duration (min) = 
AVERAGE(factVisits[durationMinutes])

// Rata-rata durasi visit (format "Xh Ym")
Avg Duration Formatted = 
VAR _avg = [Avg Duration (min)]
VAR _hours = INT(_avg / 60)
VAR _mins = INT(MOD(_avg, 60))
RETURN
    IF(ISBLANK(_avg), "—",
        _hours & "j " & _mins & "m"
    )

// Median durasi (lebih tahan outlier)
Median Duration (min) = 
MEDIAN(factVisits[durationMinutes])
```

### 7.2. Trend & Comparison Measures

```dax
// Kunjungan periode saat ini
Visits Current Period = 
CALCULATE(
    [Total Visits],
    DATESINPERIOD(
        dimDate[Date],
        LASTDATE(dimDate[Date]),
        -30, DAY
    )
)

// Kunjungan periode sebelumnya (untuk comparison)
Visits Previous Period = 
CALCULATE(
    [Total Visits],
    DATESINPERIOD(
        dimDate[Date],
        LASTDATE(dimDate[Date]) - 30,
        -30, DAY
    )
)

// Growth % (WoW / MoM)
Visits Growth % = 
VAR _current  = [Visits Current Period]
VAR _previous = [Visits Previous Period]
RETURN
    IF(_previous = 0, BLANK(),
        DIVIDE(_current - _previous, _previous)
    )

// Kunjungan YTD (Year-to-Date)
Visits YTD = 
TOTALYTD([Total Visits], dimDate[Date])

// Kunjungan 7 hari terakhir
Visits Last 7 Days = 
CALCULATE(
    [Total Visits],
    DATESINPERIOD(dimDate[Date], TODAY(), -7, DAY)
)

// Rata-rata visit per hari (30 hari terakhir)
Avg Daily Visits = 
DIVIDE(
    [Visits Current Period],
    30
)
```

### 7.3. Host & Company Analytics

```dax
// Top Host (nama host dengan visit terbanyak)
Top Host = 
CALCULATE(
    FIRSTNONBLANK(dimHost[fullName], 1),
    TOPN(1, VALUES(dimHost[fullName]), [Total Visits], DESC)
)

// Jumlah host aktif (menerima visit di periode)
Active Hosts Count = 
CALCULATE(
    DISTINCTCOUNT(factVisits[hostId]),
    factVisits[visitStatus] IN {"CheckedIn", "CheckedOut"}
)

// Top Company
Top Company = 
CALCULATE(
    FIRSTNONBLANK(dimVisitor[company], 1),
    TOPN(1, VALUES(dimVisitor[company]), [Total Visits], DESC)
)

// Unique Visitors (visitor unik dalam periode)
Unique Visitors = 
DISTINCTCOUNT(factVisits[visitorId])

// Repeat Visitor Rate (%)
Repeat Visitor Rate = 
VAR _totalVisitors = [Unique Visitors]
VAR _repeatVisitors = 
    CALCULATE(
        DISTINCTCOUNT(factVisits[visitorId]),
        FILTER(
            VALUES(factVisits[visitorId]),
            CALCULATE(COUNTROWS(factVisits)) > 1
        )
    )
RETURN
    DIVIDE(_repeatVisitors, _totalVisitors)
```

### 7.4. Security & Compliance Measures

```dax
// Visitor yang di-blacklist attempted registration (butuh Logs)
Blacklist Attempts = 
CALCULATE(
    COUNTROWS(factLogs),
    factLogs[actionType] = "BlacklistBlocked"
)

// After-hours visits
After Hours Visits = 
CALCULATE(
    [Total Visits],
    factVisits[isAfterHours] = "After Hours"
)

// After-hours %
After Hours % = 
DIVIDE([After Hours Visits], [Total Visits])

// Very long visits (>4 jam)
Very Long Visits = 
CALCULATE(
    [Total Visits],
    factVisits[durationCategory] = "Very Long (>4 h)"
)

// Cancelled / No-Show rate
No Show Rate = 
DIVIDE(
    CALCULATE([Total Visits], factVisits[visitStatus] = "NoShow"),
    [Total Visits]
)
```

### 7.5. Operational Health Measures

```dax
// % Check-out via Kiosk (vs manual)
Kiosk CheckOut % = 
DIVIDE(
    CALCULATE([Total Visits], factVisits[isCheckOutMethod] = "Kiosk"),
    CALCULATE([Total Visits], NOT ISBLANK(factVisits[checkOutAt]))
)

// % Auto-Checkout (visitor lupa)
Auto CheckOut % = 
DIVIDE(
    CALCULATE([Total Visits], factVisits[isCheckOutMethod] = "AutoCheckOut"),
    CALCULATE([Total Visits], NOT ISBLANK(factVisits[checkOutAt]))
)

// Avg time-to-first-notification (dari check-in ke notif host terkirim)
// Butuh join ke factLogs
Avg Notification Delay (sec) = 
AVERAGEX(
    factLogs,
    DATEDIFF(RELATED(factVisits[checkInAt]), factLogs[actionAt], SECOND)
)
```

### 7.6. Dynamic Titles & Labels

```dax
// Dynamic title untuk visualization
Dynamic Page Title = 
"VisMan Overview — " & FORMAT(TODAY(), "dddd, dd MMMM yyyy", "id-ID")

// Peak hour visualization label
Peak Hour = 
VAR _peakHour = 
    CALCULATE(
        MAX(factVisits[hourCheckIn]),
        TOPN(1, VALUES(factVisits[hourCheckIn]), [Total Visits], DESC)
    )
RETURN
    FORMAT(TIME(_peakHour, 0, 0), "hh:mm") & 
    " – " & 
    FORMAT(TIME(_peakHour + 1, 0, 0), "hh:mm")
```

---

## 8. Report Pages

### 8.1. Page 1 — Overview Hari Ini

**Nama page**: `1. Overview`
**Layout**: 16:9 desktop, 1920×1080

```
┌────────────────────────────────────────────────────────────────────────┐
│  VisMan Overview — Kamis, 1 Agustus 2026                    [Refresh]  │  ← Header (dynamic title)
├────────────────────────────────────────────────────────────────────────┤
│                                                                        │
│  ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐               │
│  │  32    │ │  12    │ │  4     │ │  1h 47m│ │ 91%    │  ← 5 KPI Cards│
│  │Visitor │ │Aktif   │ │Menunggu│ │Rata2   │ │Kiosk   │               │
│  │Hari Ini│ │        │ │Approval│ │Durasi  │ │CheckOut│               │
│  └────────┘ └────────┘ └────────┘ └────────┘ └────────┘               │
│                                                                        │
│  ┌────────────────────────────────┐  ┌─────────────────────────────┐  │
│  │  Visitor per Jam (Today)        │  │  Top 5 Host Hari Ini        │  │
│  │  (Column chart)                 │  │  (Horizontal bar)           │  │
│  │  ▓▓                             │  │  Andi Wijaya ▓▓▓▓▓▓▓ 8      │  │
│  │  ▓▓ ▓▓                          │  │  Sarah W.    ▓▓▓▓▓   6      │  │
│  │  ▓▓ ▓▓ ▓▓ ▓▓ ▓▓ ▓▓ ▓▓ ▓▓ ▓▓   │  │  Budi H.     ▓▓▓▓    5      │  │
│  │  08 09 10 11 12 13 14 15 16 17  │  │  Rina M.     ▓▓▓     4      │  │
│  │                                 │  │  Tono K.     ▓▓▓     4      │  │
│  └────────────────────────────────┘  └─────────────────────────────┘  │
│                                                                        │
│  ┌────────────────────────────────────────────────────────────────┐   │
│  │  Visitor Sedang Aktif (real-time)                              │   │
│  │  ┌─────────────────────────────────────────────────────────┐   │   │
│  │  │Nama       │Perusahaan │Host        │Check-in │Durasi   │   │   │
│  │  ├───────────┼───────────┼────────────┼─────────┼─────────┤   │   │
│  │  │Budi S.    │PT Contoso │Andi Wijaya │13:45    │2h 18m 🟡│   │   │
│  │  │Sarah W.   │Freelance  │HR Team     │14:12    │1h 51m 🟢│   │   │
│  │  │Tono K.    │PT Sinar   │Budi H.     │09:30    │6h 33m 🔴│   │   │
│  │  └─────────────────────────────────────────────────────────┘   │   │
│  └────────────────────────────────────────────────────────────────┘   │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘
```

**Visuals & Formulas:**

| Visual | Type | Formula / Field |
|---|---|---|
| KPI 1 — Total Today | Card | `[Visits Today]` |
| KPI 2 — Active Now | Card | `[Active Visitors Now]` |
| KPI 3 — Pending Approval | Card | `CALCULATE([Total Visits], factVisits[approvalStatus] = "Pending")` |
| KPI 4 — Avg Duration | Card | `[Avg Duration Formatted]` |
| KPI 5 — Kiosk CheckOut % | Card | `[Kiosk CheckOut %]` (format Percentage) |
| Visitor per Hour | Clustered Column | Axis: `factVisits[hourCheckIn]`, Value: `[Visits Today]` |
| Top 5 Hosts | Horizontal Bar | Axis: `dimHost[fullName]`, Value: `[Visits Today]`, TopN=5 |
| Active Visitors Table | Table | Columns: fullName, company, host, checkInAt, duration; Filter: `visitStatus = "CheckedIn"` |

**Conditional formatting** untuk durasi di table:
- Green: ≤ 120 min
- Yellow: 121–240 min
- Red: > 240 min

### 8.2. Page 2 — Trend Historis

**Nama page**: `2. Trend`

```
┌────────────────────────────────────────────────────────────────────────┐
│  Trend Kunjungan — 12 Bulan Terakhir      [Slicer: Rentang Tanggal]   │
├────────────────────────────────────────────────────────────────────────┤
│                                                                        │
│  ┌────────────────────────────────────────────────────────────────┐   │
│  │  Trend Bulanan (Line + Area)                                   │   │
│  │  ▁▂▃▄▅▆▇█ ─────►                                                │   │
│  │  Aug Sep Oct Nov Dec Jan Feb Mar Apr May Jun Jul               │   │
│  └────────────────────────────────────────────────────────────────┘   │
│                                                                        │
│  ┌───────────────────────┐  ┌───────────────────────┐                 │
│  │  Distribusi per Hari  │  │  Distribusi per Jam   │                 │
│  │  (Heatmap: Day×Week)  │  │  (Column, 08:00-18:00)│                 │
│  └───────────────────────┘  └───────────────────────┘                 │
│                                                                        │
│  ┌────────────────────────────────────────────────────────────────┐   │
│  │  Growth Comparison — This Month vs Last Month                  │   │
│  │  ▲ +18.5%   |  Current: 342   |   Previous: 289                │   │
│  └────────────────────────────────────────────────────────────────┘   │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘
```

**Visuals:**

| Visual | Type | Formula |
|---|---|---|
| Monthly Trend | Line & Area | Axis: `dimDate[MonthYear]`, Value: `[Total Visits]` |
| Day-of-Week Heatmap | Matrix | Rows: `dimDate[DayName]`, Columns: `dimDate[WeekNum]`, Values: `[Total Visits]`, Conditional formatting = gradient |
| Hour Distribution | Column | Axis: `factVisits[hourCheckIn]`, Value: `[Total Visits]` |
| Growth Card | Multi-row Card | `[Visits Current Period]`, `[Visits Previous Period]`, `[Visits Growth %]` |

### 8.3. Page 3 — Host Analytics

**Nama page**: `3. Hosts`

Fokus: siapa host paling produktif, department mana yang paling banyak menerima tamu.

**Visuals:**

| Visual | Type | Field |
|---|---|---|
| Top 20 Hosts | Horizontal Bar (sorted) | `dimHost[fullName]` × `[Total Visits]` |
| Department Breakdown | Donut Chart | `dimHost[department]` × `[Total Visits]` |
| Host Response Time | Scatter Plot | X: `[Avg Notification Delay (sec)]`, Y: `[Total Visits]`, Bubble: `dimHost[fullName]` |
| Trend per Top Host | Line Chart (small multiples) | Line per host, Axis: `dimDate[MonthYear]` |

### 8.4. Page 4 — Company & Purpose

**Nama page**: `4. Company & Purpose`

Fokus: dari perusahaan mana visitor datang, untuk tujuan apa.

**Visuals:**

| Visual | Type | Field |
|---|---|---|
| Top 20 Companies | Treemap | `dimVisitor[company]` (size) × `[Total Visits]` |
| Purpose Breakdown | Donut | `dimPurpose[purposeLabel]` × `[Total Visits]` |
| Purpose Trend | Stacked Area | Axis: `dimDate[MonthYear]`, Legend: `visitPurpose` |
| New vs Repeat Visitors | Column (stacked) | New / Repeat by month |

### 8.5. Page 5 — Security & Compliance

**Nama page**: `5. Security`

Fokus: audit trail, blacklist attempts, after-hours, durasi ekstrem.

**Visuals:**

| Visual | Type | Field / Formula |
|---|---|---|
| Blacklist Attempts KPI | Card | `[Blacklist Attempts]` |
| After-Hours % KPI | Gauge | `[After Hours %]`, Max 100% |
| Very Long Visits (>4h) | Table with drill-through | Visit detail |
| Approval Turnaround Time | Column | Average time from `approvalStatus = Pending` → `Approved` per week |
| Failed Registration Log | Table | Filter: `factLogs[actionType] = "BlacklistBlocked"` |

### 8.6. Page 6 — Operational Health

**Nama page**: `6. Operations`

Fokus: apakah sistem berjalan lancar? Kiosk uptime, flow success rate, dsb.

**Visuals:**

| Visual | Type | Field |
|---|---|---|
| Kiosk Uptime | KPI (heartbeat) | Last heartbeat per kioskId |
| Check-Out Method Breakdown | Donut | Kiosk / Manual / AutoCheckOut % |
| Flow Success Rate | Line | Success vs Failed per hour, dari factLogs |
| Peak Hour | Card | `[Peak Hour]` |
| Avg Notification Delay | Card | `[Avg Notification Delay (sec)]` |

### 8.7. Page 7 — Mobile Layout

**Nama page**: `M. Mobile`

Optimalkan untuk portrait 375×812 (iPhone).

Layout:
```
┌────────────────┐
│  VisMan Today  │
├────────────────┤
│                │
│    32          │  ← Big KPI: Total Today
│    Visitor     │
│                │
├────────────────┤
│  12 Aktif      │
│  4 Pending     │
├────────────────┤
│                │
│  [Bar chart]   │  ← Top 5 Hosts
│                │
├────────────────┤
│                │
│  [Sparkline]   │  ← Trend 7 hari
│                │
└────────────────┘
```

Setup di **View → Mobile Layout**, drag visual dari desktop layout ke mobile canvas.

---

## 9. Row-Level Security (RLS)

### 9.1. Role Definitions

Di **Modeling → Manage Roles**, buat 4 role:

#### Role 1: **HostRole** (host hanya lihat visit ke dirinya)

```dax
[hostId] = LOOKUPVALUE(
    dimHost[hostId],
    dimHost[email], USERPRINCIPALNAME()
)
```

Terapkan pada tabel: `factVisits`.

#### Role 2: **DepartmentManagerRole** (manager lihat semua visit ke departmentnya)

```dax
// Pada dimHost:
[department] = LOOKUPVALUE(
    dimUserMapping[department],
    dimUserMapping[email], USERPRINCIPALNAME()
)
```

Butuh tabel bantu `dimUserMapping` yang berisi `email` → `department` → `role`.

#### Role 3: **SecurityOfficerRole** (lihat semua data + Security page)

```dax
// Tidak ada filter — lihat semua
TRUE()
```

#### Role 4: **ExecutiveRole** (lihat agregat saja, tanpa detail visitor personal)

Gunakan **Object-Level Security (OLS)** untuk hide kolom PII (`identityNumber`, `phone`, `email` di dimVisitor).

### 9.2. Testing RLS

1. **Modeling → Manage Roles** → klik role → **View as roles**.
2. Simulasikan `USERPRINCIPALNAME() = host1@contoso.com`.
3. Pastikan hanya visit terkait yang tampil.

### 9.3. Assign Users di Power BI Service

1. Publish report ke workspace.
2. **Dataset settings** → **Security** → assign email / AAD group ke role.

---

## 10. Refresh Strategy

### 10.1. Konfigurasi Refresh

| Type | Frequency | Rationale |
|---|---|---|
| **Scheduled Refresh** (Import) | Setiap **1 jam** (jam 06:00–20:00 WIB) | Balance freshness vs Dataverse API limits |
| **DirectQuery** (Live) | Real-time | Hanya untuk visual "Active Visitors" di Page 1 |

### 10.2. Setup Scheduled Refresh

**Power BI Service → Dataset → Settings → Scheduled refresh**:

- **Refresh frequency**: `Daily`
- **Time zone**: `(UTC+07:00) Bangkok, Hanoi, Jakarta`
- **Time**: `06:00, 07:00, ..., 20:00` (15 slot)
- **Send refresh failure notifications**: `Yes`, To: `admin@visman.local`

### 10.3. Incremental Refresh (Best Practice)

Untuk `factVisits` yang berisi >100.000 baris:

1. **Power Query** → parameters `RangeStart`, `RangeEnd` (DateTime).
2. **Filter**: `checkInAt >= RangeStart and checkInAt < RangeEnd`.
3. **Modeling** → klik `factVisits` → **Incremental refresh**:
   - Store rows in the last: **2 years**
   - Refresh rows in the last: **7 days**
   - ✅ Detect data changes: `modifiedon` column
   - ✅ Only refresh complete days

Ini mengurangi durasi refresh dari 15 menit → 1 menit.

### 10.4. Handling Refresh Failures

Buat **Power Automate flow** `VisManDashboardRefreshMonitor`:

- **Trigger**: Recurrence 30 menit
- **Action**: `Power BI` → `Refresh a dataset` (dengan retry)
- **If failed**: Post ke Teams channel `#visman-ops` + kirim email admin.

---

## 11. Publishing & Distribution

### 11.1. Publish ke Workspace

1. **File → Publish → Publish to Power BI**
2. Pilih workspace: **VisMan - Production**
3. **Replace** jika sudah ada versi sebelumnya.

### 11.2. Buat Power BI App

1. **Workspace** → **Create app**
2. **App name**: `VisMan Analytics`
3. **Logo**: upload logo VisMan
4. **Landing page**: Page 1 - Overview
5. **Navigation**: pilih 6 page + hide page mobile duplicate
6. **Permissions**: Assign ke security group `VisMan-Analytics-Viewers`

### 11.3. Sharing Best Practices

- ❌ **Jangan** share dataset atau report langsung.
- ✅ **Selalu** distribusikan via **Power BI App** untuk governance yang baik.
- ✅ Gunakan **Sensitivity Label** (`Confidential - Internal Only`).

---

## 12. Embed di Microsoft Teams

### 12.1. Sebagai Tab di Channel Teams

1. Di Teams channel (mis. `#reception-team`) → klik **+** → **Power BI**
2. Pilih workspace **VisMan - Production**
3. Pilih report **VisMan Analytics**
4. **Tab name**: `📊 VisMan Dashboard`
5. Klik **Save**.

Anggota channel bisa langsung akses dashboard tanpa keluar Teams.

### 12.2. Embed dalam Adaptive Card

Buat card ringkas dengan KPI + link ke full report:

```json
{
  "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
  "type": "AdaptiveCard",
  "version": "1.4",
  "body": [
    { "type": "TextBlock", "text": "📊 VisMan Daily Digest", "size": "Large", "weight": "Bolder" },
    { "type": "FactSet", "facts": [
        { "title": "Total Visitor:", "value": "@{visitsToday}" },
        { "title": "Aktif Sekarang:", "value": "@{activeNow}" },
        { "title": "Top Host:", "value": "@{topHost}" }
    ]}
  ],
  "actions": [
    {
      "type": "Action.OpenUrl",
      "title": "Buka Dashboard Lengkap",
      "url": "https://app.powerbi.com/groups/<workspace-id>/reports/<report-id>"
    }
  ]
}
```

Kirim card ini via Power Automate flow harian jam 08:00.

---

## 13. Alert & Subscription

### 13.1. Data-Driven Alert

Contoh: alert jika **Active Visitors Now > 20** (indikasi lobby penuh).

1. Di Power BI Service, buka dashboard tile (Card visual).
2. Klik **... → Manage alerts → + Add alert rule**
3. **Condition**: `above 20`, **Frequency**: `hourly`, **Send email**: yes.

### 13.2. Email Subscription

Untuk executive summary harian:

1. Report page → **Subscribe**
2. **Frequency**: `Daily 07:00`
3. **Recipients**: `ceo@contoso.com, cfo@contoso.com`
4. **Attachment**: `PDF`

---

## 14. Testing Checklist

### ✅ Data Model

- [ ] Semua relasi terbentuk dengan cardinality benar.
- [ ] Tidak ada circular reference.
- [ ] `dimDate` covers rentang 2 tahun ke belakang + 1 tahun ke depan.
- [ ] Sort MonthName by Month column benar.

### ✅ DAX Measures

- [ ] `[Total Visits]` match dengan `COUNT(*)` di Dataverse.
- [ ] `[Active Visitors Now]` match dengan galeri Canvas App.
- [ ] `[Avg Duration]` masuk akal (bandingkan dengan sample manual).
- [ ] Time intelligence measures (YTD, LastPeriod) hasilnya benar.

### ✅ Report Pages

- [ ] Semua 6 page desktop render dalam < 3 detik.
- [ ] Mobile layout tampil rapi di iPhone/Android.
- [ ] Slicer date range berfungsi sinkron antar page.
- [ ] Drill-through dari overview → detail visit work.
- [ ] Conditional formatting warna durasi tepat.

### ✅ RLS

- [ ] Host role → hanya lihat visit ke dirinya.
- [ ] Executive role → tidak lihat kolom PII.
- [ ] Security officer → lihat semua.
- [ ] Testing `View as roles` sukses untuk semua 4 role.

### ✅ Refresh

- [ ] Scheduled refresh sukses tanpa failure 7 hari berturut-turut.
- [ ] Incremental refresh mempersingkat waktu > 50%.
- [ ] Alert email diterima jika refresh gagal.

### ✅ Publishing

- [ ] App VisMan Analytics accessible ke semua target user.
- [ ] Teams tab render dashboard dengan benar.
- [ ] Sensitivity label ter-apply.

---

## 15. Next Steps

Setelah v0.5 live, milestone **v1.0** akan berfokus pada **stabilisasi + packaging**:

| Prioritas | Artefak | Tujuan |
|---|---|---|
| 🔴 **High** | `docs/ADMIN_GUIDE.md` | Panduan setup end-to-end untuk admin dengan screenshot |
| 🔴 **High** | `docs/USER_GUIDE.md` | Panduan penggunaan untuk resepsionis + visitor |
| 🟡 **Medium** | `docs/ARCHITECTURE.md` | Detail arsitektur teknis, security, integration |
| 🟡 **Medium** | `solutions/VisMan_Solution_v1.0.zip` | Export solution siap-import (managed) |
| 🟢 **Low** | `LICENSE` (MIT) + `.gitignore` | Housekeeping repositori |
| 🟢 **Low** | `docs/CONTRIBUTING.md` | Panduan kontribusi untuk developer |

---

<p align="center">
  <sub>📊 Bagian dari <strong>VisMan — Visitor Management System</strong> • Milestone <strong>v0.5</strong></sub><br/>
  <sub>Lihat juga: <a href="../README.md">README.md</a> • <a href="../DATABASE_SCHEMA.md">DATABASE_SCHEMA.md</a> • <a href="./CANVAS_APP_REGISTRATION.md">CANVAS_APP_REGISTRATION.md</a> • <a href="./POWER_AUTOMATE_FLOWS.md">POWER_AUTOMATE_FLOWS.md</a> • <a href="./CANVAS_APP_CHECKIN_KIOSK.md">CANVAS_APP_CHECKIN_KIOSK.md</a></sub>
</p>
