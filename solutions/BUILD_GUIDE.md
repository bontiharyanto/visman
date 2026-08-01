# 🏗 VisMan Solution Build Guide

Panduan lengkap untuk **build** VisMan Solution dari source code menjadi `.zip` yang siap import ke Power Platform environment.

---

## 📋 Daftar Isi

1. [Prerequisites](#prerequisites)
2. [Struktur Source Code](#struktur-source-code)
3. [First-Time Setup](#first-time-setup)
4. [Quick Start — 5 Menit ke `.zip`](#quick-start-5-menit-ke-zip)
5. [Full Build Workflow](#full-build-workflow)
6. [Membuat Dataverse Tables](#membuat-dataverse-tables)
7. [Import Solution ke Environment](#import-solution-ke-environment)
8. [Troubleshooting](#troubleshooting)
9. [CI/CD Integration](#cicd-integration)

---

## Prerequisites

### 🖥 System Requirements

| Requirement | Version | Notes |
|-------------|---------|-------|
| **OS** | macOS, Linux, Windows 10+ | Cross-platform |
| **.NET SDK** | 8.0+ | For pac CLI runtime |
| **PowerShell** | 7.0+ | For `create-tables.ps1` |
| **Node.js** | 18+ (optional) | For custom Azure Functions |
| **Git** | any | Version control |

### 🛠 Tools

**1. Power Platform CLI (pac)**
```bash
# Install via .NET tool
dotnet tool install --global Microsoft.PowerApps.CLI.Tool

# Verify
pac --version
# Expected: 1.35.x atau lebih baru

# Update jika sudah pernah install
dotnet tool update --global Microsoft.PowerApps.CLI.Tool
```

**2. PowerShell 7 (for scripts)**
```bash
# macOS via Homebrew
brew install --cask powershell

# Ubuntu
sudo snap install powershell --classic

# Windows: already included in Windows 10+, or update:
# https://github.com/PowerShell/PowerShell/releases
```

**3. jq & xmllint (optional, for validation)**
```bash
# macOS
brew install jq libxml2

# Ubuntu
sudo apt install jq libxml2-utils
```

### 🔑 Access Requirements

- ✅ **Power Platform environment** (Dev/UAT/Prod)
- ✅ **System Administrator** atau **System Customizer** role
- ✅ **Publisher** dengan prefix `visman` (auto-created saat import)
- ✅ (v2.0 opsional) Azure subscription untuk OpenAI, Face API, Speech, Anomaly Detector

---

## Struktur Source Code

```
solutions/
├── src/                              # Unpacked solution source (Git-friendly)
│   ├── Other/
│   │   ├── Solution.xml              # Solution manifest (name, version, root components)
│   │   ├── Customizations.xml        # Entity/workflow references
│   │   └── Relationships.xml         # Entity relationships (lookups)
│   ├── Entities/
│   │   ├── visman_visitor/
│   │   │   └── Entity.xml            # Full reference example
│   │   └── (other tables — created via schema/tables.json + create-tables.ps1)
│   ├── Workflows/
│   │   ├── F01_NotifyHostVisitorArrived.json   # Full template
│   │   ├── F02_GenerateQRCode.json             # Full template
│   │   ├── F05_PreRegistrationApproval.json    # Full template
│   │   └── README.md
│   ├── CanvasApps/
│   │   └── visman_ReceptionApp/
│   │       ├── CanvasManifest.json
│   │       ├── Src/
│   │       │   ├── App.pa.yaml
│   │       │   ├── ScreenWelcome.pa.yaml
│   │       │   ├── ScreenRegisterVisitor.pa.yaml
│   │       │   ├── ScreenActiveVisitors.pa.yaml
│   │       │   └── Components/cmpHeader.pa.yaml
│   │       └── README.md
│   ├── EnvironmentVariables/
│   │   └── environmentvariables.json
│   └── ConnectionReferences/
│       └── connectionreferences.json
├── schema/
│   └── tables.json                   # Source of truth: 19 tables schema
├── scripts/
│   ├── init-env.sh                   # One-shot environment setup
│   ├── validate.sh                   # Pre-flight validation
│   ├── build.sh                      # Build .zip (macOS/Linux)
│   ├── build.ps1                     # Build .zip (Windows/cross-platform)
│   └── create-tables.ps1             # Auto-create tables via Dataverse Web API
├── config/
│   └── environment.dev.template.json # Env-specific config template
├── dist/                             # (generated) Output .zip files
├── README.md
├── CHANGELOG.md
├── BUILD_GUIDE.md                    # (this file)
└── IMPORT_GUIDE.md                   # Import & deployment guide
```

---

## First-Time Setup

```bash
# 1. Clone repo (jika belum)
git clone https://github.com/bontiharyanto/visman.git
cd visman/solutions

# 2. Run one-shot setup script
./scripts/init-env.sh
```

Script akan:
1. ✅ Verify `.NET` + `pac` installed
2. ✅ Prompt untuk environment URL Anda
3. ✅ `pac auth create` untuk authenticate
4. ✅ Prompt untuk create tables (optional)

**Alternatif manual**:

```bash
# 1. Install pac CLI
dotnet tool install --global Microsoft.PowerApps.CLI.Tool

# 2. Authenticate
pac auth create --url https://orgXXXXXX.crm5.dynamics.com --name visman-dev

# 3. List profiles to verify
pac auth list
```

---

## Quick Start — 5 Menit ke `.zip`

Untuk yang sudah familiar dengan Power Platform ALM:

```bash
cd solutions

# Step 1: Validate source (30 detik)
./scripts/validate.sh

# Step 2: Build .zip (1-2 menit)
./scripts/build.sh

# Output: solutions/dist/VisMan_2_0_0_0.zip

# Step 3: Import ke environment (2-3 menit)
pac solution import --path ./dist/VisMan_2_0_0_0.zip

# Step 4: Publish customizations
pac solution publish
```

**Done!** 🎉 Buka `https://make.powerapps.com` → Solutions → **VisMan** untuk verify.

---

## Full Build Workflow

### 🚦 Step 1: Validate Source

Selalu jalankan validasi sebelum build untuk catch issue awal:

```bash
./scripts/validate.sh
```

Output contoh:
```
==========================================
VisMan Solution Source Validation
==========================================

▶ Prerequisites
✓ .NET SDK 8.0.100
✓ pac CLI installed (1.35.4)

▶ Directory Structure
✓ src/Other/ exists
✓ src/Entities/ exists
✓ src/Workflows/ exists
✓ src/CanvasApps/ exists

▶ Solution.xml Validation
✓ Solution.xml is well-formed XML
✓ UniqueName: VisMan
✓ Version: 2.0.0.0
✓ Publisher prefix: visman

▶ Entity Definitions
✓ Found 1 entity folder(s)
✓   → visman_visitor/Entity.xml
⚠ Note: 18 more tables should be created via schema/tables.json → create-tables.ps1

▶ Cloud Flows
✓ Found 3 flow definition(s)
✓   → F01_NotifyHostVisitorArrived.json (valid JSON)
✓   → F02_GenerateQRCode.json (valid JSON)
✓   → F05_PreRegistrationApproval.json (valid JSON)

▶ Canvas Apps
✓ visman_ReceptionApp/CanvasManifest.json exists
✓   → visman_ReceptionApp/Src/App.pa.yaml

==========================================
Validation Summary
==========================================
  Passed:   20
  Warnings: 2
  Failed:   0

✅ Validation passed. Ready to build.
```

### 🔨 Step 2: Build Solution

```bash
# Default unmanaged build
./scripts/build.sh

# Override version
./scripts/build.sh --version 2.0.1.0

# Build managed (for production)
./scripts/build.sh --managed --version 2.0.0.0

# Custom output directory
./scripts/build.sh --output /tmp/visman-builds
```

**PowerShell (cross-platform)**:
```powershell
./scripts/build.ps1
./scripts/build.ps1 -Version "2.0.1.0" -Managed
```

### 📦 What Happens During Build

1. **Pack Canvas Apps** — YAML → `.msapp` binary
   - `pac canvas pack --sources ./Src --msapp visman_ReceptionApp.msapp`
2. **Update version** in `Solution.xml`
3. **Zip solution package**
   - `pac solution pack --zipfile dist/VisMan_2_0_0_0.zip --folder ./src`
4. **Validation** — pac CLI verifies solution structure

**Output**:
```
dist/
└── VisMan_2_0_0_0.zip   (~ 500KB - 2MB tergantung fitur)
```

---

## Membuat Dataverse Tables

Karena hand-crafting 19 Entity.xml files sangat prone-to-error, ada 2 approach:

### 🎯 Approach A: Auto-Create via Web API (Recommended)

Script `create-tables.ps1` menggunakan Dataverse Web API untuk create tables dari `schema/tables.json`:

```powershell
# Prerequisite: authenticated via `pac auth create`
pwsh scripts/create-tables.ps1 -EnvironmentUrl "https://orgXXXXXX.crm5.dynamics.com"

# Dry run (preview without changes)
pwsh scripts/create-tables.ps1 -EnvironmentUrl "https://..." -DryRun
```

Script akan:
- Read `schema/tables.json` (19 tables)
- Untuk setiap table: POST ke `/api/data/v9.2/EntityDefinitions`
- Untuk setiap column: POST ke `/api/data/v9.2/EntityDefinitions(LogicalName='...')/Attributes`
- Untuk lookup: POST ke `/api/data/v9.2/RelationshipDefinitions`
- **Idempotent** — skip existing (HTTP 409/412)

### 🎯 Approach B: Manual via Maker Portal

1. Buka https://make.powerapps.com
2. **Tables** → **New table**
3. Reference `schema/tables.json` untuk field-by-field manual entry
4. **Ini sangat memakan waktu untuk 19 tables** — recommended hanya untuk POC

### 🎯 Approach C: Add to Existing Solution

Setelah tables ada di environment (via A atau B):
```bash
# Add tables ke VisMan solution
pac solution add-reference --path ./src --path-solution-name VisMan
```

---

## Import Solution ke Environment

Lihat [IMPORT_GUIDE.md](./IMPORT_GUIDE.md) untuk detail lengkap. Ringkas:

### 🚀 Via `pac` CLI

```bash
# Import unmanaged (dev/uat)
pac solution import --path ./dist/VisMan_2_0_0_0.zip

# Import with connection references mapping
pac solution import --path ./dist/VisMan_2_0_0_0.zip \
    --connection-references config/environment.dev.json

# Import managed (production)
pac solution import --path ./dist/VisMan_2_0_0_0_managed.zip

# Publish after import
pac solution publish
```

### 🌐 Via Portal (Manual)

1. https://make.powerapps.com → Solutions → **Import solution**
2. Upload `dist/VisMan_2_0_0_0.zip`
3. Map connection references
4. Set environment variable values
5. **Import** (proses ~5-10 menit)
6. **Publish all customizations**

---

## Troubleshooting

### ❌ "pac: command not found"

```bash
# Verify install
dotnet tool list --global

# Reinstall
dotnet tool uninstall --global Microsoft.PowerApps.CLI.Tool
dotnet tool install --global Microsoft.PowerApps.CLI.Tool

# Ensure PATH includes .NET tools
export PATH="$PATH:$HOME/.dotnet/tools"
```

### ❌ "Publisher does not exist"

- Import akan **auto-create** publisher jika prefix `visman` belum ada
- Kalau ada publisher lain dengan prefix `visman`, ubah prefix di `Solution.xml`

### ❌ "Solution component not found"

- Beberapa root components di `Solution.xml` reference schema yang belum dibuat
- Solusi: comment out root components yang belum siap, atau buat tables dulu via `create-tables.ps1`

### ❌ "Canvas App pack failed"

```bash
# Verify YAML syntax
pac canvas pack --sources ./src/CanvasApps/visman_ReceptionApp/Src --msapp /tmp/test.msapp --verbose

# Common issues:
# - Indentation (YAML strict on spaces)
# - Missing required properties in components
# - Formula errors (Power Fx syntax)
```

### ❌ "Flow import failed"

- Connection references belum di-map
- Environment variables belum di-set
- Trigger table (Dataverse) belum exists

### ❌ "Rate limit exceeded"

Dataverse Web API rate limit: 60,000 req/user/5min. Script `create-tables.ps1` sudah handle throttling, tapi kalau masih kena:

```powershell
# Retry setelah 5 menit
pwsh scripts/create-tables.ps1 -EnvironmentUrl "..."
```

---

## CI/CD Integration

### 🔄 GitHub Actions

`.github/workflows/build-solution.yml`:

```yaml
name: Build VisMan Solution

on:
  push:
    branches: [main]
    paths:
      - 'solutions/**'
  pull_request:
    paths:
      - 'solutions/**'

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Setup .NET
        uses: actions/setup-dotnet@v4
        with:
          dotnet-version: '8.0.x'
      
      - name: Install pac CLI
        run: dotnet tool install --global Microsoft.PowerApps.CLI.Tool
      
      - name: Validate
        working-directory: solutions
        run: ./scripts/validate.sh
      
      - name: Build unmanaged
        working-directory: solutions
        run: ./scripts/build.sh
      
      - name: Build managed
        working-directory: solutions
        run: ./scripts/build.sh --managed
      
      - name: Upload artifacts
        uses: actions/upload-artifact@v4
        with:
          name: visman-solution
          path: solutions/dist/*.zip
          retention-days: 30

  deploy-dev:
    if: github.ref == 'refs/heads/develop'
    needs: build
    runs-on: ubuntu-latest
    environment: dev
    steps:
      - uses: actions/download-artifact@v4
        with: 
          name: visman-solution
      
      - name: Authenticate to Dev
        uses: microsoft/powerplatform-actions/who-am-i@v1
        with:
          environment-url: ${{ vars.DEV_ENV_URL }}
          app-id: ${{ secrets.APP_ID }}
          client-secret: ${{ secrets.CLIENT_SECRET }}
          tenant-id: ${{ secrets.TENANT_ID }}
      
      - name: Import Solution
        uses: microsoft/powerplatform-actions/import-solution@v1
        with:
          environment-url: ${{ vars.DEV_ENV_URL }}
          solution-file: VisMan_2_0_0_0.zip
          force-overwrite: true
          publish-changes: true
```

### 🔄 Azure DevOps

```yaml
trigger:
  branches:
    include:
      - main
  paths:
    include:
      - solutions/*

pool:
  vmImage: 'ubuntu-latest'

steps:
  - task: PowerPlatformToolInstaller@2
  
  - script: |
      cd solutions
      ./scripts/validate.sh
      ./scripts/build.sh --managed
    displayName: 'Build VisMan Solution'
  
  - task: PowerPlatformImportSolution@2
    inputs:
      authenticationType: 'PowerPlatformSPN'
      PowerPlatformSPN: 'visman-service-connection'
      SolutionInputFile: 'solutions/dist/VisMan_2_0_0_0_managed.zip'
      PublishWorkflows: true
```

---

## 📖 Referensi

- [Power Platform ALM](https://learn.microsoft.com/power-platform/alm/)
- [pac CLI reference](https://learn.microsoft.com/power-platform/developer/cli/reference)
- [Power Platform Build Tools](https://marketplace.visualstudio.com/items?itemName=microsoft-IsvExpTools.PowerPlatform-BuildTools)
- [Canvas App pa.yaml format](https://learn.microsoft.com/power-platform/alm/devops-build-tools)

---

**Last updated**: 2026-08-01  
**Version**: 2.0.0
