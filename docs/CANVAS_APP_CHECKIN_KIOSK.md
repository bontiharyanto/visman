# 📱 VisMan — Canvas App: Check-in/out Kiosk (QR Scanner)

> Dokumen ini adalah **blueprint teknis** untuk membangun **Canvas App kedua** VisMan — sebuah **kiosk self-service** yang ditempatkan di area exit / entrance untuk visitor melakukan **check-out mandiri** (atau **re-check-in** setelah keluar sebentar) hanya dengan **scan QR Code badge** mereka.
>
> Aplikasi ini berdiri sendiri (terpisah dari **`VisMan - Reception`**), berjalan dalam **mode kiosk** (locked device), dan dirancang untuk pengoperasian **touch-only** tanpa keyboard.

---

## 📖 Daftar Isi

- [1. Overview & Scope](#1-overview--scope)
- [2. Prasyarat](#2-prasyarat)
- [3. Struktur Aplikasi](#3-struktur-aplikasi)
- [4. Konvensi Penamaan (Konsisten dengan v0.2)](#4-konvensi-penamaan-konsisten-dengan-v02)
- [5. Setup Data Sources & Multi-Language](#5-setup-data-sources--multi-language)
- [6. App-Level Configuration](#6-app-level-configuration)
- [7. Screen 1 — `IdleScreen`](#7-screen-1--idlescreen)
- [8. Screen 2 — `ScannerScreen`](#8-screen-2--scannerscreen)
- [9. Screen 3 — `ConfirmationScreen`](#9-screen-3--confirmationscreen)
- [10. Screen 4 — `ThankYouScreen`](#10-screen-4--thankyouscreen)
- [11. Screen 5 — `ErrorScreen`](#11-screen-5--errorscreen)
- [12. Deployment Mode Kiosk](#12-deployment-mode-kiosk)
- [13. Reusable Power Fx Patterns](#13-reusable-power-fx-patterns)
- [14. Testing Checklist](#14-testing-checklist)
- [15. Next Steps](#15-next-steps)

---

## 1. Overview & Scope

| Aspek | Detail |
|---|---|
| **Nama Aplikasi** | `VisMan - Kiosk` |
| **Format** | **Tablet** (Portrait, 768 × 1366) — orientasi vertikal untuk kiosk berdiri |
| **Screen** | `IdleScreen`, `ScannerScreen`, `ConfirmationScreen`, `ThankYouScreen`, `ErrorScreen` |
| **Data Sources** | Dataverse tables: `Visits`, `Badges`, `Logs`, `Visitors` |
| **Target User** | Visitor (self-service, tanpa bantuan resepsionis) |
| **Bahasa UI** | Bahasa Indonesia + English (dengan toggle di `IdleScreen`) |
| **Device Target** | Tablet 10"+ berdiri di stand, kamera menghadap ke pengguna |
| **Mode** | **Kiosk Mode** (locked, single app, tidak bisa keluar aplikasi) |

### Fitur Inti

- ✅ **Scan QR Code** badge visitor via kamera device
- ✅ Deteksi otomatis: **Check-out** (jika visit aktif) atau **Re-check-in** (jika sudah checkout tapi kembali dalam window waktu)
- ✅ Konfirmasi visual dengan info visit (nama, host, durasi)
- ✅ **Signature capture** opsional untuk check-out
- ✅ **Feedback rating** (⭐ 1–5) — opsional
- ✅ **Multi-language** dengan toggle ID/EN
- ✅ **Auto-return** ke `IdleScreen` setelah 20 detik idle
- ✅ Handle QR invalid / expired dengan pesan jelas
- ✅ Emergency **"Panggil Resepsionis"** button di semua screen

---

## 2. Prasyarat

1. **Milestone v0.2 sudah live** — Canvas App `VisMan - Reception` sudah berjalan dan menghasilkan badge dengan QR code.
2. **Milestone v0.3 sudah live** — Flow `VisManGenerateQR` sudah generate QR untuk setiap badge baru.
3. Skema `Badges.badgeCode`, `Badges.badgeStatus`, `Badges.expiresAt` sesuai [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md).
4. Device tablet dengan **kamera belakang minimum 5MP** dan **auto-focus**.
5. Device sudah di-**enroll di Intune** (atau MDM lain) untuk konfigurasi kiosk mode.
6. Akun **service account** khusus untuk kiosk (mis. `kiosk-lobby@contoso.com`) dengan role Power Apps User + Dataverse read-write terbatas.

---

## 3. Struktur Aplikasi

```
VisMan - Kiosk (Tablet Canvas App, Portrait 768×1366)
│
├── App (OnStart, OnError, timer AutoReturn)
│
├── 📱 IdleScreen                ← Screen default (StartScreen)
│   ├── cntFullBg
│   ├── imgLogo
│   ├── lblWelcome
│   ├── lblInstruction
│   ├── btnStartScan            ← Big touch target
│   ├── cntLangToggle
│   └── cntFooter (Panggil Resepsionis)
│
├── 📱 ScannerScreen             ← Diakses via btnStartScan
│   ├── cntHeader
│   ├── camQRScanner            ← BarcodeReader control
│   ├── cntScanFrame            ← Overlay frame kotak putih
│   ├── lblScanInstruction
│   └── btnCancel
│
├── 📱 ConfirmationScreen        ← Setelah scan sukses
│   ├── cntHeader
│   ├── imgVisitorPhoto
│   ├── lblVisitorName
│   ├── lblVisitInfo
│   ├── lblDuration
│   ├── cntFeedbackStars (opsional)
│   ├── cntSignature (opsional, control 'Pen Input')
│   ├── btnConfirm (BIG button)
│   └── btnCancel
│
├── 📱 ThankYouScreen            ← Setelah konfirmasi sukses
│   ├── icoCheckMark (animated)
│   ├── lblThankYou
│   ├── lblAutoReturnCountdown
│   └── tmrAutoReturn
│
└── 📱 ErrorScreen               ← QR invalid / expired / not found
    ├── icoError
    ├── lblErrorTitle
    ├── lblErrorMessage
    ├── btnTryAgain
    └── btnCallReception
```

### Diagram Alur

```
                    ┌──────────────────┐
                    │   IdleScreen     │◄────────────────────┐
                    │  (tap to start)  │                     │
                    └────────┬─────────┘                     │
                             │ tap btnStartScan              │
                             ▼                               │
                    ┌──────────────────┐                     │
                    │  ScannerScreen   │                     │
                    │  (scan QR badge) │                     │
                    └────────┬─────────┘                     │
                             │                               │
              ┌──────────────┴──────────────┐               │
              │                             │               │
    QR valid  ▼                    QR invalid/expired ▼    │
    ┌──────────────────┐              ┌──────────────────┐ │
    │ConfirmationScreen│              │   ErrorScreen    │ │
    │(show visit info) │              │ (retry / call)   │ │
    └────────┬─────────┘              └────────┬─────────┘ │
             │ btnConfirm                      │ 20s idle  │
             ▼                                 └───────────┘
    ┌──────────────────┐                                    
    │  ThankYouScreen  │──── 5s auto-return ────────────────┘
    │  (checkout done) │
    └──────────────────┘
```

---

## 4. Konvensi Penamaan (Konsisten dengan v0.2)

Semua konvensi sama dengan [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md#4-konvensi-penamaan-komponen), plus tambahan kiosk-specific:

| Komponen Baru | Prefix | Contoh |
|---|---|---|
| **Barcode Reader** | `bar` | `barQRScanner` |
| **Pen Input** (signature) | `pen` | `penSignature` |
| **Rating** | `rtg` | `rtgFeedback` |
| **Timer (Auto-return)** | `tmr` | `tmrAutoReturn`, `tmrIdleWatch` |

---

## 5. Setup Data Sources & Multi-Language

### 5.1. Data Sources

Sama seperti Reception App — Add data → Dataverse → pilih:

| Table | Digunakan Untuk |
|---|---|
| `Badges` | Lookup QR yang di-scan |
| `Visits` | Update status check-out / re-check-in |
| `Logs` | Audit trail semua aksi kiosk |
| `Visitors` | Ambil nama + foto visitor untuk konfirmasi |

### 5.2. Multi-Language via Collection

Buat helper collection di `App.OnStart` untuk semua string UI. Ini mempermudah maintain terjemahan.

```powerappsfl
ClearCollect(colStrings,
    { key: "welcome",         id: "Selamat Datang di VisMan",         en: "Welcome to VisMan" },
    { key: "instruction",     id: "Sentuh untuk scan badge Anda",     en: "Tap to scan your badge" },
    { key: "startScan",       id: "🎯 Mulai Scan",                    en: "🎯 Start Scan" },
    { key: "scanTitle",       id: "Arahkan QR Code ke Kamera",        en: "Point QR Code at Camera" },
    { key: "scanHelper",      id: "Pastikan QR ada dalam kotak putih", en: "Ensure QR is inside white box" },
    { key: "cancel",          id: "Batal",                            en: "Cancel" },
    { key: "checkOut",        id: "Konfirmasi Check-Out",             en: "Confirm Check-Out" },
    { key: "reCheckIn",       id: "Konfirmasi Kembali Masuk",         en: "Confirm Re-Entry" },
    { key: "thankYou",        id: "Terima kasih atas kunjungan Anda!", en: "Thank you for your visit!" },
    { key: "errorTitle",      id: "Ups! Ada Kendala",                 en: "Oops! Something's wrong" },
    { key: "errorNotFound",   id: "Badge tidak dikenali. Coba scan ulang.", en: "Badge not recognized. Please try again." },
    { key: "errorExpired",    id: "Badge sudah kadaluarsa. Hubungi resepsionis.", en: "Badge has expired. Please contact reception." },
    { key: "errorRevoked",    id: "Badge telah dicabut. Hubungi resepsionis.",   en: "Badge revoked. Please contact reception." },
    { key: "callReception",   id: "📞 Panggil Resepsionis",           en: "📞 Call Reception" },
    { key: "tryAgain",        id: "🔄 Coba Lagi",                     en: "🔄 Try Again" },
    { key: "signaturePrompt", id: "Tanda tangan di sini (opsional)",  en: "Sign here (optional)" },
    { key: "feedbackPrompt",  id: "Bagaimana kunjungan Anda?",        en: "How was your visit?" },
    { key: "autoReturn",      id: "Kembali dalam {n} detik...",       en: "Returning in {n} seconds..." }
);
```

**Helper function** untuk ambil teks berdasarkan bahasa aktif — buat sebagai **Named Formula** di **App.Formulas**:

```powerappsfl
T(key) = LookUp(colStrings, key = key).(If(gblLang = "en-US", en, id))
```

Cara pakai: di `Label.Text` → `T("welcome")`

> 💡 **Named Formulas** butuh preview feature aktif di **Settings → Upcoming features → Named formulas**. Alternatif: pakai `With()` inline atau custom component.

---

## 6. App-Level Configuration

### 6.1. `App.OnStart`

```powerappsfl
// === IDENTITAS DEVICE ===
Set(gblKioskId, "Kiosk-Lobby-01");
Set(gblKioskLocation, "Main Lobby - Exit");
Set(gblCurrentUser, User());
Set(gblAppVersion, "0.4.0");

// === BAHASA & DESIGN TOKENS ===
Set(gblLang, "id-ID");

Set(gblColorPrimary,   RGBA(0, 102, 204, 1));
Set(gblColorSuccess,   RGBA(16, 124, 16, 1));
Set(gblColorDanger,    RGBA(209, 52, 56, 1));
Set(gblColorWarning,   RGBA(247, 99, 12, 1));
Set(gblColorNeutral,   RGBA(96, 94, 92, 1));
Set(gblColorBgDark,    RGBA(32, 31, 30, 1));      // Kiosk bg (dark theme)
Set(gblColorBgWhite,   RGBA(255, 255, 255, 1));

// === LOAD STRINGS UI ===
ClearCollect(colStrings, /* ... lihat section 5.2 ... */ );

// === RE-CHECK-IN WINDOW (menit) ===
// Jika visitor sudah check-out < 30 menit lalu → tawarkan re-check-in
Set(gblReCheckInWindowMin, 30);

// === AUTO-RETURN CONFIG ===
Set(gblIdleTimeoutSec, 20);   // detik sebelum kembali ke IdleScreen
Set(gblThankYouShowSec, 5);   // detik menampilkan ThankYouScreen

// === NAVIGATE AWAL ===
Navigate(IdleScreen, ScreenTransition.None);
```

### 6.2. `App.OnError`

```powerappsfl
Trace("KioskAppError", TraceSeverity.Error,
    { error: FirstError.Message, source: FirstError.Source, kiosk: gblKioskId }
);
Navigate(ErrorScreen, ScreenTransition.Fade,
    { errorType: "unexpected", errorDetail: FirstError.Message }
);
```

---

## 7. Screen 1 — `IdleScreen`

Screen "attract mode" yang menampilkan branding dan mengundang visitor untuk tap.

### 7.1. Layout Design

```
┌──────────────────────────────────────┐  ← Full-screen portrait 768×1366
│                                      │
│              [ID / EN]               │  ← cntLangToggle (top-right)
│                                      │
│                                      │
│         ┌─────────────────┐          │
│         │                 │          │
│         │   🏢 [Logo]     │          │  ← imgLogo (200×200)
│         │                 │          │
│         └─────────────────┘          │
│                                      │
│      Selamat Datang di VisMan        │  ← lblWelcome (large heading)
│                                      │
│      Sentuh untuk scan badge Anda    │  ← lblInstruction
│                                      │
│                                      │
│      ┌──────────────────────┐        │
│      │                      │        │
│      │   🎯 Mulai Scan      │        │  ← btnStartScan (BIG, primary)
│      │                      │        │
│      └──────────────────────┘        │
│                                      │
│                                      │
│      [📞 Panggil Resepsionis]        │  ← btnCallReception
│                                      │
│      Kiosk: Lobby-01  |  v0.4.0      │  ← cntFooter (tiny label)
│                                      │
└──────────────────────────────────────┘
```

### 7.2. Konfigurasi Komponen

| Komponen | Property | Formula |
|---|---|---|
| `cntFullBg` | `Fill` | `gblColorBgDark` |
| `imgLogo` | `Image` | `'visman-logo-white'` *(upload sebagai media)* |
| `lblWelcome` | `Text` | `T("welcome")` |
| `lblWelcome` | `Color` | `gblColorBgWhite` |
| `lblWelcome` | `Size` | `48` |
| `lblWelcome` | `FontWeight` | `FontWeight.Bold` |
| `lblInstruction` | `Text` | `T("instruction")` |
| `lblInstruction` | `Color` | `RGBA(255, 255, 255, 0.7)` |
| `btnStartScan` | `Text` | `T("startScan")` |
| `btnStartScan` | `Size` | `32` |
| `btnStartScan` | `Height` | `120` |
| `btnStartScan` | `Width` | `500` |
| `btnStartScan` | `Fill` | `gblColorPrimary` |
| `btnStartScan` | `OnSelect` | `Navigate(ScannerScreen, ScreenTransition.CoverUp)` |
| `btnCallReception` | `OnSelect` | `Notify(T("callReception"), NotificationType.Information, 5000)` |
| `cntLangToggle.btnLang` | `Text` | `If(gblLang = "id-ID", "🇮🇩 ID / 🇬🇧 EN", "🇬🇧 EN / 🇮🇩 ID")` |
| `cntLangToggle.btnLang` | `OnSelect` | `Set(gblLang, If(gblLang = "id-ID", "en-US", "id-ID"))` |

### 7.3. Animasi Pulse pada `btnStartScan` (opsional)

Untuk menarik perhatian, tambahkan pulse animation di `btnStartScan.Fill`:

```powerappsfl
ColorFade(gblColorPrimary, 
    Sin(Mod(Value(Text(Now(), "ss")), 10) * (Pi()/5)) * 0.15
)
```

> Butuh timer `tmrPulse` (Duration: 100, Repeat: true) untuk memicu re-render.

---

## 8. Screen 2 — `ScannerScreen`

Screen dengan kamera aktif untuk scan QR badge.

### 8.1. Layout Design

```
┌──────────────────────────────────────┐
│   ← Batal            Scan Badge      │  ← cntHeader
├──────────────────────────────────────┤
│                                      │
│      Arahkan QR Code ke Kamera       │  ← lblScanInstruction
│                                      │
│                                      │
│      ┌─────────────────────┐         │
│      │                     │         │
│      │                     │         │
│      │   [camQRScanner]    │         │  ← Camera view
│      │                     │         │
│      │   ┌─────────────┐   │         │  ← cntScanFrame (overlay)
│      │   │             │   │         │
│      │   │  QR frame   │   │         │
│      │   │             │   │         │
│      │   └─────────────┘   │         │
│      │                     │         │
│      │                     │         │
│      └─────────────────────┘         │
│                                      │
│                                      │
│  Pastikan QR ada dalam kotak putih   │  ← lblScanHelper
│                                      │
│      [ Batal ]                       │  ← btnCancel
│                                      │
└──────────────────────────────────────┘
```

### 8.2. Konfigurasi `barQRScanner` (BarcodeReader Control)

Power Apps menyediakan control **BarcodeReader** modern (bukan Camera lama). Insert → Media → **Barcode reader**.

| Property | Formula |
|---|---|
| `BarcodeType` | `BarcodeType.QRCode` |
| `Scanner` | `Scanner.Rear` |
| `ShowScannerControls` | `true` |
| `Duration` | `0` *(instant scan, tidak butuh tap)* |
| `OnScan` | *(lihat 8.3 di bawah)* |
| `Width` | `Parent.Width * 0.9` |
| `Height` | `Parent.Height * 0.6` |

### 8.3. Power Fx — `barQRScanner.OnScan` (Logika Utama)

Rumus ini mengeksekusi 4 hal saat QR berhasil di-scan:

1. Ambil `badgeCode` dari hasil scan.
2. Lookup badge di Dataverse + validasi status.
3. Lookup visit terkait.
4. Navigate ke `ConfirmationScreen` atau `ErrorScreen`.

```powerappsfl
// === STEP 1: Ambil hasil scan ===
Set(gblScannedCode, First(barQRScanner.Barcodes).Value);

// === STEP 2: Lookup badge ===
Set(gblScannedBadge,
    LookUp(Badges, badgeCode = gblScannedCode)
);

// === STEP 3: Validasi keberadaan ===
If(IsBlank(gblScannedBadge),
    Navigate(ErrorScreen, ScreenTransition.Fade,
        { errorType: "notFound", errorDetail: gblScannedCode }
    );
    Exit()
);

// === STEP 4: Validasi status badge ===
If(gblScannedBadge.badgeStatus = "Revoked",
    Navigate(ErrorScreen, ScreenTransition.Fade,
        { errorType: "revoked", errorDetail: gblScannedBadge.revokedReason }
    );
    Exit()
);

If(gblScannedBadge.expiresAt < Now(),
    Navigate(ErrorScreen, ScreenTransition.Fade,
        { errorType: "expired", errorDetail: Text(gblScannedBadge.expiresAt) }
    );
    Exit()
);

// === STEP 5: Lookup visit terkait ===
Set(gblScannedVisit,
    LookUp(Visits, visitId = gblScannedBadge.visitId.visitId)
);

If(IsBlank(gblScannedVisit),
    Navigate(ErrorScreen, ScreenTransition.Fade,
        { errorType: "notFound", errorDetail: "Visit record hilang" }
    );
    Exit()
);

// === STEP 6: Tentukan action mode ===
// - Jika visitStatus = CheckedIn → Check-out mode
// - Jika visitStatus = CheckedOut dan < 30 menit lalu → Re-check-in mode
// - Selain itu → Error (visit sudah selesai)
Set(gblActionMode,
    Switch(true,
        gblScannedVisit.visitStatus = "CheckedIn",
            "CheckOut",
        gblScannedVisit.visitStatus = "CheckedOut" And 
        DateDiff(gblScannedVisit.checkOutAt, Now(), TimeUnit.Minutes) <= gblReCheckInWindowMin,
            "ReCheckIn",
        "AlreadyDone"
    )
);

If(gblActionMode = "AlreadyDone",
    Navigate(ErrorScreen, ScreenTransition.Fade,
        { errorType: "alreadyDone", errorDetail: "Visit ini sudah selesai" }
    );
    Exit()
);

// === STEP 7: Navigate ke konfirmasi ===
Navigate(ConfirmationScreen, ScreenTransition.CoverLeft);
```

### 8.4. Auto-Return jika Tidak Ada Scan (Idle)

Tambahkan `tmrIdleWatch`:

| Property | Formula |
|---|---|
| `Duration` | `30000` *(30 detik)* |
| `Repeat` | `false` |
| `AutoStart` | `true` |
| `OnTimerEnd` | `Navigate(IdleScreen, ScreenTransition.CoverDown)` |

### 8.5. Tombol Cancel

`btnCancel.OnSelect`:

```powerappsfl
Reset(tmrIdleWatch);
Navigate(IdleScreen, ScreenTransition.CoverDown)
```

---

## 9. Screen 3 — `ConfirmationScreen`

Screen konfirmasi yang menampilkan info visit + tombol besar untuk konfirmasi aksi.

### 9.1. Layout Design (Check-Out mode)

```
┌──────────────────────────────────────┐
│  ← Batal          Konfirmasi         │  ← cntHeader
├──────────────────────────────────────┤
│                                      │
│         ┌─────────────┐              │
│         │             │              │
│         │   [Foto]    │              │  ← imgVisitorPhoto (circular)
│         │             │              │
│         └─────────────┘              │
│                                      │
│         Budi Santoso                 │  ← lblVisitorName
│         @ PT Contoso                 │  ← lblVisitorCompany
│                                      │
│       ────────────────────           │
│                                      │
│    🎯 Meeting dengan Andi Wijaya     │  ← lblVisitInfo
│    🏢 IT Department                  │
│                                      │
│    ⏱  Check-in: 13:45                │
│    ⏳  Durasi: 2 jam 18 menit        │  ← lblDuration (color-coded)
│                                      │
│    ⭐⭐⭐⭐⭐                          │  ← rtgFeedback (opsional)
│    Bagaimana kunjungan Anda?         │
│                                      │
│    ┌─────────────────────────┐       │
│    │                         │       │
│    │   [penSignature]        │       │  ← cntSignature (opsional)
│    │                         │       │
│    └─────────────────────────┘       │
│                                      │
│    ┌──────────────────────────┐      │
│    │                          │      │
│    │  ✅ Konfirmasi Check-Out │      │  ← btnConfirm (BIG)
│    │                          │      │
│    └──────────────────────────┘      │
│                                      │
│    [ Batal ]                         │
│                                      │
└──────────────────────────────────────┘
```

### 9.2. Konfigurasi Komponen

| Komponen | Property | Formula |
|---|---|---|
| `imgVisitorPhoto` | `Image` | `Coalesce(gblScannedVisit.visitorId.photoUrl, 'default-avatar')` |
| `imgVisitorPhoto` | `Width` | `200` |
| `imgVisitorPhoto` | `Height` | `200` |
| `imgVisitorPhoto` | `RadiusTopLeft/Right/Bottom/Left` | `100` *(circular)* |
| `lblVisitorName` | `Text` | `gblScannedVisit.visitorId.fullName` |
| `lblVisitorCompany` | `Text` | `"@ " & Coalesce(gblScannedVisit.visitorId.company, "—")` |
| `lblVisitInfo` | `Text` | `"🎯 " & gblScannedVisit.visitPurpose & Char(10) & "   dengan " & gblScannedVisit.hostId.fullName & Char(10) & "🏢 " & gblScannedVisit.hostId.department` |
| `lblCheckInTime` | `Text` | `"⏱ Check-in: " & Text(gblScannedVisit.checkInAt, "hh:mm")` |
| `lblDuration` | `Text` | `"⏳ Durasi: " & Text(DateDiff(gblScannedVisit.checkInAt, Now(), TimeUnit.Hours)) & " jam " & Text(Mod(DateDiff(gblScannedVisit.checkInAt, Now(), TimeUnit.Minutes), 60)) & " menit"` |
| `rtgFeedback` | `Max` | `5` |
| `rtgFeedback` | `Default` | `0` |
| `btnConfirm` | `Text` | `If(gblActionMode = "CheckOut", T("checkOut"), T("reCheckIn"))` |
| `btnConfirm` | `Fill` | `If(gblActionMode = "CheckOut", gblColorSuccess, gblColorPrimary)` |
| `btnConfirm` | `Height` | `140` |
| `btnConfirm` | `Size` | `28` |
| `btnCancel` | `OnSelect` | `Navigate(IdleScreen, ScreenTransition.CoverDown)` |

### 9.3. Power Fx — `btnConfirm.OnSelect` (Logika Utama)

```powerappsfl
UpdateContext({ locIsProcessing: true });

// === Cabang berdasarkan mode ===
Switch(gblActionMode,

    // ─── CHECK-OUT ───
    "CheckOut",
        Patch(Visits, gblScannedVisit, {
            checkOutAt:      Now(),
            durationMinutes: DateDiff(gblScannedVisit.checkInAt, Now(), TimeUnit.Minutes),
            visitStatus:     "CheckedOut",
            visitNotes:      Concatenate(
                Coalesce(gblScannedVisit.visitNotes, ""),
                If(rtgFeedback.Value > 0, 
                    " [Rating: " & rtgFeedback.Value & "/5]", 
                    "")
            )
        });
        Patch(Badges, gblScannedBadge, { badgeStatus: "Used" });
        Patch(Logs, Defaults(Logs), {
            badgeId:          gblScannedBadge,
            visitId:          gblScannedVisit,
            actionType:       "CheckOut",
            actionAt:         Now(),
            performedByEmail: "kiosk@visman.local",
            deviceInfo:       gblKioskId,
            notes:            "Self check-out via kiosk" & 
                              If(rtgFeedback.Value > 0, " | Rating: " & rtgFeedback.Value, "")
        }),

    // ─── RE-CHECK-IN ───
    "ReCheckIn",
        Patch(Visits, gblScannedVisit, {
            checkOutAt:      Blank(),
            durationMinutes: 0,
            visitStatus:     "CheckedIn"
        });
        Patch(Badges, gblScannedBadge, { badgeStatus: "Active" });
        Patch(Logs, Defaults(Logs), {
            badgeId:          gblScannedBadge,
            visitId:          gblScannedVisit,
            actionType:       "CheckIn",
            actionAt:         Now(),
            performedByEmail: "kiosk@visman.local",
            deviceInfo:       gblKioskId,
            notes:            "Re-entry via kiosk (within " & gblReCheckInWindowMin & " min window)"
        })
);

UpdateContext({ locIsProcessing: false });
Navigate(ThankYouScreen, ScreenTransition.Fade)
```

### 9.4. `btnConfirm.DisplayMode`

```powerappsfl
If(locIsProcessing, DisplayMode.Disabled, DisplayMode.Edit)
```

---

## 10. Screen 4 — `ThankYouScreen`

Screen konfirmasi sukses dengan auto-return.

### 10.1. Layout & Konfigurasi

```
┌──────────────────────────────────────┐
│                                      │
│                                      │
│              ┌─────┐                 │
│              │  ✅  │                │  ← icoCheckMark (animated)
│              └─────┘                 │
│                                      │
│                                      │
│      Terima kasih atas               │  ← lblThankYou
│      kunjungan Anda!                 │
│                                      │
│                                      │
│   Kembali dalam 4 detik...           │  ← lblAutoReturnCountdown
│                                      │
└──────────────────────────────────────┘
```

| Komponen | Property | Formula |
|---|---|---|
| `icoCheckMark` | `Icon` | `Icon.CheckBadge` |
| `icoCheckMark` | `Color` | `gblColorSuccess` |
| `icoCheckMark` | `Width/Height` | `240` |
| `lblThankYou` | `Text` | `T("thankYou")` |
| `lblThankYou` | `Size` | `44` |
| `lblAutoReturnCountdown` | `Text` | `Substitute(T("autoReturn"), "{n}", Text(gblThankYouShowSec - (tmrAutoReturn.Value / 1000)))` |
| `tmrAutoReturn` | `Duration` | `gblThankYouShowSec * 1000` |
| `tmrAutoReturn` | `Start` | `true` |
| `tmrAutoReturn` | `Repeat` | `false` |
| `tmrAutoReturn` | `AutoStart` | `true` |
| `tmrAutoReturn` | `OnTimerEnd` | `Navigate(IdleScreen, ScreenTransition.CoverDown)` |

### 10.2. Animasi Icon Check (opsional)

`icoCheckMark.Rotation`:

```powerappsfl
Sin(tmrAutoReturn.Value / 200) * 10
```

Menghasilkan efek wiggle ringan agar terasa "hidup".

---

## 11. Screen 5 — `ErrorScreen`

### 11.1. Layout & Formula

```
┌──────────────────────────────────────┐
│                                      │
│              ┌─────┐                 │
│              │  ⚠  │                 │  ← icoError
│              └─────┘                 │
│                                      │
│      Ups! Ada Kendala                │  ← lblErrorTitle
│                                      │
│      Badge tidak dikenali.           │  ← lblErrorMessage
│      Coba scan ulang.                │
│                                      │
│      ┌────────────────┐              │
│      │ 🔄 Coba Lagi   │              │  ← btnTryAgain
│      └────────────────┘              │
│                                      │
│      ┌────────────────────────┐      │
│      │ 📞 Panggil Resepsionis │      │  ← btnCallReception
│      └────────────────────────┘      │
│                                      │
└──────────────────────────────────────┘
```

| Komponen | Property | Formula |
|---|---|---|
| `icoError` | `Icon` | `Icon.Warning` |
| `icoError` | `Color` | `gblColorDanger` |
| `lblErrorTitle` | `Text` | `T("errorTitle")` |
| `lblErrorMessage` | `Text` | `Switch(Param.errorType, "notFound", T("errorNotFound"), "expired", T("errorExpired"), "revoked", T("errorRevoked"), "alreadyDone", T("errorAlreadyDone"), "Terjadi kesalahan tak dikenal.")` |
| `btnTryAgain` | `OnSelect` | `Navigate(ScannerScreen, ScreenTransition.CoverUp)` |
| `btnCallReception` | `OnSelect` | *(Trigger flow yang kirim Teams alert ke resepsionis)* — `VisManCallReception.Run(gblKioskId, Param.errorType).Run()` |

### 11.2. Log Error ke Dataverse

Di `ErrorScreen.OnVisible`:

```powerappsfl
Patch(Logs, Defaults(Logs), {
    actionType:       "ManualOverride",
    actionAt:         Now(),
    performedByEmail: "kiosk@visman.local",
    deviceInfo:       gblKioskId,
    notes:            "Kiosk error: " & Param.errorType & " | Detail: " & Coalesce(Param.errorDetail, "-")
})
```

---

## 12. Deployment Mode Kiosk

### 12.1. Setup Kiosk Mode di Android Tablet

1. **Intune / MDM** → **Devices** → **Configuration profiles** → **Create profile**
2. Platform: **Android Enterprise** → Profile type: **Device restrictions → Dedicated device**
3. **Kiosk mode**: `Single app`
4. **App**: pilih **Power Apps** (upload APK yang di-configure untuk auto-open app `VisMan - Kiosk`)
5. **Assign** ke device group `VisMan-Kiosks`

### 12.2. Setup Kiosk Mode di iPad

1. **Apple Configurator** → **Guided Access** mode
2. Aktifkan **Passcode** untuk keluar mode kiosk
3. Set **Auto-lock**: Never (di device settings)
4. Set **Airplane mode**: Off, WiFi always on

### 12.3. Setup Kiosk Mode di Windows Tablet (Surface)

1. **Settings** → **Accounts** → **Family & other users** → **Set up a kiosk**
2. Pilih akun `kiosk-lobby@contoso.com`
3. Pilih app: **Power Apps** dengan deep link `https://apps.powerapps.com/play/e/<envid>/a/<appid>`

### 12.4. Konfigurasi Auto-Launch

Buat **shortcut** yang otomatis buka app saat device menyala:

```
ms-launch://apps.powerapps.com/play/e/{envid}/a/{appid}
```

### 12.5. Monitoring Kiosk Uptime

Gunakan `App.OnStart` untuk kirim heartbeat ke Dataverse tiap boot:

```powerappsfl
Patch(Logs, Defaults(Logs), {
    actionType:       "ManualOverride",
    actionAt:         Now(),
    performedByEmail: "kiosk@visman.local",
    deviceInfo:       gblKioskId,
    notes:            "Kiosk boot / app start | Version: " & gblAppVersion
})
```

Lalu buat **Power BI dashboard** yang tampilkan last-seen timestamp per kiosk.

---

## 13. Reusable Power Fx Patterns

### 13.1. Debounce Scan (Cegah Double-Scan)

Tanpa debounce, `BarcodeReader` bisa trigger `OnScan` 2–3x untuk 1 QR fisik. Solusi:

```powerappsfl
// Di App.OnStart
Set(gblLastScanTime, DateTime(2000,1,1,0,0,0));

// Di barQRScanner.OnScan (paling atas)
If(DateDiff(gblLastScanTime, Now(), TimeUnit.Milliseconds) < 2000,
    // Skip — masih dalam debounce window
    Exit()
);
Set(gblLastScanTime, Now());
// ... lanjut logika scan
```

### 13.2. Handle QR yang Bukan dari VisMan

Jika visitor iseng scan QR lain (mis. WiFi QR), badge lookup akan gagal. Rumus di 8.3 sudah handle via cabang `errorType: "notFound"`.

Tambahan opsional — validasi format `badgeCode` (prefix `BDG-`):

```powerappsfl
If(!StartsWith(gblScannedCode, "BDG-"),
    Navigate(ErrorScreen, ScreenTransition.Fade,
        { errorType: "invalidFormat", errorDetail: "QR ini bukan badge VisMan" }
    );
    Exit()
)
```

### 13.3. Panggil Resepsionis (Flow Trigger)

Buat flow `VisManCallReception` yang:

- Trigger: Power Apps V2
- Input: `kioskId`, `reason`
- Action: Post ke Teams channel `#reception-alerts` dengan mention @resepsionis.

Panggil dari kiosk:

```powerappsfl
VisManCallReception.Run(gblKioskId, "Visitor butuh bantuan check-out")
```

### 13.4. Fallback Manual Input (jika kamera rusak)

Tambahkan hidden button "Manual Input" di `ScannerScreen` (tap 5x pada logo untuk buka):

```powerappsfl
// Di lblScanInstruction.OnSelect
UpdateContext({ locTapCount: locTapCount + 1 });
If(locTapCount >= 5,
    UpdateContext({ locShowManualInput: true, locTapCount: 0 })
)
```

Lalu tampilkan TextInput untuk input `badgeCode` manual.

---

## 14. Testing Checklist

### ✅ Idle & Navigation

- [ ] `IdleScreen` load dalam < 2 detik.
- [ ] Tap `btnStartScan` navigasi ke `ScannerScreen` dengan animasi smooth.
- [ ] Language toggle berfungsi (semua label berubah bahasa).
- [ ] Auto-return dari `ScannerScreen` ke `IdleScreen` setelah 30 detik idle.

### ✅ QR Scanning

- [ ] Scan QR badge valid → langsung ke `ConfirmationScreen` dengan info benar.
- [ ] Scan QR badge expired → `ErrorScreen` dengan pesan "Badge kadaluarsa".
- [ ] Scan QR badge revoked → `ErrorScreen` dengan pesan "Badge dicabut".
- [ ] Scan QR non-VisMan (mis. WiFi QR) → `ErrorScreen` dengan "Badge tidak dikenali".
- [ ] Debounce cegah double-scan.
- [ ] Kamera fokus otomatis pada QR.

### ✅ Check-Out Flow

- [ ] Konfirmasi check-out untuk visit `CheckedIn` → status jadi `CheckedOut`.
- [ ] `durationMinutes` terisi benar.
- [ ] Badge status → `Used`.
- [ ] Log record baru masuk dengan `actionType: CheckOut` + `deviceInfo: kioskId`.
- [ ] Rating (jika diisi) tersimpan di `visitNotes`.
- [ ] Signature (jika ada) tersimpan.

### ✅ Re-Check-In Flow

- [ ] Visitor check-out lalu scan lagi < 30 menit → tawarkan Re-Entry.
- [ ] Konfirmasi Re-Entry → visitStatus jadi `CheckedIn`, badge `Active`.
- [ ] Scan visitor yang sudah checkout > 30 menit → error "Visit sudah selesai".

### ✅ Thank You & Auto-Return

- [ ] `ThankYouScreen` tampil dengan animasi.
- [ ] Countdown terlihat.
- [ ] Auto-return ke `IdleScreen` setelah 5 detik.

### ✅ Error Handling

- [ ] Network intermittent → app tidak crash, retry berhasil.
- [ ] Dataverse down → error screen tampil dengan info yang jelas.
- [ ] Kamera tidak available → fallback ke manual input.

### ✅ Kiosk Mode

- [ ] Device locked pada single app (tidak bisa swipe ke home screen).
- [ ] Auto-launch saat device boot.
- [ ] Auto-restart app setelah 24 jam idle (via scheduled task).

---

## 15. Next Steps

Setelah v0.4 live, prioritas berikutnya:

| Prioritas | Dokumen / Artefak | Tujuan |
|---|---|---|
| 🔴 **High** | `docs/POWER_BI_DASHBOARD.md` | Dashboard visitor real-time + statistik historis |
| 🟡 **Medium** | `docs/ADMIN_GUIDE.md` | Panduan setup untuk admin (step-by-step + screenshot) |
| 🟡 **Medium** | `docs/USER_GUIDE.md` | Panduan penggunaan untuk resepsionis & visitor |
| 🟢 **Low** | `solutions/VisMan_Solution_v0.4.zip` | Export solution siap-import |
| 🟢 **Low** | `docs/ARCHITECTURE.md` | Detail arsitektur teknis, security, integration |

---

<p align="center">
  <sub>📱 Bagian dari <strong>VisMan — Visitor Management System</strong> • Milestone <strong>v0.4</strong></sub><br/>
  <sub>Lihat juga: <a href="../README.md">README.md</a> • <a href="../DATABASE_SCHEMA.md">DATABASE_SCHEMA.md</a> • <a href="./CANVAS_APP_REGISTRATION.md">CANVAS_APP_REGISTRATION.md</a> • <a href="./POWER_AUTOMATE_FLOWS.md">POWER_AUTOMATE_FLOWS.md</a></sub>
</p>
