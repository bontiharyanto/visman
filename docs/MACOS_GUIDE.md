# 🍎 VisMan — macOS Development Guide

Panduan lengkap untuk development VisMan di **macOS** (MacBook Pro/Air, iMac, Mac Studio, Mac mini — Intel maupun Apple Silicon).

---

## 📊 Kompatibilitas macOS

| Komponen | macOS Support | Alternatif |
|----------|---------------|------------|
| **pac CLI** (Power Platform) | ✅ Cross-platform via .NET | — |
| **Node.js scripts** (Entity generator, tests, validator) | ✅ Native | — |
| **Bash scripts** (`build.sh`, `validate.sh`, `init-env.sh`) | ✅ Native | — |
| **PowerShell scripts** (`.ps1`) | ✅ Via PowerShell 7 (pwsh) | Ada versi `.sh` sebagai alternatif |
| **Power Apps Studio** | ✅ Web-based (make.powerapps.com) | — |
| **Power Automate Portal** | ✅ Web-based | — |
| **Power BI Service** | ✅ Web (app.powerbi.com) | — |
| **Power BI Desktop** | ⚠️ Windows only | Gunakan Web Studio atau VM/Parallels |
| **Copilot Studio** | ✅ Web-based | — |
| **GitHub CLI** | ✅ Via Homebrew | — |
| **VS Code / Cursor** | ✅ Native | — |
| **Native Mobile App** (v2.0 React Native) | ✅ Bahkan **lebih baik** di Mac (iOS + Android) | Xcode required untuk iOS |

**Kesimpulan**: ~95% workflow bisa dilakukan langsung di macOS. Hanya Power BI Desktop yang butuh workaround.

---

## 🛠️ Setup Awal (5 langkah)

### 1. Install Homebrew (jika belum ada)

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Setelah selesai, tambahkan ke shell profile (Apple Silicon):
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
eval "$(/opt/homebrew/bin/brew shellenv)"
```

### 2. Install Core Tools

```bash
brew install --cask dotnet-sdk     # .NET SDK 8+ (untuk pac CLI)
brew install --cask powershell      # PowerShell 7 (opsional tapi recommended)
brew install node                    # Node.js 20+
brew install gh                       # GitHub CLI
brew install jq                       # JSON processor (untuk scripts)
```

Verifikasi:

```bash
dotnet --version    # 8.x atau lebih baru
pwsh --version      # 7.x
node --version      # v20+ atau lebih baru
gh --version        # 2.x
```

### 3. Install pac CLI (Power Platform CLI)

```bash
dotnet tool install --global Microsoft.PowerApps.CLI.Tool

# Pastikan ~/.dotnet/tools ada di PATH:
echo 'export PATH="$PATH:$HOME/.dotnet/tools"' >> ~/.zshrc
source ~/.zshrc

# Verifikasi:
pac --version
pac help
```

### 4. Authenticate ke Power Platform

```bash
# Login interaktif (buka browser)
pac auth create --url https://YOUR-TENANT.crm.dynamics.com

# Verifikasi
pac auth list
pac org who
```

### 5. Clone repo VisMan (jika belum)

```bash
gh auth login       # sekali saja
gh repo clone bontiharyanto/visman
cd visman
```

---

## 🚀 Workflow Utama di macOS

### A. Regenerate Entity.xml dari schema

```bash
# Setelah edit solutions/schema/tables.json
node solutions/scripts/generators/generate-entities.js --force
```

Output:
```
✅ visman_visitor
✅ visman_host
✅ visman_visit
...
Summary: 19 created, 0 updated, 0 skipped
```

### B. Validasi Solution Source

```bash
bash solutions/scripts/validate.sh
```

Check semua struktur (Entity.xml, flows, canvas YAML, connections, dll.).

### C. Run Unit Tests

```bash
cd solutions/tests/powerfx
npm test

# Watch mode (auto-rerun on file change)
npm run test:watch

# Individual suite
npm run test:reception
npm run test:kiosk
```

**Expected**: `ℹ tests 40  ℹ pass 40  ℹ fail 0`

### D. Static-Analyze Cloud Flows

```bash
node solutions/tests/flows/validate-flows.js
```

Check JSON validity, action references, secrets scan.

### E. Build Solution ZIP

```bash
# Pastikan pac CLI sudah authenticated
pac org who

# Build:
bash solutions/scripts/build.sh

# Output:
# solutions/dist/VisMan_2.1.0.0_unmanaged.zip
```

### F. Import ke Power Platform Environment

```bash
# Import via pac CLI (di macOS!):
pac solution import \
  --path solutions/dist/VisMan_2.1.0.0_unmanaged.zip \
  --force-overwrite true \
  --publish-changes true \
  --async true \
  --max-async-wait-time 30
```

Atau upload manual via https://make.powerapps.com → Solutions → Import.

### G. Export dari Environment Kembali ke Source

Jika Anda edit di web Studio dan ingin sync balik ke Git:

```bash
# Export solution ke ZIP
pac solution export \
  --path /tmp/VisMan_export.zip \
  --name VisMan \
  --managed false

# Unpack ke source
pac solution unpack \
  --zipfile /tmp/VisMan_export.zip \
  --folder solutions/src \
  --packagetype Unmanaged \
  --allowDelete true \
  --allowWrite true

# Review diff
git diff solutions/src
```

---

## 🖥️ Development UI di Browser (macOS-friendly)

| Task | URL |
|------|-----|
| Buat/edit Canvas Apps | https://make.powerapps.com |
| Buat/edit Cloud Flows | https://make.powerautomate.com |
| Buat/edit Dataverse Tables | https://make.powerapps.com/environments/YOUR-ID/entities |
| Copilot Studio Bots | https://copilotstudio.microsoft.com |
| Power BI Service | https://app.powerbi.com |
| Power Pages Editor | https://make.powerpages.microsoft.com |
| Admin Center | https://admin.powerplatform.microsoft.com |

Semua ini **fully compatible dengan Safari, Chrome, Firefox, Edge di macOS**.

---

## 📊 Power BI di macOS

Power BI Desktop hanya untuk Windows, tapi Anda bisa:

### Opsi 1: Gunakan Power BI Service (100% web-based)

1. Buka https://app.powerbi.com
2. Upload dataset dari `solutions/powerbi/VisMan.Analytics.SemanticModel/` via **Fabric workspace**
3. Buat report langsung di browser

### Opsi 2: Edit TMDL/DAX di VS Code / Cursor

`solutions/powerbi/*.tmdl` dan `measures.dax` adalah **text files** — Anda bisa edit langsung di macOS:

- Install ekstensi VS Code: **"TMDL"** by Microsoft
- Copy paste DAX dari `measures.dax` ke Power BI Service

### Opsi 3: Windows VM (jika perlu Power BI Desktop)

- **UTM** (free, Apple Silicon) — https://mac.getutm.app
- **Parallels Desktop** (paid, best performance) — https://parallels.com
- **VMware Fusion** (free untuk personal use) — https://vmware.com

Install Windows 11 ARM → Power BI Desktop → build report.

### Opsi 4: Codespaces / Cloud VM

- **GitHub Codespaces** dengan Windows image
- **Azure Cloud PC** — Windows di browser

---

## 📱 Native Mobile Development (v2.0) — Bonus untuk Mac Users

MacBook adalah **required tool** untuk build iOS app. Anda beruntung! 🎉

### iOS Build (macOS-exclusive):

```bash
# Install Xcode dari App Store (~10 GB)
xcode-select --install

# Install Expo CLI
npm install -g expo-cli eas-cli

# (Untuk v2.1) Setup React Native project
cd solutions/mobile     # akan dibuat di v2.1
npx create-expo-app visman-mobile
cd visman-mobile

# iOS Simulator
npx expo run:ios

# Real iPhone (butuh Apple Developer account $99/yr)
eas build --platform ios --profile development
```

### Android Build (juga di Mac):

```bash
brew install --cask android-studio
# Setup Android SDK via Android Studio

# Build APK
npx expo run:android
```

---

## ⚠️ Windows-Only Workarounds

Ada beberapa fitur yang **butuh Windows** untuk full functionality:

| Feature | Reason | Workaround |
|---------|--------|------------|
| Power BI Desktop | .NET Framework legacy | Use Power BI Service (web) atau VM |
| Universal Print testing | Requires Windows print stack | Test di Windows tablet, atau cloud VM |
| `.msapp` pack/unpack (legacy CLI) | Modern `pac canvas pack/unpack` cross-platform ✅ | Sudah OK |
| Some Power Platform Build Tools tasks | Windows agents only | GitHub Actions `windows-latest` runner (free) |

---

## 🐛 Troubleshooting macOS-Specific

### "pac: command not found"

```bash
# Cek instalasi
dotnet tool list --global

# Jika terinstall tapi command tidak ada, PATH belum di-set:
echo 'export PATH="$PATH:$HOME/.dotnet/tools"' >> ~/.zshrc
source ~/.zshrc
```

### "operation not permitted" untuk script

```bash
# Beri executable permission
chmod +x solutions/scripts/*.sh
chmod +x solutions/scripts/generators/*.js
```

### Line endings warning (CRLF vs LF)

```bash
# Setup git untuk auto-convert
git config --global core.autocrlf input
```

### Apple Silicon (M1/M2/M3/M4) — pastikan native binaries

```bash
# Cek arch Node/Homebrew
node -p "process.arch"    # Should be 'arm64', bukan 'x64'
brew config | grep -i arch
```

Jika masih Rosetta, reinstall Node via Homebrew: `brew reinstall node`

### `.zprofile` vs `.zshrc` (macOS zsh default sejak Catalina)

- `~/.zprofile` — login shells (recommended untuk PATH)
- `~/.zshrc` — interactive shells (untuk aliases)

Restart Terminal setelah edit.

---

## ⚡ Quick Commands Reference

```bash
# ═══ Development Loop ═══
node solutions/scripts/generators/generate-entities.js --force  # Regenerate tables
bash solutions/scripts/validate.sh                              # Validate source
cd solutions/tests/powerfx && npm test                          # Run tests
bash solutions/scripts/build.sh                                 # Build .zip

# ═══ Power Platform ═══
pac auth create --url https://YOUR-ENV.crm.dynamics.com         # Login
pac org who                                                      # Verify auth
pac solution list                                                # List solutions
pac solution import --path <zip>                                 # Import
pac solution export --name VisMan --path /tmp/out.zip           # Export

# ═══ Git & GitHub ═══
gh pr list                                                       # List PRs
gh pr view 27                                                    # View PR
gh release list                                                  # List releases

# ═══ Utilities ═══
jq '.tables[].logicalName' solutions/schema/tables.json         # Extract table names
find solutions/src/Workflows -name "*.json" | wc -l             # Count flows
```

---

## 🎯 Recommended Setup (Sekali Setting, Selamanya)

Add to `~/.zshrc`:

```bash
# VisMan aliases
export VISMAN_HOME="$HOME/Projects/visman"
alias visman='cd $VISMAN_HOME'
alias vm-validate='cd $VISMAN_HOME && bash solutions/scripts/validate.sh'
alias vm-test='cd $VISMAN_HOME/solutions/tests/powerfx && npm test'
alias vm-build='cd $VISMAN_HOME && bash solutions/scripts/build.sh'
alias vm-gen='cd $VISMAN_HOME && node solutions/scripts/generators/generate-entities.js --force'

# pac CLI PATH (sudah otomatis oleh .NET installer, ini backup)
export PATH="$PATH:$HOME/.dotnet/tools"
```

Reload: `source ~/.zshrc`

Sekarang tinggal ketik: `visman`, lalu `vm-test`, `vm-build`, dll.

---

## 📚 References

- [pac CLI Cross-platform docs](https://learn.microsoft.com/power-platform/developer/cli/introduction)
- [Node.js Test Runner](https://nodejs.org/api/test.html)
- [Homebrew](https://brew.sh)
- [.NET SDK for macOS](https://learn.microsoft.com/dotnet/core/install/macos)
- [PowerShell on macOS](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-macos)

---

**Last updated**: 1 August 2026  
**Tested on**: macOS 26.5.2 (Apple Silicon), Node.js 24.x, Bash 3.2, Cursor IDE
