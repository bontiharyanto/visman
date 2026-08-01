# VisMan Kiosk App (`visman_KioskApp`)

**Self-service kiosk** untuk visitor check-in dengan:
- Multi-language selection (6 bahasa)
- QR code scan (pre-registered)
- Walk-in registration + email OTP
- Face verification (Azure Face API via F16)
- Universal Print badge (via F22)
- Auto-idle & attract mode

---

## 📱 Form Factor

**Portrait Tablet** (1200 × 1920) — dirancang untuk kiosk **tablet Windows 11** dengan:
- Kamera 1080p (Face API detection)
- Barcode scanner (USB atau built-in kamera)
- Universal Print printer terdaftar
- Wall-mounted atau floor stand kiosk

---

## 📂 Struktur

```
visman_KioskApp/
├── CanvasManifest.json          # Metadata: id, name, screens, connections
├── Src/
│   ├── App.pa.yaml               # OnStart + named formulas (T, IsBlacklisted, dll)
│   ├── ScreenIdle.pa.yaml        # Attract mode (touch to start)
│   ├── ScreenLanguageSelect.pa.yaml  # Pilih bahasa (6 opsi)
│   ├── ScreenCheckInChoice.pa.yaml   # QR vs Walk-in
│   ├── ScreenScanQR.pa.yaml           # [SKELETON] QR scanner
│   ├── ScreenFaceCapture.pa.yaml      # Face API verification
│   ├── ScreenWalkInForm.pa.yaml       # [SKELETON] Registration form
│   ├── ScreenOTPVerify.pa.yaml        # [SKELETON] OTP entry
│   ├── ScreenBadgePrint.pa.yaml       # Universal Print trigger
│   └── ScreenGoodbye.pa.yaml          # Thank you + auto-return
└── Assets/                       # Logos, icons, background (add here)
```

---

## 🚀 Build & Import

```bash
# 1. Pack this canvas app source into .msapp
pac canvas pack \
  --sources solutions/src/CanvasApps/visman_KioskApp \
  --msapp solutions/dist/visman_KioskApp.msapp

# 2. Build full solution (includes both apps)
bash solutions/scripts/build.sh

# 3. Import via portal atau CLI (see solutions/IMPORT_GUIDE.md)
```

---

## ✅ Screens — Status

| Screen | Status | Description |
|--------|--------|-------------|
| `ScreenIdle` | ✅ Full | Attract mode dengan tap-anywhere |
| `ScreenLanguageSelect` | ✅ Full | 6-language chooser dengan flag emoji |
| `ScreenCheckInChoice` | ✅ Full | Dua card: QR vs Walk-in |
| `ScreenScanQR` | 🟡 Skeleton | Perlu AI Builder Barcode PCF |
| `ScreenFaceCapture` | ✅ Full | Camera + F16 verify flow |
| `ScreenWalkInForm` | 🟡 Skeleton | Perlu form inputs + validation |
| `ScreenOTPVerify` | 🟡 Skeleton | Perlu 6-digit OTP input |
| `ScreenBadgePrint` | ✅ Full | F22 trigger + auto-advance |
| `ScreenGoodbye` | ✅ Full | Thank you + 5s countdown reset |

---

## 🎨 Design System

- **Primary**: `RGBA(15, 76, 129, 1)` (deep blue)
- **Success**: `RGBA(15, 165, 100, 1)` (green)
- **Danger**: `RGBA(200, 50, 50, 1)` (red)
- **Background**: `RGBA(248, 250, 252, 1)` (soft grey-blue)
- **Card radius**: `12px`, button radius: `40-50px` (pill)
- **Font**: Segoe UI, base size 20-26pt (touch-friendly)

---

## 🔌 Dependencies

**Dataverse tables** (di solution ini):
- `visman_visitor`, `visman_visit`, `visman_host`
- `visman_blacklist`, `visman_language_resource`
- `visman_email_otp`, `visman_face_enrollment`, `visman_face_match_log`
- `visman_setting`, `visman_consent`

**Cloud Flows** (di solution ini):
- **F16** `visman_FaceVerification` — Face match via Azure Face API
- **F22** `visman_UniversalPrintBadge` — Print badge via Universal Print
- **F04** `visman_SendEmailOTP` — OTP email (dipakai walk-in)

**Connection References**:
- `visman_DataverseRef`
- `visman_FaceApiRef` (via F16)
- `visman_UniversalPrintRef` (via F22)
- `visman_OutlookRef` (via F04)

---

## 🧪 Testing

```powerfx
// Simulate F16 face verify in Power Apps Test Studio
Set(gblFlowState, {VisitorId: "test-visitor-guid", Photo: SampleImage});
Navigate(ScreenFaceCapture);

// Verify Kiosk auto-return
Set(gblFlowState, Patch(gblFlowState, {BadgePrinted: true}));
Navigate(ScreenGoodbye);
// Should auto-reset within 5 seconds
```

Lihat `solutions/tests/kiosk-scenarios.md` (PR3) untuk test scenario lengkap.

---

## 📚 References

- Blueprint: [`docs/POWER_APPS_KIOSK.md`](../../../../docs/POWER_APPS_KIOSK.md)
- Face API: [`docs/FACE_RECOGNITION.md`](../../../../docs/FACE_RECOGNITION.md)
- Multi-language: [`docs/MULTI_LANGUAGE.md`](../../../../docs/MULTI_LANGUAGE.md)
- Universal Print: [`docs/UNIVERSAL_PRINT.md`](../../../../docs/UNIVERSAL_PRINT.md)
