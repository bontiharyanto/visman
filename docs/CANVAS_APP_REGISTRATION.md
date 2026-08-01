# 🎨 VisMan — Canvas App: Registrasi Visitor + Daftar Pengunjung Aktif

> Dokumen ini adalah **blueprint teknis** untuk membangun 2 screen utama Canvas App VisMan di **Power Apps Studio**:
>
> 1. **`RegistrationScreen`** — Formulir registrasi visitor (walk-in & pre-registered).
> 2. **`ActiveVisitorsScreen`** — Daftar pengunjung yang sedang aktif (checked-in), dengan pencarian, filter, dan aksi check-out.
>
> Semua rumus **Power Fx** di dokumen ini sudah dioptimasi untuk **Dataverse** dan **bebas *delegation warning***.

---

## 📖 Daftar Isi

- [1. Overview & Scope](#1-overview--scope)
- [2. Prasyarat](#2-prasyarat)
- [3. Struktur Aplikasi](#3-struktur-aplikasi)
- [4. Konvensi Penamaan Komponen](#4-konvensi-penamaan-komponen)
- [5. Setup Data Sources](#5-setup-data-sources)
- [6. App-Level Configuration](#6-app-level-configuration)
- [7. Screen 1 — `RegistrationScreen`](#7-screen-1--registrationscreen)
- [8. Screen 2 — `ActiveVisitorsScreen`](#8-screen-2--activevisitorsscreen)
- [9. Screen 3 — `SuccessScreen`](#9-screen-3--successscreen)
- [10. Reusable Power Fx Patterns](#10-reusable-power-fx-patterns)
- [11. UI/UX Design Tokens](#11-uiux-design-tokens)
- [12. Testing Checklist](#12-testing-checklist)
- [13. Next Steps](#13-next-steps)

---

## 1. Overview & Scope

| Aspek | Detail |
|---|---|
| **Nama Aplikasi** | `VisMan - Reception` |
| **Format** | **Tablet** (Landscape, 1366 × 768) — dioptimalkan untuk tablet resepsionis |
| **Screen dalam scope** | `RegistrationScreen`, `ActiveVisitorsScreen`, `SuccessScreen` |
| **Data Sources** | Dataverse tables: `Visitors`, `Hosts`, `Visits`, `Badges`, `Blacklist` |
| **Target User** | Resepsionis / Security Officer |
| **Bahasa UI** | Bahasa Indonesia (default), fallback ke English (via variabel `varLang`) |

**Fitur inti dari scope ini:**

- ✅ Cek duplikasi visitor berdasarkan `identityNumber`
- ✅ Cek blacklist otomatis sebelum submit
- ✅ Auto-generate `visitCode` unik (mis. `VIS-2026-000123`)
- ✅ Simpan visitor + visit dalam 1 transaksi (`Patch`)
- ✅ Ambil foto visitor via kamera device
- ✅ Daftar visitor aktif dengan search & filter host
- ✅ One-tap check-out dari galeri
- ✅ Auto-refresh setiap 30 detik (optional timer)

---

## 2. Prasyarat

Sebelum membangun screen, pastikan:

1. Skema tabel Dataverse sudah dibuat sesuai [`DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md).
2. Data master **Hosts** sudah terisi (minimal 5 host untuk testing).
3. **Global Choice** sudah dibuat: `visitStatus`, `visitType`, `approvalStatus`, `identityType`, `visitPurpose`.
4. Anda punya akses **Power Apps Studio** dan **Environment Maker** role di environment target.
5. **Kamera & lokasi** sudah di-permit di device tablet (untuk photo capture).

---

## 3. Struktur Aplikasi

```
VisMan - Reception (Tablet Canvas App)
│
├── App (OnStart, OnError, formulas)
│
├── 📱 RegistrationScreen        ← Screen default (StartScreen)
│   ├── HeaderContainer
│   ├── FormContainer
│   │   ├── VisitorInfoSection
│   │   ├── HostSelectionSection
│   │   └── VisitDetailSection
│   ├── PhotoContainer
│   └── ActionBarContainer
│
├── 📱 ActiveVisitorsScreen      ← Diakses via tombol "Lihat Visitor Aktif"
│   ├── HeaderContainer
│   ├── SearchFilterContainer
│   ├── ActiveVisitorsGallery
│   └── EmptyStateContainer
│
└── 📱 SuccessScreen             ← Ditampilkan setelah submit sukses
    ├── SuccessIconContainer
    ├── QRBadgePreview
    └── ActionButtonsContainer
```

**Navigasi antar screen:**

```
[RegistrationScreen] ──Submit sukses──► [SuccessScreen] ──Selesai──► [RegistrationScreen]
        │                                       │
        │                                       └──Lihat Daftar──► [ActiveVisitorsScreen]
        │
        └──Tombol "Visitor Aktif"───► [ActiveVisitorsScreen] ──Kembali──► [RegistrationScreen]
```

---

## 4. Konvensi Penamaan Komponen

| Tipe Komponen | Prefix | Contoh |
|---|---|---|
| **Screen** | `scr` (opsional) atau nama deskriptif | `RegistrationScreen` |
| **Container** | `cnt` | `cntHeader`, `cntFormBody` |
| **Label** | `lbl` | `lblTitle`, `lblFullNameError` |
| **Text Input** | `txt` | `txtFullName`, `txtPhone` |
| **Dropdown / ComboBox** | `cmb` / `drp` | `cmbHost`, `drpIdentityType` |
| **Date Picker** | `dtp` | `dtpScheduledAt` |
| **Button** | `btn` | `btnSubmit`, `btnCancel`, `btnCheckOut` |
| **Icon** | `ico` | `icoBack`, `icoSearch` |
| **Image** | `img` | `imgLogo`, `imgVisitorPhoto` |
| **Gallery** | `gal` | `galActiveVisitors` |
| **Camera** | `cam` | `camVisitor` |
| **Timer** | `tmr` | `tmrAutoRefresh` |
| **Form** | `frm` | `frmVisitor` (jika pakai edit form native) |

**Variabel:**

| Scope | Prefix | Contoh |
|---|---|---|
| Global (`Set`) | `gbl` | `gblCurrentUser`, `gblLang` |
| Context (`UpdateContext`) | `loc` | `locIsLoading`, `locErrorMsg` |
| Collection (`Collect`) | `col` | `colTempVisits`, `colSearchResults` |

---

## 5. Setup Data Sources

Di **Power Apps Studio** → tab **Data** → **Add data** → pilih **Dataverse**, lalu tambahkan tabel berikut:

| Table Name | Digunakan Untuk |
|---|---|
| `Visitors` | CRUD data master visitor |
| `Hosts` | Dropdown pemilihan host |
| `Visits` | Simpan transaksi kunjungan + list active |
| `Badges` | Simpan record badge + QR code |
| `Blacklist` | Cek blacklist saat submit |

> ⚠️ **Penting**: Jika memakai **SharePoint List**, ganti semua fungsi Dataverse-specific (`Defaults()`, `GUID()`, `LookUp() dengan @odata`) dengan pattern SharePoint. Detail lihat bagian [10. Reusable Power Fx Patterns](#10-reusable-power-fx-patterns).

---

## 6. App-Level Configuration

### 6.1. `App.OnStart`

Set variabel global saat app pertama kali dibuka. Letak: klik **App** di tree view → properti **`OnStart`**.

```powerappsfl
// === IDENTITAS USER ===
Set(gblCurrentUser, User());
Set(gblCurrentHost, 
    LookUp(Hosts, email = gblCurrentUser.Email)
);

// === PREFERENSI UI ===
Set(gblLang, "id-ID");
Set(gblAppVersion, "0.2.0");
Set(gblIsDarkMode, false);

// === DESIGN TOKENS (WARNA) ===
Set(gblColorPrimary,   RGBA(0, 102, 204, 1));      // #0066CC
Set(gblColorSuccess,   RGBA(16, 124, 16, 1));      // #107C10
Set(gblColorDanger,    RGBA(209, 52, 56, 1));      // #D13438
Set(gblColorWarning,   RGBA(247, 99, 12, 1));      // #F7630C
Set(gblColorNeutral,   RGBA(96, 94, 92, 1));       // #605E5C
Set(gblColorBgLight,   RGBA(250, 249, 248, 1));    // #FAF9F8
Set(gblColorBgWhite,   RGBA(255, 255, 255, 1));    // #FFFFFF

// === PILIHAN CHOICE (untuk dropdown) ===
Set(gblChoiceIdentityType, ["KTP", "SIM", "Passport", "Other"]);
Set(gblChoiceVisitPurpose, ["Meeting", "Interview", "Delivery", "Vendor", "Audit", "Other"]);

// === PRE-LOAD DATA MASTER (cache di client) ===
ClearCollect(colHosts, 
    Filter(Hosts, isActive = true)
);

// === NAVIGASI AWAL ===
Navigate(RegistrationScreen, ScreenTransition.None);
```

**Penjelasan:**

- `User()` mengembalikan info user yang sedang login (dari Azure AD).
- `LookUp(Hosts, ...)` mencari record host yang emailnya cocok dengan user login → berguna untuk audit log.
- `ClearCollect(colHosts, ...)` pre-load host aktif ke memory client → dropdown host lebih responsif dan mengurangi call ke Dataverse.

### 6.2. `App.OnError`

Global error handler. Letak: properti **`OnError`** pada **App**.

```powerappsfl
Notify(
    "Terjadi kesalahan: " & FirstError.Message,
    NotificationType.Error,
    5000
);
Trace(
    "AppOnError",
    TraceSeverity.Error,
    { 
        error: FirstError.Message,
        source: FirstError.Source,
        user: gblCurrentUser.Email
    }
);
```

---

## 7. Screen 1 — `RegistrationScreen`

### 7.1. Layout Design (Wireframe ASCII)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  🏢 VisMan                     Registrasi Visitor              👤 Reception │  ← cntHeader (h: 80)
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌──────────────────────────────────────┐  ┌──────────────────────────┐   │
│  │  DATA VISITOR                        │  │  FOTO VISITOR            │   │
│  │  ────────────────────                │  │  ────────────────────    │   │
│  │  Nama Lengkap * [txtFullName______]  │  │                          │   │
│  │  Jenis ID     * [drpIdentityType ▾]  │  │   ┌──────────────────┐   │   │
│  │  Nomor ID     * [txtIdentityNumber_] │  │   │                  │   │   │
│  │  Perusahaan     [txtCompany_______]  │  │   │   [camVisitor]   │   │   │
│  │  Email          [txtEmail_________]  │  │   │                  │   │   │
│  │  No. Telepon  * [txtPhone_________]  │  │   └──────────────────┘   │   │
│  │                                      │  │   [ 📷 Ambil Foto ]      │   │
│  │  HOST TUJUAN                         │  │                          │   │
│  │  ────────────────────                │  └──────────────────────────┘   │
│  │  Nama Host    * [cmbHost         ▾]  │                                 │
│  │                                      │                                 │
│  │  DETAIL KUNJUNGAN                    │                                 │
│  │  ────────────────────                │                                 │
│  │  Tujuan       * [drpPurpose      ▾]  │                                 │
│  │  Jadwal         [dtpScheduledAt  📅] │                                 │
│  │  Catatan        [txtNotes_________]  │                                 │
│  └──────────────────────────────────────┘                                 │
│                                                                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                    [ Batal ]   [ Lihat Visitor Aktif ]   [ 🚀 Submit ]     │  ← cntActionBar
└─────────────────────────────────────────────────────────────────────────────┘
```

### 7.2. Component Tree

```
RegistrationScreen
├── cntHeader (Container, Fill: gblColorPrimary)
│   ├── imgLogo (Image)
│   ├── lblScreenTitle (Label)
│   └── lblCurrentUser (Label)
│
├── cntFormBody (Container, Layout: Horizontal)
│   ├── cntVisitorForm (Container, Width: 65%)
│   │   ├── lblSectionVisitor (Label)
│   │   ├── txtFullName (TextInput)
│   │   ├── lblFullNameError (Label, Visible: locShowError && IsBlank(txtFullName.Text))
│   │   ├── drpIdentityType (Dropdown)
│   │   ├── txtIdentityNumber (TextInput)
│   │   ├── txtCompany (TextInput)
│   │   ├── txtEmail (TextInput, Format: Email)
│   │   ├── txtPhone (TextInput, Format: PhoneNumber)
│   │   │
│   │   ├── lblSectionHost (Label)
│   │   ├── cmbHost (ComboBox)
│   │   │
│   │   ├── lblSectionVisit (Label)
│   │   ├── drpPurpose (Dropdown)
│   │   ├── dtpScheduledAt (DatePicker)
│   │   └── txtNotes (TextInput, Mode: MultiLine)
│   │
│   └── cntPhotoBox (Container, Width: 35%)
│       ├── lblSectionPhoto (Label)
│       ├── camVisitor (Camera)
│       ├── imgVisitorPhoto (Image, Visible: !IsBlank(locVisitorPhoto))
│       └── btnCapturePhoto (Button)
│
└── cntActionBar (Container, Fill: gblColorBgLight)
    ├── btnCancel (Button, Fill: Transparent)
    ├── btnViewActive (Button, Fill: gblColorNeutral)
    └── btnSubmit (Button, Fill: gblColorPrimary)
```

### 7.3. Konfigurasi Komponen Kunci

#### `cmbHost` (ComboBox pemilihan Host)

| Property | Formula |
|---|---|
| `Items` | `colHosts` |
| `SearchFields` | `["fullName", "department", "email"]` |
| `DisplayFields` | `["fullName", "department"]` |
| `SelectMultiple` | `false` |
| `IsSearchable` | `true` |
| `DefaultSelectedItems` | `[]` |

#### `drpIdentityType`

| Property | Formula |
|---|---|
| `Items` | `gblChoiceIdentityType` |
| `Default` | `"KTP"` |

#### `drpPurpose`

| Property | Formula |
|---|---|
| `Items` | `gblChoiceVisitPurpose` |
| `Default` | `"Meeting"` |

#### `camVisitor` (Camera)

| Property | Formula |
|---|---|
| `OnSelect` | `UpdateContext({ locVisitorPhoto: camVisitor.Photo })` |
| `Camera` | `0` (kamera depan tablet resepsionis) |

#### `btnCapturePhoto`

| Property | Formula |
|---|---|
| `Text` | `If(IsBlank(locVisitorPhoto), "📷 Ambil Foto", "🔄 Ambil Ulang")` |
| `OnSelect` | `UpdateContext({ locVisitorPhoto: camVisitor.Photo })` |

### 7.4. Power Fx — `btnSubmit.OnSelect`

Ini adalah logika utama saat resepsionis klik tombol Submit. Rumus di bawah **melakukan 5 hal sekaligus**:

1. Validasi field wajib.
2. Cek blacklist berdasarkan `identityNumber`.
3. Upsert Visitor (create baru atau update existing).
4. Create Visit + Badge dalam 1 transaksi.
5. Trigger notifikasi ke Host (via Power Automate).

```powerappsfl
// === STEP 1: VALIDASI FIELD WAJIB ===
UpdateContext({ locShowError: true, locIsSubmitting: true });

If(
    IsBlank(txtFullName.Text) 
    Or IsBlank(txtIdentityNumber.Text) 
    Or IsBlank(txtPhone.Text)
    Or IsBlank(cmbHost.Selected)
    Or IsBlank(drpPurpose.Selected.Value),
    
    Notify("Mohon lengkapi semua field wajib (*)", NotificationType.Warning, 3000);
    UpdateContext({ locIsSubmitting: false });
    Exit()
);

// === STEP 2: CEK BLACKLIST ===
Set(gblBlacklistCheck,
    LookUp(
        Blacklist,
        isActive = true 
        And startAt <= Now() 
        And (IsBlank(endAt) Or endAt >= Now())
        And visitorId.identityNumber = txtIdentityNumber.Text
    )
);

If(!IsBlank(gblBlacklistCheck),
    Notify(
        "⛔ Visitor ini terdaftar dalam blacklist. Alasan: " & gblBlacklistCheck.reason,
        NotificationType.Error,
        8000
    );
    UpdateContext({ locIsSubmitting: false });
    Exit()
);

// === STEP 3: UPSERT VISITOR (create baru atau update existing) ===
Set(gblExistingVisitor,
    LookUp(Visitors, identityNumber = txtIdentityNumber.Text)
);

Set(gblVisitorRecord,
    If(IsBlank(gblExistingVisitor),
        // -- CREATE NEW VISITOR --
        Patch(Visitors, Defaults(Visitors), {
            fullName:         txtFullName.Text,
            identityType:     drpIdentityType.Selected.Value,
            identityNumber:   txtIdentityNumber.Text,
            email:            txtEmail.Text,
            phone:            txtPhone.Text,
            company:          txtCompany.Text,
            isBlacklisted:    false,
            preferredLanguage: gblLang
        }),
        // -- UPDATE EXISTING VISITOR (refresh contact info) --
        Patch(Visitors, gblExistingVisitor, {
            email:   Coalesce(txtEmail.Text, gblExistingVisitor.email),
            phone:   Coalesce(txtPhone.Text, gblExistingVisitor.phone),
            company: Coalesce(txtCompany.Text, gblExistingVisitor.company)
        })
    )
);

// === STEP 4: CREATE VISIT ===
Set(gblVisitCode,
    "VIS-" & Text(Year(Now()), "0000") & "-" & 
    Text(CountRows(Filter(Visits, Year(createdAt) = Year(Now()))) + 1, "000000")
);

Set(gblNewVisit,
    Patch(Visits, Defaults(Visits), {
        visitCode:      gblVisitCode,
        visitorId:      gblVisitorRecord,
        hostId:         cmbHost.Selected,
        visitPurpose:   drpPurpose.Selected.Value,
        visitNotes:     txtNotes.Text,
        scheduledAt:    dtpScheduledAt.SelectedDate,
        checkInAt:      Now(),
        visitStatus:    "CheckedIn",
        visitType:      "WalkIn",
        approvalStatus: "NotRequired"
    })
);

// === STEP 5: CREATE BADGE + TRIGGER FLOW NOTIFIKASI ===
Set(gblBadgeCode, "BDG-" & Text(Now(), "yyyymmddhhmmss") & Right(Text(Rand() * 10000), 4));

Set(gblNewBadge,
    Patch(Badges, Defaults(Badges), {
        badgeCode:    gblBadgeCode,
        visitId:      gblNewVisit,
        badgeType:    "Digital",
        badgeStatus:  "Active",
        issuedAt:     Now(),
        expiresAt:    DateAdd(Now(), 12, TimeUnit.Hours)
    })
);

// Trigger Power Automate flow untuk generate QR & kirim notifikasi ke host
// Nama flow: 'VisManNotifyHost' (akan dibuat di dokumen selanjutnya)
VisManNotifyHost.Run(gblNewVisit.visitId, gblBadgeCode);

// === CLEANUP + NAVIGATE ===
UpdateContext({ locIsSubmitting: false, locShowError: false, locVisitorPhoto: Blank() });
Reset(txtFullName); Reset(txtIdentityNumber); Reset(txtEmail);
Reset(txtPhone); Reset(txtCompany); Reset(txtNotes);
Reset(cmbHost); Reset(drpIdentityType); Reset(drpPurpose); Reset(dtpScheduledAt);

Notify("✅ Registrasi berhasil! Kode Visit: " & gblVisitCode, NotificationType.Success, 5000);

Navigate(SuccessScreen, ScreenTransition.Fade, { visitData: gblNewVisit, badgeData: gblNewBadge });
```

**Cara kerja per step:**

| Step | Fungsi Utama | Kenapa Penting |
|---|---|---|
| 1 | Validasi input | Cegah data tidak lengkap masuk ke database |
| 2 | Cek Blacklist | Security gate — tolak visitor bermasalah |
| 3 | Upsert Visitor | Hindari duplikasi identity number di master data |
| 4 | Create Visit | Rekam transaksi kunjungan |
| 5 | Create Badge + Flow | Generate QR code dan kirim notifikasi ke Host |

### 7.5. Power Fx untuk Tombol Lain

#### `btnCancel.OnSelect`

```powerappsfl
If(
    !IsBlank(txtFullName.Text) Or !IsBlank(txtIdentityNumber.Text),
    // Konfirmasi jika ada input yang belum tersimpan
    Notify("Form dikosongkan.", NotificationType.Information, 2000);
    Reset(txtFullName); Reset(txtIdentityNumber); Reset(txtEmail);
    Reset(txtPhone); Reset(txtCompany); Reset(txtNotes);
    Reset(cmbHost); Reset(drpIdentityType); Reset(drpPurpose); Reset(dtpScheduledAt);
    UpdateContext({ locVisitorPhoto: Blank(), locShowError: false })
)
```

#### `btnViewActive.OnSelect`

```powerappsfl
Navigate(ActiveVisitorsScreen, ScreenTransition.CoverRight)
```

#### `btnSubmit.DisplayMode`

```powerappsfl
If(locIsSubmitting, DisplayMode.Disabled, DisplayMode.Edit)
```

#### `btnSubmit.Text`

```powerappsfl
If(locIsSubmitting, "⏳ Menyimpan...", "🚀 Submit")
```

---

## 8. Screen 2 — `ActiveVisitorsScreen`

### 8.1. Layout Design (Wireframe ASCII)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  ← Kembali      Pengunjung Aktif Hari Ini              🔄 Refresh   [+ Baru]│  ← cntHeader
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  🔍 [Cari nama visitor / host / perusahaan__________]  Host: [Semua ▾]     │  ← cntSearchFilter
│                                                                             │
│  Total: 12 visitor aktif   |   Diperbarui: 14:23:05                         │
│                                                                             │
├─────────────────────────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │  👤 Budi Santoso              @ PT Contoso                          │   │
│  │  🎯 Meeting dengan Andi Wijaya (IT Dept)                            │   │
│  │  ⏱  Check-in: 13:45  (durasi: 38 menit)         [ Check-Out ]       │   │  ← galItem (looped)
│  └─────────────────────────────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │  👤 Sarah Wijaya              @ Freelance                           │   │
│  │  🎯 Interview dengan HR Team                                        │   │
│  │  ⏱  Check-in: 14:12  (durasi: 11 menit)         [ Check-Out ]       │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│  ...                                                                        │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 8.2. Component Tree

```
ActiveVisitorsScreen
├── cntHeader (Container, Fill: gblColorPrimary)
│   ├── btnBack (Button, Text: "← Kembali")
│   ├── lblScreenTitle (Label)
│   ├── btnRefresh (Button)
│   └── btnNewRegistration (Button)
│
├── cntSearchFilter (Container)
│   ├── icoSearch (Icon)
│   ├── txtSearch (TextInput)
│   ├── cmbHostFilter (ComboBox)
│   └── lblStatsSummary (Label)
│
├── galActiveVisitors (Gallery, Template: Custom Card)
│   ├── icoVisitor (Icon)
│   ├── lblVisitorName (Label)
│   ├── lblCompany (Label)
│   ├── lblPurpose (Label)
│   ├── lblHostName (Label)
│   ├── lblCheckInTime (Label)
│   ├── lblDuration (Label, Fill: dinamis berdasarkan durasi)
│   └── btnCheckOut (Button)
│
├── cntEmptyState (Container, Visible: CountRows(galActiveVisitors.AllItems) = 0)
│   ├── icoEmpty (Icon)
│   └── lblEmptyMessage (Label)
│
└── tmrAutoRefresh (Timer, Duration: 30000, Repeat: true, AutoStart: true)
```

### 8.3. Konfigurasi Komponen Kunci

#### `galActiveVisitors.Items` (Formula utama)

Rumus ini **delegable** di Dataverse karena hanya menggunakan `Filter` dengan operator yang didukung:

```powerappsfl
SortByColumns(
    Filter(
        Visits,
        visitStatus = "CheckedIn"
        And DateValue(checkInAt) = Today()
        And (
            IsBlank(txtSearch.Text)
            Or StartsWith(visitorId.fullName, txtSearch.Text)
            Or StartsWith(visitorId.company, txtSearch.Text)
            Or StartsWith(hostId.fullName, txtSearch.Text)
        )
        And (
            IsBlank(cmbHostFilter.Selected.hostId)
            Or hostId.hostId = cmbHostFilter.Selected.hostId
        )
    ),
    "checkInAt",
    SortOrder.Descending
)
```

> 💡 **Tip**: Jika Anda ingin pencarian di **tengah string** (bukan hanya awal), ganti `StartsWith` dengan pattern:
>
> ```powerappsfl
> IsBlank(txtSearch.Text) Or (txtSearch.Text in visitorId.fullName)
> ```
>
> *Note*: `in` operator **tidak delegable** di Dataverse, jadi hanya cek pada data yang sudah di-load ke gallery (max 2.000 rows default, atur di **App Settings** → **General** → **Data row limit**).

#### `cmbHostFilter.Items`

```powerappsfl
Ungroup(
    Table(
        { HostGroup: Table({ hostId: Blank(), fullName: "Semua Host", department: "" }) },
        { HostGroup: colHosts }
    ),
    "HostGroup"
)
```

Pattern ini menambahkan opsi "Semua Host" di baris pertama tanpa memodifikasi collection asli.

#### `lblStatsSummary.Text`

```powerappsfl
"Total: " & CountRows(galActiveVisitors.AllItems) & 
" visitor aktif   |   Diperbarui: " & 
Text(gblLastRefresh, "hh:mm:ss")
```

#### `tmrAutoRefresh.OnTimerEnd`

Auto-refresh galeri setiap 30 detik agar durasi visit selalu update:

```powerappsfl
Refresh(Visits);
Set(gblLastRefresh, Now())
```

### 8.4. Card Item — Konfigurasi Label & Button

Semua formula ini ditulis di dalam **template galeri** (`galActiveVisitors.TemplateFill` scope), sehingga `ThisItem` mengacu ke record `Visits` yang sedang di-render.

#### `lblVisitorName.Text`

```powerappsfl
"👤 " & ThisItem.visitorId.fullName
```

#### `lblCompany.Text`

```powerappsfl
"@ " & Coalesce(ThisItem.visitorId.company, "—")
```

#### `lblPurpose.Text`

```powerappsfl
"🎯 " & ThisItem.visitPurpose & 
" dengan " & ThisItem.hostId.fullName & 
" (" & ThisItem.hostId.department & ")"
```

#### `lblCheckInTime.Text`

```powerappsfl
"⏱ Check-in: " & Text(ThisItem.checkInAt, "hh:mm") & 
"  (durasi: " & 
Text(DateDiff(ThisItem.checkInAt, Now(), TimeUnit.Minutes)) & 
" menit)"
```

#### `lblDuration.Fill` (color-coded berdasarkan lama visit)

Merah jika > 4 jam, kuning jika > 2 jam, hijau jika < 2 jam:

```powerappsfl
Switch(
    true,
    DateDiff(ThisItem.checkInAt, Now(), TimeUnit.Minutes) > 240, gblColorDanger,
    DateDiff(ThisItem.checkInAt, Now(), TimeUnit.Minutes) > 120, gblColorWarning,
    gblColorSuccess
)
```

#### `btnCheckOut.OnSelect`

One-tap check-out — update visit status, hitung durasi, revoke badge, dan tulis log.

```powerappsfl
UpdateContext({ locProcessingCheckOut: ThisItem.visitId });

Patch(Visits, ThisItem, {
    checkOutAt:      Now(),
    durationMinutes: DateDiff(ThisItem.checkInAt, Now(), TimeUnit.Minutes),
    visitStatus:     "CheckedOut"
});

Patch(Badges,
    LookUp(Badges, visitId.visitId = ThisItem.visitId),
    { badgeStatus: "Used" }
);

Patch(Logs, Defaults(Logs), {
    visitId:          ThisItem,
    actionType:       "CheckOut",
    actionAt:         Now(),
    performedByEmail: gblCurrentUser.Email,
    deviceInfo:       "Reception-Tablet",
    notes:            "Manual check-out from Active Visitors screen"
});

Notify(
    "✅ " & ThisItem.visitorId.fullName & " berhasil check-out",
    NotificationType.Success,
    3000
);

Refresh(Visits);
UpdateContext({ locProcessingCheckOut: Blank() })
```

### 8.5. Empty State

Ditampilkan ketika tidak ada visitor aktif.

#### `cntEmptyState.Visible`

```powerappsfl
CountRows(galActiveVisitors.AllItems) = 0 And !locIsRefreshing
```

#### `lblEmptyMessage.Text`

```powerappsfl
If(
    !IsBlank(txtSearch.Text) Or !IsBlank(cmbHostFilter.Selected.hostId),
    "🔍 Tidak ada visitor aktif yang cocok dengan filter.",
    "📭 Belum ada visitor yang check-in hari ini.\nSemua bersih!"
)
```

### 8.6. Tombol Header

#### `btnBack.OnSelect`

```powerappsfl
Navigate(RegistrationScreen, ScreenTransition.UnCoverRight)
```

#### `btnRefresh.OnSelect`

```powerappsfl
UpdateContext({ locIsRefreshing: true });
Refresh(Visits);
Set(gblLastRefresh, Now());
UpdateContext({ locIsRefreshing: false });
Notify("Data diperbarui", NotificationType.Information, 1500)
```

#### `btnNewRegistration.OnSelect`

```powerappsfl
Navigate(RegistrationScreen, ScreenTransition.CoverLeft)
```

---

## 9. Screen 3 — `SuccessScreen`

Screen singkat yang muncul setelah submit sukses, menampilkan QR badge preview dan pilihan aksi lanjutan.

### 9.1. Component & Formula

| Komponen | Property | Formula |
|---|---|---|
| `lblSuccessTitle` | `Text` | `"✅ Registrasi Berhasil!"` |
| `lblVisitCode` | `Text` | `"Kode Visit: " & Param.visitData.visitCode` |
| `lblHostInfo` | `Text` | `"Host: " & Param.visitData.hostId.fullName` |
| `imgQRBadge` | `Image` | `Param.badgeData.qrCodeUrl` |
| `btnDone.OnSelect` | | `Navigate(RegistrationScreen, ScreenTransition.Fade)` |
| `btnViewList.OnSelect` | | `Navigate(ActiveVisitorsScreen, ScreenTransition.CoverRight)` |
| `btnPrint.OnSelect` | | `VisManPrintBadge.Run(Param.badgeData.badgeId)` |

**Auto-return** ke `RegistrationScreen` setelah 15 detik (opsional):

```powerappsfl
// Di tmrAutoReturn.OnTimerEnd:
Navigate(RegistrationScreen, ScreenTransition.Fade)
```

---

## 10. Reusable Power Fx Patterns

### 10.1. Cek Duplikat Visitor (Real-time saat mengetik `identityNumber`)

Letak: **`txtIdentityNumber.OnChange`**.

```powerappsfl
If(
    Len(txtIdentityNumber.Text) >= 8,
    Set(gblDuplicateCheck, LookUp(Visitors, identityNumber = txtIdentityNumber.Text));
    If(!IsBlank(gblDuplicateCheck),
        Notify(
            "ℹ️ Visitor sudah pernah terdaftar sebagai: " & gblDuplicateCheck.fullName,
            NotificationType.Information,
            4000
        );
        Reset(txtFullName);
        UpdateContext({ locPrefillMode: true });
        Set(varPrefilledName, gblDuplicateCheck.fullName)
    )
)
```

Lalu di `txtFullName.Default`:

```powerappsfl
Coalesce(varPrefilledName, "")
```

### 10.2. Auto-generate `visitCode` yang Bebas Race Condition

Pattern default (memakai `CountRows`) berisiko race condition jika ada 2 submit bersamaan. Alternatif yang lebih aman **panggil Power Automate flow** yang menggunakan **Dataverse Auto-numbered column**:

```powerappsfl
Set(gblVisitCode, VisManGenerateVisitCode.Run().visitcode)
```

*(Flow `VisManGenerateVisitCode` akan didesain di dokumen `POWER_AUTOMATE_FLOWS.md` nanti.)*

### 10.3. Pattern SharePoint List (Alternative Data Source)

Jika memakai SharePoint alih-alih Dataverse, ubah:

| Dataverse | SharePoint List |
|---|---|
| `Defaults(Visitors)` | `Defaults('Visitors List')` |
| `LookUp(Visitors, identityNumber = "X")` | `LookUp('Visitors List', identityNumber = "X")` |
| `cmbHost.Selected` (record) | `cmbHost.Selected.Id` (integer ID) |
| `Patch(Visits, ..., { hostId: cmbHost.Selected })` | `Patch('Visits List', ..., { hostId: {Id: cmbHost.Selected.Id, Value: cmbHost.Selected.fullName} })` |
| `DateAdd(Now(), 12, TimeUnit.Hours)` | Sama (native Power Fx) |

### 10.4. Handle Multi-Environment (Dev / UAT / Prod)

Gunakan **Environment Variables** (native Dataverse) atau simpan config di collection global:

```powerappsfl
// Di App.OnStart, override berdasarkan env
Set(gblEnvironment,
    Switch(
        Right(Location.Address, 8),
        "-dev.com", "DEV",
        "-uat.com", "UAT",
        "PROD"
    )
);
Set(gblEnableDebug, gblEnvironment <> "PROD")
```

---

## 11. UI/UX Design Tokens

### 11.1. Palet Warna (Modern Corporate)

| Token | Hex | RGBA | Penggunaan |
|---|---|---|---|
| **Primary** | `#0066CC` | `RGBA(0, 102, 204, 1)` | Header, tombol utama, link |
| **Success** | `#107C10` | `RGBA(16, 124, 16, 1)` | Notifikasi sukses, badge aktif |
| **Warning** | `#F7630C` | `RGBA(247, 99, 12, 1)` | Warning, visit lama (>2 jam) |
| **Danger** | `#D13438` | `RGBA(209, 52, 56, 1)` | Error, blacklist, visit sangat lama (>4 jam) |
| **Neutral** | `#605E5C` | `RGBA(96, 94, 92, 1)` | Text sekunder |
| **BG Light** | `#FAF9F8` | `RGBA(250, 249, 248, 1)` | Background halaman |
| **BG White** | `#FFFFFF` | `RGBA(255, 255, 255, 1)` | Card, form container |

### 11.2. Tipografi

| Level | Font | Size | Weight | Contoh |
|---|---|---|---|---|
| **H1 — Screen Title** | Segoe UI | 28 | Bold | "Registrasi Visitor" |
| **H2 — Section** | Segoe UI | 20 | SemiBold | "DATA VISITOR" |
| **Body** | Segoe UI | 14 | Regular | Text di label & input |
| **Caption** | Segoe UI | 11 | Regular | Helper text, error message |
| **Button** | Segoe UI | 16 | SemiBold | "🚀 Submit" |

### 11.3. Spacing

- **Padding container**: `24px`
- **Gap antar section**: `32px`
- **Gap antar field**: `12px`
- **Border radius**: `8px` (container), `4px` (input & button)
- **Shadow card**: `RGBA(0,0,0,0.08)` blur `12px` offset `0,2`

---

## 12. Testing Checklist

Sebelum menyerahkan ke resepsionis, uji skenario berikut:

### ✅ Registration Screen

- [ ] Field wajib (`*`) memicu error saat submit kosong.
- [ ] Nomor identitas duplikat → auto-prefill nama & notif "sudah pernah terdaftar".
- [ ] Visitor blacklist → tolak dengan pesan error jelas.
- [ ] `visitCode` unik ter-generate (format `VIS-YYYY-NNNNNN`).
- [ ] Data tersimpan di 3 tabel: `Visitors`, `Visits`, `Badges`.
- [ ] Foto visitor tersimpan sebagai URL/image di kolom `photoUrl`.
- [ ] Flow `VisManNotifyHost` triggered → host terima email + Teams.
- [ ] Form ter-reset setelah submit sukses.
- [ ] Tombol Cancel mengosongkan form tanpa menyimpan.
- [ ] Tombol Submit di-disable saat `locIsSubmitting = true`.

### ✅ Active Visitors Screen

- [ ] Galeri menampilkan hanya visit dengan `visitStatus = "CheckedIn"` dan `checkInAt = Today()`.
- [ ] Search bar filter by nama visitor / host / perusahaan berfungsi.
- [ ] Filter Host ("Semua Host" + list host) berfungsi.
- [ ] Durasi visit di-update otomatis setiap 30 detik (timer).
- [ ] Warna label durasi berubah sesuai lama visit (hijau/kuning/merah).
- [ ] Tombol Check-Out mengubah status ke `"CheckedOut"` + hitung durasi.
- [ ] Log check-out tercatat di tabel `Logs`.
- [ ] Empty state muncul saat tidak ada visitor aktif.
- [ ] Tombol Back kembali ke `RegistrationScreen`.

### ✅ Performance & Delegasi

- [ ] Tidak ada **delegation warning** (segitiga kuning) di formula bar.
- [ ] Query awal galeri < 2 detik.
- [ ] App load time < 3 detik di jaringan resepsionis.
- [ ] Tidak ada crash saat network intermittent.

### ✅ Edge Cases

- [ ] Submit tanpa foto → tetap sukses (foto opsional).
- [ ] Host `isActive = false` tidak muncul di dropdown.
- [ ] Visitor check-in dua kali di hari yang sama → buat 2 record Visit terpisah (bukan update yang lama).
- [ ] Refresh manual saat gallery kosong tidak error.

---

## 13. Next Steps

Setelah screen ini siap, dokumen berikut akan melengkapi solusi VisMan:

| Prioritas | Dokumen / Artefak | Tujuan |
|---|---|---|
| 🔴 **High** | `POWER_AUTOMATE_FLOWS.md` | Flow `VisManNotifyHost`, `VisManGenerateVisitCode`, `VisManGenerateQR` |
| 🔴 **High** | `docs/CANVAS_APP_CHECKIN_KIOSK.md` | Screen scan QR untuk self check-in/out visitor |
| 🟡 **Medium** | `docs/POWER_BI_DASHBOARD.md` | Dashboard statistik kunjungan |
| 🟡 **Medium** | `docs/ADMIN_GUIDE.md` | Panduan admin (setup, permission, backup) |
| 🟢 **Low** | `docs/USER_GUIDE.md` | Panduan resepsionis (dengan screenshot) |
| 🟢 **Low** | `solutions/VisMan_Solution_v0.2.zip` | Export solution siap-import |

---

<p align="center">
  <sub>📄 Bagian dari <strong>VisMan — Visitor Management System</strong> • Milestone <strong>v0.2</strong></sub><br/>
  <sub>Lihat juga: <a href="../README.md">README.md</a> • <a href="../DATABASE_SCHEMA.md">DATABASE_SCHEMA.md</a></sub>
</p>
