# VisMan Reception App — Canvas App Source

Ini adalah **unpacked YAML source** untuk VisMan Reception App. Format sesuai dengan `pac canvas unpack` / `pack` (Power Apps CLI).

## 📁 Struktur

```
visman_ReceptionApp/
├── CanvasManifest.json                  # App metadata + data sources + connections
├── canvasapp.msapp                      # (generated) Binary msapp after pack
└── Src/
    ├── App.pa.yaml                      # App-level (OnStart, global vars, formulas)
    ├── ScreenWelcome.pa.yaml            # Landing screen with stats + quick actions
    ├── ScreenRegisterVisitor.pa.yaml    # Visitor registration form
    ├── ScreenActiveVisitors.pa.yaml     # Active visitors list with filter
    ├── ScreenCheckOut.pa.yaml           # 📝 Skeleton (create in Studio)
    ├── ScreenSettings.pa.yaml           # 📝 Skeleton
    └── Components/
        ├── cmpHeader.pa.yaml            # Reusable header component
        ├── cmpNavigationBar.pa.yaml     # 📝 Skeleton
        └── cmpVisitorCard.pa.yaml       # 📝 Skeleton
```

## 🛠 Cara Build & Import

### 1. Pack YAML jadi `.msapp`

```bash
# Install Power Platform CLI (jika belum): 
# https://learn.microsoft.com/power-platform/developer/cli/introduction

# Pack Canvas App
pac canvas pack --sources ./Src --msapp ./visman_ReceptionApp.msapp

# Verify pack success
ls -lh visman_ReceptionApp.msapp
```

### 2. Import ke Power Apps environment

**Opsi A: Via Power Apps Studio**
1. Buka https://make.powerapps.com
2. **Apps** → **Import canvas app**
3. Upload `visman_ReceptionApp.msapp`
4. Rename kalau perlu, publish

**Opsi B: Via `pac` CLI**
```bash
pac canvas import --path ./visman_ReceptionApp.msapp
```

**Opsi C: Include ke Solution package**
```bash
# Bagian dari full solution build (recommended):
cd solutions
pac solution pack --zipfile ./VisMan_2_0_0_0.zip --folder ./src
```

## 📖 Reference & Learn

- 📚 Full blueprint (screens & logic): [`../../../docs/CANVAS_APP_REGISTRATION.md`](../../../docs/CANVAS_APP_REGISTRATION.md)
- 📚 Power Fx YAML syntax: https://learn.microsoft.com/power-platform/alm/devops-build-tools
- 📚 pac CLI reference: https://learn.microsoft.com/power-platform/developer/cli/reference

## ⚠️ Notes

### Yang Fully Populated
- ✅ `App.pa.yaml` — Complete OnStart, global vars, formulas, i18n helper
- ✅ `ScreenWelcome.pa.yaml` — Full landing screen with stats & quick actions
- ✅ `ScreenRegisterVisitor.pa.yaml` — Complete registration form with blacklist check & F02 trigger
- ✅ `ScreenActiveVisitors.pa.yaml` — Full visitor list with filter, search, quick actions
- ✅ `cmpHeader.pa.yaml` — Reusable header component

### Yang Perlu Dilengkapi (di Power Apps Studio)
- 📝 `ScreenCheckOut.pa.yaml` — QR scan + manual check-out
- 📝 `ScreenSettings.pa.yaml` — Language toggle, notification prefs
- 📝 `cmpNavigationBar.pa.yaml` — Bottom nav bar
- 📝 `cmpVisitorCard.pa.yaml` — Card sub-component

**Cara termudah**: buka di Power Apps Studio, screens akan render lengkap dari YAML ini, lalu buat screen tambahan interaktif di Studio, export lagi via `pac canvas unpack`.

## 🎨 Design System

App menggunakan color scheme:
- **Primary**: `RGBA(1, 143, 172, 1)` — VisMan Teal
- **Success**: `RGBA(16, 124, 16, 1)` — Green
- **Warning**: `RGBA(252, 160, 0, 1)` — Amber
- **Danger**: `RGBA(209, 52, 56, 1)` — Red
- **Text primary**: `RGBA(50, 49, 48, 1)`
- **Text secondary**: `RGBA(96, 94, 92, 1)`
- **Background**: `RGBA(240, 242, 245, 1)`

Font: **Open Sans** (system fallback: Segoe UI)
