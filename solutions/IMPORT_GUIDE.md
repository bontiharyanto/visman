# 🚀 VisMan Solution Import Guide

Panduan lengkap untuk **import** solution `.zip` ke Power Platform environment (Dev / UAT / Prod).

---

## 📋 Daftar Isi

1. [Pre-Import Checklist](#pre-import-checklist)
2. [Import via Portal (Recommended untuk First-Time)](#import-via-portal)
3. [Import via `pac` CLI (untuk Automation)](#import-via-pac-cli)
4. [Post-Import Configuration](#post-import-configuration)
5. [Verify Deployment](#verify-deployment)
6. [Environment Promotion (Dev → UAT → Prod)](#environment-promotion)
7. [Rollback Strategy](#rollback-strategy)
8. [Troubleshooting](#troubleshooting)

---

## Pre-Import Checklist

### ✅ Prerequisites

| Item | Status | Notes |
|------|--------|-------|
| Environment created | ⬜ | Dataverse enabled |
| Region matches | ⬜ | Ideally Southeast Asia (Singapore) untuk regulasi ID |
| System Admin role | ⬜ | User yang import harus punya role ini |
| License available | ⬜ | Power Apps + Automate per user/app |
| Solution `.zip` ready | ⬜ | Output dari `./scripts/build.sh` |
| Azure resources provisioned | ⬜ | v1.2 dan v2.0 features |
| Connection accounts ready | ⬜ | Service account atau user connections |

### 📦 Azure Resources (untuk fitur lanjut)

| Fitur | Azure Resource | Required |
|-------|---------------|----------|
| v1.2 Face Recognition | Azure Face API (S0) | ⚠️ Opsional (fitur opt-in) |
| v1.2 Auto-Badge | Microsoft Universal Print | ⚠️ Opsional |
| v1.2 Anomaly Detection | Azure Anomaly Detector | ⚠️ Opsional |
| v2.0 Copilot Bot | Azure OpenAI (GPT-4o) | ⚠️ Opsional |
| v2.0 Voice Kiosk | Azure Speech Service | ⚠️ Opsional |
| v2.0 Mobile Push | Azure Notification Hub | ⚠️ Opsional |
| All secrets | Azure Key Vault | ✅ Recommended |

**Note**: Solution akan import tanpa Azure resources ini, tapi flow-flow terkait akan **fail runtime** kalau di-trigger. Anda bisa **disable flow** sampai resource siap.

### 🔑 Connection References

Solution package berisi 10 connection references. Sebelum import, siapkan **connections** di target environment:

1. Buka https://make.powerapps.com → **Connections** → **New connection**
2. Buat connection untuk setiap connector berikut:

| Connector | Purpose | Recommended Account |
|-----------|---------|---------------------|
| **Microsoft Dataverse** | Data storage | Service account: `visman-svc@company.com` |
| **Office 365 Outlook** | Email notifications | Service account |
| **Office 365 Users** | Query Entra ID | Service account |
| **Microsoft Teams** | Chat + Adaptive Cards | Service account |
| **Approvals** | Approval workflows | Service account |
| **Azure Blob Storage** | Photos, badges, PDFs | Storage account key |
| **HTTP** | Custom endpoints | (no auth) |
| **Azure OpenAI** (v2.0) | GPT-4o grounding | Managed Identity / API key |
| **Cognitive Services Face** (v1.2) | Face API | API key |
| **Universal Print** (v1.2) | Badge printing | Tenant admin |

**Best practice**: pakai **service account** (bukan personal account) untuk semua connection Prod supaya flow tidak break saat user leaves.

---

## Import via Portal

**Recommended untuk first-time deployment.** Punya UI wizard yang membantu map connections & env variables.

### 📥 Step-by-Step

**1. Buka Power Apps Maker Portal**
- https://make.powerapps.com
- Switch ke environment target (top-right dropdown)

**2. Solutions → Import solution**

**3. Upload File**
- Klik **Browse** → pilih `dist/VisMan_2_0_0_0.zip`
- **Next**

**4. Review Solution**
- Verify: Publisher = `Bonti Haryanto (visman)`
- Version = `2.0.0.0`
- Type = Unmanaged (Dev/UAT) atau Managed (Prod)
- **Next**

**5. Connection Setup**

Untuk setiap connection reference di solution, pilih actual connection:

| Connection Reference | Select |
|---------------------|--------|
| `visman_shareddataverse` | (Dataverse connection) |
| `visman_sharedoffice365` | (Office 365 Outlook connection) |
| `visman_sharedteams` | (Teams connection) |
| ... | ... |

Klik **Next**.

**6. Environment Variables Setup**

Fill in values sesuai environment:

| Variable | Dev | UAT | Prod |
|----------|-----|-----|------|
| `visman_TenantId` | Your tenant GUID | Same | Same |
| `visman_Environment` | Dev | UAT | Prod |
| `visman_AzureOpenAIEndpoint` | dev endpoint | uat endpoint | prod endpoint |
| ... | ... | ... | ... |

**7. Import**
- Klik **Import**
- Wait 5-10 menit (progress bar akan update)
- Watch untuk error/warning di banner

**8. Success Screen**
- ✅ Solution imported: `VisMan v2.0.0.0`
- Klik **Publish all customizations** (SANGAT PENTING)

---

## Import via `pac` CLI

**Untuk automation / CI/CD**. Faster, scriptable, reproducible.

### 🖥 Basic Import

```bash
# Authenticate to target environment (if belum)
pac auth create --url https://orgXXXXXX.crm5.dynamics.com --name visman-prod

# Import
pac solution import --path dist/VisMan_2_0_0_0.zip

# Publish
pac solution publish
```

### 🖥 Advanced Import with Config

```bash
# 1. Prepare deployment settings JSON
cat > deployment-settings.json << 'EOF'
{
    "EnvironmentVariables": [
        { "SchemaName": "visman_TenantId", "Value": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee" },
        { "SchemaName": "visman_Environment", "Value": "Prod" },
        { "SchemaName": "visman_AzureOpenAIEndpoint", "Value": "https://visman-openai-prod.openai.azure.com/" }
    ],
    "ConnectionReferences": [
        { "LogicalName": "visman_shareddataverse", "ConnectionId": "GUID-of-existing-connection" },
        { "LogicalName": "visman_sharedoffice365", "ConnectionId": "GUID-of-existing-connection" }
    ]
}
EOF

# 2. Import with settings
pac solution import \
    --path dist/VisMan_2_0_0_0.zip \
    --settings-file deployment-settings.json \
    --skip-dependency-check \
    --publish-changes \
    --activate-plugins

# 3. Verify
pac solution list
```

### 🎯 Force Overwrite (Development)

```bash
# For dev environment — overwrite existing components
pac solution import \
    --path dist/VisMan_2_0_0_0.zip \
    --force-overwrite \
    --publish-changes
```

⚠️ **NEVER use --force-overwrite di Production** — akan hilang unmanaged customizations.

---

## Post-Import Configuration

### 🔧 Step 1: Verify Solution

```bash
# Via pac
pac solution list --json | jq '.[] | select(.UniqueName == "VisMan")'

# Expected output:
# {
#   "UniqueName": "VisMan",
#   "FriendlyName": "VisMan — Visitor Management System",
#   "Version": "2.0.0.0",
#   "IsManaged": false
# }
```

### 🔧 Step 2: Configure Environment Variables

Jika ada environment variables yang perlu update setelah import:

**Via Portal**:
1. Solutions → **VisMan** → Environment variables
2. Klik variable → **Edit**
3. Update **Current Value**
4. Save

**Via API**:
```bash
# Get variable ID
VAR_ID=$(pac data list --entity environmentvariabledefinition --json | \
    jq -r '.[] | select(.schemaname == "visman_TenantId") | .environmentvariabledefinitionid')

# Update current value (create environmentvariablevalue)
pac data create --entity environmentvariablevalue \
    --data "{\"schemaname\": \"visman_TenantId\", \"value\": \"YOUR-TENANT-ID\", \"environmentvariabledefinitionid@odata.bind\": \"/environmentvariabledefinitions($VAR_ID)\"}"
```

### 🔧 Step 3: Enable Flows

Flows di-import dalam state **"Off"**. Enable manually:

**Via Portal**:
1. Power Automate → **My flows** → **Solutions** tab
2. Pilih **VisMan** solution
3. Klik setiap flow → **Turn on**

**Via CLI (batch)**:
```bash
# List flows in solution
pac flow list --environment https://orgXXXXX.crm.dynamics.com

# Enable specific flow
pac flow enable --flow FLOW_GUID
```

### 🔧 Step 4: Set Up Security Roles

1. Solutions → **VisMan** → **Security roles**
2. Assign roles ke users:

| Role | Assign to |
|------|-----------|
| `visman_role_admin` | IT admins |
| `visman_role_receptionist` | Reception staff |
| `visman_role_host` | All employees (dynamic security group) |
| `visman_role_security` | Security team |
| `visman_role_manager` | Managers/executives |

### 🔧 Step 5: Populate Master Data

Beberapa table butuh seed data agar app berfungsi:

**5.1 Hosts** (from HR / Entra ID):
```bash
# Bulk import from CSV via pac
pac data list --entity visman_host
pac data import --entity visman_host --file hosts.csv
```

**5.2 Settings**:
```bash
# Add app configuration
pac data create --entity visman_setting --data '{
    "visman_key": "EnableFaceRecognition",
    "visman_value": "1",
    "visman_datatype": 100000002
}'

pac data create --entity visman_setting --data '{
    "visman_key": "EnableAutoBadgePrint",
    "visman_value": "1",
    "visman_datatype": 100000002
}'

pac data create --entity visman_setting --data '{
    "visman_key": "EnableBotHandoff",
    "visman_value": "1",
    "visman_datatype": 100000002
}'
```

**5.3 Language Resources** (v1.1):
```bash
# Bulk import translations (ID/EN/ZH/JA/AR)
# Ref: docs/MULTI_LANGUAGE.md untuk full list
pac data import --entity visman_language_resource --file translations.csv
```

**5.4 Anomaly Rules** (v1.2):
```bash
pac data create --entity visman_anomaly_rule --data '{
    "visman_rulename": "High visitor rate after hours",
    "visman_category": 100000000,
    "visman_expression": "CountRows(Filter(visman_visits, Hour(visman_visitdate) >= 22)) > 5",
    "visman_severity": 100000003,
    "visman_evaluationfreq": 100000000,
    "visman_isactive": true
}'
```

---

## Verify Deployment

### ✅ Smoke Test Checklist

**Basic (v1.0)**:
- [ ] Buka VisMan Reception App (Canvas App)
- [ ] Register test visitor "John Test"
- [ ] Cek email notification received (F01)
- [ ] Cek Teams notification received (F01)
- [ ] Cek QR code generated di badge (F02)
- [ ] Check-out visitor
- [ ] Cek log entry di `visman_logs`

**v1.1**:
- [ ] Add entry ke blacklist
- [ ] Coba register visitor blacklisted → should be rejected
- [ ] Buka portal pre-registration URL
- [ ] Complete OTP flow
- [ ] Switch language ID → EN → ZH → verify translations

**v1.2**:
- [ ] Enroll test face
- [ ] Verify face at kiosk → auto check-in
- [ ] Trigger badge print → verify Universal Print job
- [ ] Insert test anomaly → verify alert delivered

**v2.0**:
- [ ] Open Copilot Bot di Teams → say "hi" → response
- [ ] Bot: "Saya mau pre-register tamu" → complete flow
- [ ] Voice kiosk → wake word "Hey VisMan" → response
- [ ] Native mobile app → login → push notification test

### 📊 Health Check Dashboard

Setelah import, buka [Power BI Anomaly Insights page](../docs/POWER_BI_DASHBOARD.md) untuk monitor:
- Total visitors today
- Flow success rate (24h)
- Anomaly alert count
- Bot session count (v2.0)

---

## Environment Promotion

### 🎯 Dev → UAT → Prod Flow

```
┌────────┐   Export    ┌────────┐   Export    ┌────────┐
│  Dev   │─────────────→│  UAT   │─────────────→│  Prod  │
│(Unmgd) │  Unmanaged  │(Managed│   Managed   │(Managed│
│        │             │ or Umd)│             │  ONLY) │
└────────┘             └────────┘             └────────┘
```

**Rule**:
- Dev: **Unmanaged** solution (develop directly)
- UAT: **Unmanaged** untuk validation, atau **Managed** untuk realistic test
- Prod: **Managed only** (no direct edits allowed)

### 📤 Export from Dev

```bash
# Export as Managed (for UAT/Prod)
pac solution export \
    --path dist/VisMan_2_0_0_0_managed.zip \
    --name VisMan \
    --managed \
    --async

# Export as Unmanaged (for source control)
pac solution export \
    --path dist/VisMan_2_0_0_0_unmanaged.zip \
    --name VisMan
```

### 📥 Import to UAT

```bash
pac auth select --name visman-uat
pac solution import --path dist/VisMan_2_0_0_0_managed.zip
```

### 📥 Import to Prod

```bash
pac auth select --name visman-prod
pac solution import --path dist/VisMan_2_0_0_0_managed.zip

# Prod requires additional:
# - Change window approval
# - Rollback plan documented
# - Communication to users
```

---

## Rollback Strategy

### 🔙 Emergency Rollback

Jika import bermasalah di Prod:

**Option 1: Uninstall + Reinstall Previous**
```bash
# Uninstall v2.0.0.0
pac solution delete --solution-name VisMan

# Reinstall v1.2.0.0
pac solution import --path backups/VisMan_1_2_0_0_managed.zip
```

⚠️ **DATA WILL BE PRESERVED** — hanya solution components (flows, apps, tables schema) yang di-remove. Data di Dataverse tetap ada.

**Option 2: Import Previous Version Over**
```bash
# Just import older version — will downgrade
pac solution import --path backups/VisMan_1_2_0_0_managed.zip
```

⚠️ Beberapa breaking changes (kolom di-remove) tidak bisa di-rollback via ini.

### 🎯 Backup Strategy

**Before every Prod deploy**:
```bash
# Export current Prod state
pac solution export \
    --path backups/VisMan_$(date +%Y%m%d_%H%M%S)_prod.zip \
    --name VisMan \
    --managed

# Backup data too
pac data export --entity visman_visitor --file backups/visitors.csv
pac data export --entity visman_visit --file backups/visits.csv
# ... etc
```

---

## Troubleshooting

### ❌ "Solution already exists"

```bash
# Check existing
pac solution list

# Force upgrade (unmanaged)
pac solution import --path VisMan_2_0_0_0.zip --force-overwrite

# Or delete + reinstall (managed)
pac solution delete --solution-name VisMan
pac solution import --path VisMan_2_0_0_0.zip
```

### ❌ "Missing dependency"

Solution reference component yang belum ada. Solusi:
- Import prerequisite solution dulu (misal, Office 365 dependency)
- Atau tambah `--skip-dependency-check` (**berisiko** — hanya kalau yakin)

### ❌ "Connection reference not found"

- Solution package expect connection ID yang tidak match target env
- Solusi: import via Portal untuk manual map connections

### ❌ Flow post-import errors

- Cek connection reference terpasang: Power Automate → Flow → Details
- Cek trigger source (table) exists di target env
- Cek environment variables filled with values

### ❌ Canvas App tidak jalan

- Common issue: Data source (table) tidak ada
- Solusi: import solution dengan tables dulu (jangan skip Entities/)
- Verify: buka app → Data pane → semua sources green?

### ❌ "License limit exceeded"

- Cek license: https://admin.powerplatform.microsoft.com → Billing
- Assign license ke user via Microsoft 365 Admin Center

---

## 📖 Referensi

- [Power Platform Solution ALM](https://learn.microsoft.com/power-platform/alm/overview-alm)
- [Environment Strategy](https://learn.microsoft.com/power-platform/admin/environments-overview)
- [pac solution reference](https://learn.microsoft.com/power-platform/developer/cli/reference/solution)
- [VisMan BUILD_GUIDE.md](./BUILD_GUIDE.md)
- [VisMan ADMIN_GUIDE.md](../docs/ADMIN_GUIDE.md)

---

**Last updated**: 2026-08-01  
**Version**: 2.0.0
