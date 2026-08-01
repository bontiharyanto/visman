# ⚡ VisMan — Power Automate Flows Blueprint

> Dokumen ini adalah **cetak biru teknis** untuk semua **Power Automate Cloud Flows** yang menjadi tulang punggung backend VisMan. Setiap flow dijelaskan lengkap dengan **trigger, step-by-step actions, ekspresi (WDL), input/output schema, error handling**, dan **cara memanggilnya dari Canvas App**.
>
> Semua flow dirancang **modular** — bisa dipakai ulang antar screen dan mudah di-maintain.

---

## 📖 Daftar Isi

- [1. Overview 7 Flow VisMan](#1-overview-7-flow-visman)
- [2. Konvensi Penamaan & Struktur](#2-konvensi-penamaan--struktur)
- [3. Prasyarat & Connections](#3-prasyarat--connections)
- [4. Flow 1 — `VisManNotifyHost`](#4-flow-1--vismannotifyhost) 🔴 Critical
- [5. Flow 2 — `VisManGenerateVisitCode`](#5-flow-2--vismangeneratevisitcode) 🔴 Critical
- [6. Flow 3 — `VisManGenerateQR`](#6-flow-3--vismangenerateqr) 🔴 Critical
- [7. Flow 4 — `VisManApprovalVIP`](#7-flow-4--vismanapprovalvip) 🟡 High
- [8. Flow 5 — `VisManPrintBadge`](#8-flow-5--vismanprintbadge) 🟢 Medium
- [9. Flow 6 — `VisManAutoCheckOut`](#9-flow-6--vismanautocheckout) 🟢 Medium
- [10. Flow 7 — `VisManBlacklistExpiry`](#10-flow-7--vismanblacklistexpiry) 🟢 Low
- [11. Reusable Sub-Flows & Snippets](#11-reusable-sub-flows--snippets)
- [12. Error Handling & Retry Strategy](#12-error-handling--retry-strategy)
- [13. Deployment & Monitoring](#13-deployment--monitoring)
- [14. Testing Checklist](#14-testing-checklist)

---

## 1. Overview 7 Flow VisMan

| # | Flow | Trigger Type | Prioritas | Runtime Estimasi | Dipanggil Dari |
|---|---|---|---|---|---|
| 1 | **`VisManNotifyHost`** | Power Apps (V2) | 🔴 Critical | ~3–5 detik | `RegistrationScreen.btnSubmit` |
| 2 | **`VisManGenerateVisitCode`** | Power Apps (V2) | 🔴 Critical | <1 detik | `RegistrationScreen.btnSubmit` |
| 3 | **`VisManGenerateQR`** | Dataverse (When row added) | 🔴 Critical | ~2 detik | Otomatis saat `Badges` row created |
| 4 | **`VisManApprovalVIP`** | Dataverse (When row added, condition) | 🟡 High | Variable (menunggu approver) | Otomatis saat `Visits.visitType = "VIP"` |
| 5 | **`VisManPrintBadge`** | Power Apps (V2) | 🟢 Medium | ~4 detik | `SuccessScreen.btnPrint` |
| 6 | **`VisManAutoCheckOut`** | Recurrence (harian 22:00) | 🟢 Medium | ~30 detik – 2 menit | Scheduler |
| 7 | **`VisManBlacklistExpiry`** | Recurrence (harian 00:00) | 🟢 Low | <10 detik | Scheduler |

**Diagram Alur Antar Flow:**

```
                    ┌─────────────────────────┐
                    │  RegistrationScreen     │
                    │       btnSubmit         │
                    └────────────┬────────────┘
                                 │
                    ┌────────────┴────────────┐
                    │                         │
                    ▼                         ▼
        ┌──────────────────────┐  ┌──────────────────────┐
        │VisManGenerateVisit   │  │  VisManNotifyHost    │
        │       Code           │  │  (Email + Teams)     │
        └──────────┬───────────┘  └──────────────────────┘
                   │
                   ▼ (Badge row created via Patch)
        ┌──────────────────────┐         ┌──────────────────────┐
        │  VisManGenerateQR    │────────►│ VisManPrintBadge     │
        │  (auto trigger)      │         │ (on-demand)          │
        └──────────────────────┘         └──────────────────────┘

        ┌──────────────────────┐   Visit created with visitType=VIP
        │ VisManApprovalVIP    │◄──────────────────────
        │ (auto approval flow) │
        └──────────────────────┘

        ┌──────────────────────┐   Daily 22:00
        │VisManAutoCheckOut    │◄──── Scheduled
        └──────────────────────┘

        ┌──────────────────────┐   Daily 00:00
        │VisManBlacklistExpiry │◄──── Scheduled
        └──────────────────────┘
```

---

## 2. Konvensi Penamaan & Struktur

### Prefix Flow

Semua flow di solution VisMan **wajib** menggunakan prefix `VisMan` untuk memudahkan pencarian dan grouping di Power Automate portal.

| Kategori Flow | Prefix | Contoh |
|---|---|---|
| Instant / on-demand | `VisMan` + `NotifyHost`, `PrintBadge`, dsb. | `VisManNotifyHost` |
| Automated (trigger event) | `VisMan` + `Generate*`, `Approval*` | `VisManGenerateQR` |
| Scheduled (recurrence) | `VisMan` + `Auto*` / `*Expiry` | `VisManAutoCheckOut` |

### Nama Action (Step) di dalam Flow

Ubah nama default (`Get_a_row_by_ID`, `Send_an_email_(V2)`) menjadi deskriptif agar mudah dibaca di run history:

| ❌ Default | ✅ Rename Menjadi |
|---|---|
| `Get_a_row_by_ID` | `Get_Visit_Detail` |
| `Send_an_email_(V2)` | `Send_Email_To_Host` |
| `Post_message_in_a_chat_or_channel` | `Post_Teams_Card_To_Host` |
| `Compose` | `Build_HTML_Email_Body` |
| `Update_a_row` | `Update_Visit_Notification_Sent` |

### Variabel Flow

| Tipe | Prefix | Contoh |
|---|---|---|
| String | `varStr` | `varStrVisitCode` |
| Integer | `varInt` | `varIntRetryCount` |
| Boolean | `varBool` | `varBoolIsVIP` |
| Object / Array | `varObj` / `varArr` | `varObjVisitorDetail` |

---

## 3. Prasyarat & Connections

Buat / verifikasi **connections** berikut di [Power Automate → Data → Connections](https://make.powerautomate.com/connections):

| Connection | Service | Digunakan Oleh Flow | Notes |
|---|---|---|---|
| **Microsoft Dataverse** | Native | 1, 2, 3, 4, 6, 7 | Wajib. Gunakan **Service Principal** untuk production. |
| **Office 365 Outlook** | Native | 1, 4, 6 | Kirim email ke host. |
| **Microsoft Teams** | Native | 1, 4 | Post adaptive card ke host. |
| **Approvals** | Native | 4 | Kirim approval request. |
| **Universal Print** *(atau Printer HTTP)* | Native / Custom | 5 | Cetak badge. Opsional. |
| **HTTP** | Native | 3 | Panggil QR generator API. |
| **SharePoint** *(atau Azure Blob)* | Native | 3 | Simpan gambar QR. |

### Environment Variables

Buat **Environment Variables** di solution untuk config yang berubah antar environment (Dev/UAT/Prod):

| Nama | Type | Contoh Value (Dev) | Deskripsi |
|---|---|---|---|
| `evVisManQRProviderUrl` | String | `https://api.qrserver.com/v1/create-qr-code/` | Endpoint QR generator |
| `evVisManQRStorageSite` | String | `https://contoso.sharepoint.com/sites/VisMan` | Site tempat simpan QR |
| `evVisManQRStorageLibrary` | String | `Badges` | Nama document library |
| `evVisManAutoCheckOutHour` | Number | `22` | Jam auto check-out (24h) |
| `evVisManApproverEmail` | String | `admin@contoso.com` | Fallback approver VIP |
| `evVisManEnableDebugLog` | Boolean | `true` | Aktifkan trace verbose |

---

## 4. Flow 1 — `VisManNotifyHost`

🔴 **Critical** — Flow paling kritikal. Kirim notifikasi **email + Teams adaptive card** ke Host segera setelah visitor check-in.

### 4.1. Trigger

**Type**: `Power Apps (V2)`

**Input parameters** (di panel Power Apps → **+ Add an input**):

| Nama Parameter | Type | Deskripsi |
|---|---|---|
| `visitId` | Text | GUID dari record Visits |
| `badgeCode` | Text | Kode badge yang akan disematkan di email |

### 4.2. Actions (Step-by-Step)

#### **Step 1** — `Get_Visit_Detail`

- **Action**: Dataverse → `Get a row by ID`
- **Table**: `Visits`
- **Row ID**: `triggerBody()['text']` *(→ ini adalah `visitId`)*
- **Expand Query** *(untuk ambil field dari relasi)*:
  ```
  visitorId($select=fullName,email,phone,company),hostId($select=fullName,email,teamsUserId,department,officeLocation)
  ```

#### **Step 2** — `Set_Visit_Variables` (Compose)

- **Action**: Data Operation → `Compose`
- **Inputs**:
  ```json
  {
    "visitorName": "@{outputs('Get_Visit_Detail')?['body/visitorId/fullName']}",
    "visitorCompany": "@{coalesce(outputs('Get_Visit_Detail')?['body/visitorId/company'], '—')}",
    "hostName": "@{outputs('Get_Visit_Detail')?['body/hostId/fullName']}",
    "hostEmail": "@{outputs('Get_Visit_Detail')?['body/hostId/email']}",
    "hostTeamsId": "@{outputs('Get_Visit_Detail')?['body/hostId/teamsUserId']}",
    "purpose": "@{outputs('Get_Visit_Detail')?['body/visitPurpose@OData.Community.Display.V1.FormattedValue']}",
    "checkInTime": "@{formatDateTime(outputs('Get_Visit_Detail')?['body/checkInAt'], 'HH:mm')}",
    "visitCode": "@{outputs('Get_Visit_Detail')?['body/visitCode']}"
  }
  ```

#### **Step 3** — `Build_HTML_Email_Body` (Compose)

- **Action**: Data Operation → `Compose`
- **Inputs** (HTML template):
  ```html
  <div style="font-family:'Segoe UI',sans-serif;max-width:600px;">
    <div style="background:#0066CC;color:#fff;padding:16px 24px;border-radius:8px 8px 0 0;">
      <h2 style="margin:0;">👋 Tamu Anda Telah Tiba</h2>
    </div>
    <div style="padding:24px;background:#FAF9F8;border-radius:0 0 8px 8px;">
      <p>Halo <strong>@{outputs('Set_Visit_Variables')['hostName']}</strong>,</p>
      <p>Tamu Anda telah check-in dan sedang menunggu di lobby resepsionis.</p>

      <table style="width:100%;border-collapse:collapse;margin:16px 0;">
        <tr><td style="padding:8px 0;color:#605E5C;">Nama</td>
            <td><strong>@{outputs('Set_Visit_Variables')['visitorName']}</strong></td></tr>
        <tr><td style="padding:8px 0;color:#605E5C;">Perusahaan</td>
            <td>@{outputs('Set_Visit_Variables')['visitorCompany']}</td></tr>
        <tr><td style="padding:8px 0;color:#605E5C;">Tujuan</td>
            <td>@{outputs('Set_Visit_Variables')['purpose']}</td></tr>
        <tr><td style="padding:8px 0;color:#605E5C;">Check-in</td>
            <td>@{outputs('Set_Visit_Variables')['checkInTime']}</td></tr>
        <tr><td style="padding:8px 0;color:#605E5C;">Kode Visit</td>
            <td><code>@{outputs('Set_Visit_Variables')['visitCode']}</code></td></tr>
        <tr><td style="padding:8px 0;color:#605E5C;">Kode Badge</td>
            <td><code>@{triggerBody()['text_1']}</code></td></tr>
      </table>

      <p style="color:#605E5C;font-size:12px;margin-top:24px;">
        Email ini dikirim otomatis oleh VisMan — Visitor Management System.
      </p>
    </div>
  </div>
  ```

#### **Step 4** — `Send_Email_To_Host`

- **Action**: Office 365 Outlook → `Send an email (V2)`
- **To**: `@{outputs('Set_Visit_Variables')['hostEmail']}`
- **Subject**: `👋 Tamu Anda telah tiba — @{outputs('Set_Visit_Variables')['visitorName']}`
- **Body**: `@{outputs('Build_HTML_Email_Body')}`
- **Importance**: `High`
- **IsHtml**: `Yes`

#### **Step 5** — `Post_Teams_Card_To_Host` *(paralel dengan Step 4)*

- **Action**: Microsoft Teams → `Post adaptive card in a chat or channel`
- **Post as**: `Flow bot`
- **Post in**: `Chat with Flow bot`
- **Recipient**: `@{outputs('Set_Visit_Variables')['hostEmail']}`
- **Adaptive Card JSON**:
  ```json
  {
    "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
    "type": "AdaptiveCard",
    "version": "1.4",
    "body": [
      {
        "type": "Container",
        "style": "emphasis",
        "items": [
          { "type": "TextBlock", "size": "Large", "weight": "Bolder",
            "text": "👋 Tamu Anda telah tiba" }
        ]
      },
      {
        "type": "FactSet",
        "facts": [
          { "title": "Nama:",       "value": "@{outputs('Set_Visit_Variables')['visitorName']}" },
          { "title": "Perusahaan:", "value": "@{outputs('Set_Visit_Variables')['visitorCompany']}" },
          { "title": "Tujuan:",     "value": "@{outputs('Set_Visit_Variables')['purpose']}" },
          { "title": "Check-in:",   "value": "@{outputs('Set_Visit_Variables')['checkInTime']}" },
          { "title": "Kode Visit:", "value": "@{outputs('Set_Visit_Variables')['visitCode']}" }
        ]
      }
    ],
    "actions": [
      {
        "type": "Action.OpenUrl",
        "title": "Buka VisMan",
        "url": "https://apps.powerapps.com/play/e/YOUR-ENV-ID/a/YOUR-APP-ID"
      }
    ]
  }
  ```

#### **Step 6** — `Log_Notification_Sent`

- **Action**: Dataverse → `Add a new row`
- **Table**: `Logs`
- **Fields**:
  | Field | Value |
  |---|---|
  | `visitId` | `@{triggerBody()['text']}` *(lookup format: `visits(<GUID>)`)* |
  | `actionType` | `NotificationSent` |
  | `actionAt` | `@{utcNow()}` |
  | `performedByEmail` | `system@visman.local` |
  | `deviceInfo` | `PowerAutomate` |
  | `notes` | `Notification sent via Email + Teams to @{outputs('Set_Visit_Variables')['hostEmail']}` |

#### **Step 7** — `Respond_To_PowerApp_Success`

- **Action**: Power Apps → `Respond to a PowerApp or flow`
- **Outputs**:
  | Name | Type | Value |
  |---|---|---|
  | `status` | Text | `success` |
  | `hostName` | Text | `@{outputs('Set_Visit_Variables')['hostName']}` |
  | `notifiedAt` | Text | `@{utcNow()}` |

### 4.3. Cara Memanggil dari Canvas App

Di `RegistrationScreen.btnSubmit.OnSelect` (setelah `Patch(Badges, ...)`):

```powerappsfl
Set(gblNotifyResult,
    VisManNotifyHost.Run(gblNewVisit.visitId, gblNewBadge.badgeCode)
);

If(gblNotifyResult.status = "success",
    Notify("✅ Host " & gblNotifyResult.hostName & " telah dinotifikasi.", 
           NotificationType.Success, 3000),
    Notify("⚠️ Notifikasi Host gagal, cek Power Automate run history.", 
           NotificationType.Warning, 4000)
)
```

---

## 5. Flow 2 — `VisManGenerateVisitCode`

🔴 **Critical** — Generate `visitCode` yang **atomic & race-condition-safe**, format `VIS-YYYY-NNNNNN`.

### 5.1. Kenapa Perlu Flow (Bukan di Canvas App)?

Rumus `CountRows(Filter(Visits, ...)) + 1` di Canvas App **rentan race condition** — jika 2 resepsionis submit bersamaan, kedua visit bisa dapat kode yang sama. Flow ini mengatasinya dengan **single-writer pattern** melalui tabel counter terpisah.

### 5.2. Prasyarat: Tabel `VisitCodeCounter`

Buat tabel baru di Dataverse:

| Nama Kolom | Data Type | Keterangan |
|---|---|---|
| `counterId` | GUID *(PK)* | Auto. |
| `year` | Number (Integer) | Tahun, contoh: `2026`. **Alternate Key**. |
| `lastNumber` | Number (Integer) | Nomor terakhir yang digunakan. |

Seed 1 row per tahun: `{ year: 2026, lastNumber: 0 }`.

### 5.3. Trigger

**Type**: `Power Apps (V2)` — **tanpa input parameter** (tahun diambil dari `utcNow()` di dalam flow).

### 5.4. Actions

#### **Step 1** — `Get_Current_Year` (Compose)

- **Inputs**: `@{int(formatDateTime(utcNow(), 'yyyy'))}`

#### **Step 2** — `Get_Counter_Row`

- **Action**: Dataverse → `List rows`
- **Table**: `Visit Code Counters`
- **Filter**: `year eq @{outputs('Get_Current_Year')}`
- **Top Count**: `1`

#### **Step 3** — `Check_If_Counter_Exists` (Condition)

- **Condition**: `length(outputs('Get_Counter_Row')?['body/value']) is equal to 0`

##### 🟢 **Yes branch** — Create counter untuk tahun baru:

- **Action**: Dataverse → `Add a new row`
  - Table: `Visit Code Counters`
  - `year`: `@{outputs('Get_Current_Year')}`
  - `lastNumber`: `1`

##### 🔴 **No branch** — Increment counter existing:

- **Action**: Dataverse → `Update a row`
  - Table: `Visit Code Counters`
  - Row ID: `@{first(outputs('Get_Counter_Row')?['body/value'])?['counterId']}`
  - `lastNumber`: `@{add(first(outputs('Get_Counter_Row')?['body/value'])?['lastNumber'], 1)}`

#### **Step 4** — `Compute_Next_Number` (Compose)

- **Inputs**:
  ```
  @{if(
      equals(length(outputs('Get_Counter_Row')?['body/value']), 0),
      1,
      add(first(outputs('Get_Counter_Row')?['body/value'])?['lastNumber'], 1)
  )}
  ```

#### **Step 5** — `Format_VisitCode` (Compose)

- **Inputs**:
  ```
  VIS-@{outputs('Get_Current_Year')}-@{formatNumber(outputs('Compute_Next_Number'), 'D6')}
  ```

  *Note*: `formatNumber` dengan format `D6` menghasilkan padded number 6 digit (contoh: `000123`).

#### **Step 6** — `Respond_To_PowerApp`

- **Outputs**:
  | Name | Type | Value |
  |---|---|---|
  | `visitcode` | Text | `@{outputs('Format_VisitCode')}` |

### 5.5. Cara Memanggil dari Canvas App

```powerappsfl
Set(gblVisitCode, VisManGenerateVisitCode.Run().visitcode);
```

Lalu di `Patch(Visits, ...)` gunakan `gblVisitCode` sebagai nilai kolom `visitCode`.

---

## 6. Flow 3 — `VisManGenerateQR`

🔴 **Critical** — Otomatis generate QR Code saat record `Badges` baru dibuat, simpan gambarnya ke SharePoint, dan update kolom `qrCodeUrl`.

### 6.1. Trigger

**Type**: Dataverse → `When a row is added, modified or deleted`

| Setting | Value |
|---|---|
| **Change type** | `Added` |
| **Table name** | `Badges` |
| **Scope** | `Organization` |
| **Filter rows** | *(kosong — trigger untuk semua badge baru)* |

### 6.2. Actions

#### **Step 1** — `Get_Env_QR_Provider_URL`

- **Action**: Environment Variables → `Get environment variable value`
- **Variable**: `evVisManQRProviderUrl`
- Simpan hasilnya untuk step berikutnya.

#### **Step 2** — `Call_QR_Generator_API`

- **Action**: HTTP → `HTTP`
- **Method**: `GET`
- **URI**:
  ```
  @{outputs('Get_Env_QR_Provider_URL')}?size=400x400&format=png&data=@{encodeUriComponent(triggerOutputs()?['body/badgeCode'])}
  ```
- **Headers**: `Accept: image/png`

> 💡 Alternative: Gunakan **Azure Function** custom yang generate QR dengan branding VisMan (logo di tengah). Lebih aman & tanpa external dependency.

#### **Step 3** — `Create_QR_File_In_SharePoint`

- **Action**: SharePoint → `Create file`
- **Site Address**: `@{variables('varStrQRStorageSite')}` *(dari env variable)*
- **Folder Path**: `/Badges/@{formatDateTime(utcNow(), 'yyyy/MM')}`
- **File Name**: `@{triggerOutputs()?['body/badgeCode']}.png`
- **File Content**: `@{body('Call_QR_Generator_API')}`

#### **Step 4** — `Update_Badge_QR_URL`

- **Action**: Dataverse → `Update a row`
- **Table**: `Badges`
- **Row ID**: `@{triggerOutputs()?['body/badgeId']}`
- **Fields**:
  | Field | Value |
  |---|---|
  | `qrCodeUrl` | `@{body('Create_QR_File_In_SharePoint')?['{Link}']}` |

#### **Step 5** — `Log_QR_Generated`

- **Action**: Dataverse → `Add a new row`
- **Table**: `Logs`
- **Fields**:
  | Field | Value |
  |---|---|
  | `badgeId` | `@{triggerOutputs()?['body/badgeId']}` |
  | `visitId` | `@{triggerOutputs()?['body/_visitid_value']}` |
  | `actionType` | `BadgePrint` *(reuse; boleh tambah `QRGenerated` di enum)* |
  | `actionAt` | `@{utcNow()}` |
  | `notes` | `QR generated & stored: @{body('Create_QR_File_In_SharePoint')?['{Link}']}` |

### 6.3. Konfigurasi Concurrency Control

Karena trigger ini bisa jalan paralel jika banyak visitor check-in bersamaan, atur:

- **Settings** flow → **Concurrency Control**: `On`, **Degree of Parallelism**: `10`

---

## 7. Flow 4 — `VisManApprovalVIP`

🟡 **High** — Auto-triggered saat Visit baru dibuat dengan `visitType = "VIP"`. Kirim approval request ke host + admin, tunggu response, update `approvalStatus`.

### 7.1. Trigger

**Type**: Dataverse → `When a row is added, modified or deleted`

| Setting | Value |
|---|---|
| **Change type** | `Added` |
| **Table name** | `Visits` |
| **Filter rows** | `visittype eq 'VIP'` |
| **Select columns** | `visitId,visitCode,visitorId,hostId,visitPurpose,scheduledAt` |

### 7.2. Actions (Ringkasan)

1. **Get_Visit_Full_Detail** — Expand `visitorId` & `hostId`.
2. **Get_Approver_Fallback_Email** — Baca env var `evVisManApproverEmail`.
3. **Start_Approval** — `Approvals` → `Start and wait for an approval`
   - **Approval type**: `Approve/Reject - First to respond`
   - **Assigned to**: `hostId.email` + `evVisManApproverEmail`
   - **Title**: `VIP Visit Approval: @{Visit.visitCode}`
   - **Details** (markdown):
     ```markdown
     ## Permintaan Kunjungan VIP

     - **Visitor**: {visitor name} ({visitor company})
     - **Tujuan**: {visitPurpose}
     - **Jadwal**: {scheduledAt}
     - **Requested via**: VisMan Reception
     ```
4. **Switch_On_Response** — Cek `outputs('Start_Approval')?['responses'][0]?['approverResponse']`:
   - **`Approve`** → Update `Visits.approvalStatus = 'Approved'`, kirim email konfirmasi ke resepsionis
   - **`Reject`** → Update `Visits.approvalStatus = 'Rejected'` + `Visits.visitStatus = 'Cancelled'`, kirim email penolakan
5. **Log_Approval_Result** — Insert record ke `Logs`.

### 7.3. Timeout Handling

Set **Timeout** di action `Start and wait for an approval`:

- **Duration**: `PT2H` *(2 jam ISO 8601)*
- Jika timeout → cabang otomatis ke branch **"Timeout"** → set `approvalStatus = 'Rejected'` + notif ke resepsionis + admin.

---

## 8. Flow 5 — `VisManPrintBadge`

🟢 **Medium** — On-demand flow untuk cetak badge fisik via **Universal Print** atau printer HTTP.

### 8.1. Trigger

**Type**: `Power Apps (V2)`

**Input**: `badgeId` (Text)

### 8.2. Actions (Ringkasan)

1. **Get_Badge_Detail** — Ambil badge + visit + visitor (expand).
2. **Build_Print_HTML** — Compose HTML A6 dengan:
   - Logo perusahaan
   - Foto visitor (jika ada)
   - Nama visitor, perusahaan, host
   - QR Code image (dari `qrCodeUrl`)
   - Timestamp check-in
3. **Convert_HTML_To_PDF** — `OneDrive` → `Convert file (preview)` atau **Encodian** (premium connector).
4. **Send_To_Printer** — Universal Print → `Print a document` atau HTTP POST ke printer endpoint.
5. **Update_Badge_Printed_At** — `Badges.printedAt = utcNow()`.
6. **Log_BadgePrint** — Insert ke `Logs` dengan `actionType = 'BadgePrint'`.
7. **Respond_To_PowerApp** — Return `{ status: 'success', printedAt: utcNow() }`.

### 8.3. Cara Memanggil dari Canvas App

Di `SuccessScreen.btnPrint.OnSelect`:

```powerappsfl
Set(gblPrintResult, VisManPrintBadge.Run(Param.badgeData.badgeId));
If(gblPrintResult.status = "success",
    Notify("🖨 Badge sedang dicetak...", NotificationType.Information, 3000),
    Notify("⚠️ Gagal mencetak badge.", NotificationType.Error, 4000)
)
```

---

## 9. Flow 6 — `VisManAutoCheckOut`

🟢 **Medium** — Scheduled flow harian jam **22:00** yang otomatis check-out semua visitor yang lupa check-out.

### 9.1. Trigger

**Type**: Schedule → `Recurrence`

| Setting | Value |
|---|---|
| **Frequency** | `Day` |
| **Interval** | `1` |
| **Time zone** | `(UTC+07:00) Bangkok, Hanoi, Jakarta` |
| **At these hours** | `22` |
| **At these minutes** | `0` |

### 9.2. Actions

#### **Step 1** — `List_Still_Active_Visits`

- **Action**: Dataverse → `List rows`
- **Table**: `Visits`
- **Filter**: `visitstatus eq 'CheckedIn' and Microsoft.Dynamics.CRM.OnOrBefore(PropertyName='checkinat',PropertyValue='@{utcNow()}')`
- **Row count**: `5000` *(paginate jika lebih)*

#### **Step 2** — `Apply_To_Each_Visit` *(loop)*

Untuk setiap visit dalam hasil:

##### Nested Step 2a — `Update_Visit_AutoCheckOut`

- **Action**: Dataverse → `Update a row`
- **Fields**:
  | Field | Value |
  |---|---|
  | `visitStatus` | `CheckedOut` |
  | `checkOutAt` | `@{utcNow()}` |
  | `durationMinutes` | `@{div(sub(ticks(utcNow()), ticks(items('Apply_To_Each_Visit')?['checkInAt'])), 600000000)}` |
  | `visitNotes` | `@{concat(items('Apply_To_Each_Visit')?['visitNotes'], ' [AUTO-CHECKOUT via VisManAutoCheckOut]')}` |

##### Nested Step 2b — `Update_Badge_Expired`

- **Action**: Dataverse → `Update a row`
- **Table**: `Badges`
- **Row ID**: *(lookup Badge berdasarkan visitId)*
- **Fields**: `badgeStatus: Expired`

##### Nested Step 2c — `Log_AutoCheckOut`

- **Action**: Dataverse → `Add a new row` ke `Logs`
- Fields: `actionType = "ManualOverride"`, notes = `"Auto check-out by scheduler"`.

#### **Step 3** — `Send_Daily_Summary_To_Admin`

- **Action**: Office 365 Outlook → `Send an email (V2)`
- **To**: `evVisManApproverEmail`
- **Subject**: `📊 VisMan — Auto Check-out Summary @{formatDateTime(utcNow(), 'yyyy-MM-dd')}`
- **Body**: HTML dengan tabel visitor yang di-auto-checkout.

### 9.3. Concurrency

Set **degree of parallelism** untuk loop `Apply_To_Each_Visit` ke `50` untuk mempercepat proses jika banyak visitor.

---

## 10. Flow 7 — `VisManBlacklistExpiry`

🟢 **Low** — Scheduled flow harian **00:00** yang non-aktifkan entri blacklist yang sudah lewat `endAt`.

### 10.1. Trigger

**Type**: Schedule → `Recurrence`, Daily @ 00:00 (WIB).

### 10.2. Actions

#### **Step 1** — `List_Expired_Blacklist`

- **Action**: Dataverse → `List rows`
- **Table**: `Blacklist`
- **Filter**: `isactive eq true and endat ne null and Microsoft.Dynamics.CRM.OnOrBefore(PropertyName='endat',PropertyValue='@{utcNow()}')`

#### **Step 2** — `Apply_To_Each_Entry`

Untuk setiap entry:

##### Nested — `Deactivate_Blacklist_Entry`

- **Action**: Dataverse → `Update a row`
- **Fields**: `isActive: false`

##### Nested — `Also_Update_Visitor_Flag`

- **Action**: Dataverse → `Update a row` ke `Visitors`
- **Row ID**: lookup dari `visitorId`
- **Fields**: `isBlacklisted: false`

#### **Step 3** — `Notify_Admin_If_Any_Deactivated`

Kondisi: Jika `length(outputs('List_Expired_Blacklist')?['body/value']) > 0` → kirim email daftar.

---

## 11. Reusable Sub-Flows & Snippets

### 11.1. Ekspresi WDL yang Sering Dipakai

| Kegunaan | Ekspresi |
|---|---|
| Timestamp sekarang (ISO) | `utcNow()` |
| Format tanggal Indonesia | `formatDateTime(utcNow(), 'dd/MM/yyyy HH:mm', 'id-ID')` |
| Konversi ke jam WIB | `convertFromUtc(utcNow(), 'SE Asia Standard Time', 'HH:mm')` |
| Durasi menit antara 2 timestamp | `div(sub(ticks(<end>), ticks(<start>)), 600000000)` |
| Padded number (6 digit) | `formatNumber(<int>, 'D6')` |
| Coalesce (null → default) | `coalesce(<value>, '<default>')` |
| Lookup binding Dataverse | `visits(@{variables('varStrVisitGUID')})` |

### 11.2. Sub-Flow: `VisManUtils_LogAction`

Untuk menghindari duplikasi logika insert ke `Logs`, buat **child flow**:

**Trigger**: Manually trigger a flow (dari flow parent)
**Inputs**: `visitId`, `actionType`, `notes`, `performedByEmail`
**Actions**:
1. Dataverse → `Add a new row` ke `Logs` dengan input dari trigger.
2. Respond dengan `logId`.

Panggil dari flow lain via `Run a Child Flow` (butuh **solution-aware environment**).

---

## 12. Error Handling & Retry Strategy

### 12.1. Configure Retry Policy per Action

Untuk semua action **HTTP** dan **Dataverse Update**, atur:

- **Settings** → **Retry Policy**: `Exponential`
- **Count**: `4`
- **Interval**: `PT10S` (10 detik)
- **Min/Max Interval**: `PT10S` / `PT1H`

### 12.2. Try-Catch Pattern

Bungkus critical actions dengan **Scope** untuk error handling:

```
[Scope: Try]
  ├─ Step 1
  ├─ Step 2
  └─ Step 3

[Scope: Catch]  ← "Run after" set ke: has failed, is skipped, has timed out
  ├─ Compose_Error_Detail
  │   Inputs: @{result('Try')}
  ├─ Send_Email_To_Admin
  │   Subject: "🚨 VisMan Flow Failed: <FlowName>"
  │   Body: HTML dengan error detail + retry link
  └─ Log_Failure_To_Dataverse
```

### 12.3. Idempotency

Untuk flow yang bisa di-retry (mis. `VisManGenerateQR`), pastikan **idempotent**:

- Cek `qrCodeUrl` sudah terisi sebelum generate → skip jika ada.

---

## 13. Deployment & Monitoring

### 13.1. Solution Packaging

1. Buat **Unmanaged Solution** bernama `VisMan_Solution`.
2. Tambahkan semua flow di atas + tabel Dataverse + environment variables + Canvas App.
3. Export sebagai **Managed Solution** untuk deploy ke UAT/Prod.
4. Simpan file `.zip` di folder `solutions/` repositori.

### 13.2. Monitoring

**Power Automate Portal** → **Monitor** → **Cloud flow activity**:

- Filter by flow name (`VisMan*`).
- Cek failure rate; jika > 5% → investigasi.

Untuk observabilitas lebih dalam, kirim log ke **Application Insights** via HTTP action:

```
POST https://dc.services.visualstudio.com/v2/track
Body:
{
  "name": "Microsoft.ApplicationInsights.Event",
  "iKey": "<your-key>",
  "data": {
    "baseType": "EventData",
    "baseData": {
      "name": "VisManFlowExecuted",
      "properties": {
        "flowName": "VisManNotifyHost",
        "visitId": "@{triggerBody()['text']}",
        "durationMs": "..."
      }
    }
  }
}
```

### 13.3. Alert on Failure

Buat 1 flow tambahan `VisManHealthMonitor`:

- **Trigger**: Recurrence 5 menit.
- **Action**: `List cloud flow runs` → filter status = `Failed`, last 5 min.
- **If any**: Post ke Teams channel `#visman-ops` dengan detail.

---

## 14. Testing Checklist

### ✅ Flow-by-Flow

#### `VisManNotifyHost`

- [ ] Trigger dari Canvas App dengan visitId valid → email + Teams card sampai ke host.
- [ ] Trigger dengan visitId invalid → gagal graceful, error di respond.
- [ ] Host dengan `teamsUserId` kosong → email tetap terkirim, Teams gagal (acceptable).
- [ ] Log record baru masuk ke `Logs`.

#### `VisManGenerateVisitCode`

- [ ] Panggil 5x berurutan → dapat 5 kode berbeda dan berurutan.
- [ ] Panggil paralel 10x → semua kode unik (tidak ada duplikasi).
- [ ] Panggil di tahun baru → counter baru ter-create otomatis.

#### `VisManGenerateQR`

- [ ] Insert badge baru → QR ter-generate dalam < 5 detik.
- [ ] File PNG tersimpan di SharePoint dengan naming `<badgeCode>.png`.
- [ ] Kolom `qrCodeUrl` di badge ter-update.
- [ ] QR bisa di-scan dan return `badgeCode` valid.

#### `VisManApprovalVIP`

- [ ] Visit dengan `visitType = "VIP"` → approval request terkirim.
- [ ] Approve → `approvalStatus = 'Approved'`.
- [ ] Reject → `approvalStatus = 'Rejected'` + `visitStatus = 'Cancelled'`.
- [ ] Timeout 2 jam → auto-reject + notif admin.

#### `VisManPrintBadge`

- [ ] Panggil dari SuccessScreen → badge tercetak.
- [ ] `Badges.printedAt` ter-update.
- [ ] Log record baru masuk dengan `actionType = 'BadgePrint'`.

#### `VisManAutoCheckOut`

- [ ] Buat 3 visitor dummy status `CheckedIn`, tunggu jam 22:00 → semua ter-checkout.
- [ ] Email summary sampai ke admin.

#### `VisManBlacklistExpiry`

- [ ] Buat entry blacklist dengan `endAt = kemarin` → status `isActive` jadi `false` setelah jam 00:00.

### ✅ Cross-Flow

- [ ] End-to-end: Registrasi visitor VIP → visitCode generated → approval pending → host approve → badge printed → notif sent.
- [ ] Semua log tercatat dengan performedByEmail yang benar.

---

<p align="center">
  <sub>⚡ Bagian dari <strong>VisMan — Visitor Management System</strong> • Milestone <strong>v0.3</strong></sub><br/>
  <sub>Lihat juga: <a href="../README.md">README.md</a> • <a href="../DATABASE_SCHEMA.md">DATABASE_SCHEMA.md</a> • <a href="./CANVAS_APP_REGISTRATION.md">CANVAS_APP_REGISTRATION.md</a></sub>
</p>
