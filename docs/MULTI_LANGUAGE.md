# 🌐 VisMan — Multi-Language Support (v1.1)

> Blueprint dukungan **multi-bahasa (i18n)** untuk VisMan. Extends dari bahasa default (**Bahasa Indonesia + English**) ke **Mandarin (中文), Japanese (日本語), Arabic (العربية)**.
>
> Cocok untuk perusahaan dengan visitor asing (multinational, JV Jepang, klien Timur Tengah, dll).

---

## 📖 Daftar Isi

- [1. Overview & Bahasa yang Didukung](#1-overview--bahasa-yang-didukung)
- [2. Arsitektur i18n](#2-arsitektur-i18n)
- [3. Data Model — Language Resources](#3-data-model--language-resources)
- [4. Language Detection & Switching](#4-language-detection--switching)
- [5. Implementation di Canvas Apps](#5-implementation-di-canvas-apps)
- [6. RTL Support (Arabic)](#6-rtl-support-arabic)
- [7. Font & Typography](#7-font--typography)
- [8. Multi-language Email Templates](#8-multi-language-email-templates)
- [9. Date/Time/Number Localization](#9-datetimenumber-localization)
- [10. Translation Workflow](#10-translation-workflow)
- [11. Testing Checklist](#11-testing-checklist)
- [12. Deployment Steps](#12-deployment-steps)

---

## 1. Overview & Bahasa yang Didukung

### 1.1. Bahasa Supported v1.1

| Code | Bahasa | Native Name | Direction | Locale | Priority | Status v1.1 |
|---|---|---|---|---|---|---|
| `id` | Indonesian | Bahasa Indonesia | LTR | `id-ID` | 🟢 Primary | ✅ Existing |
| `en` | English | English | LTR | `en-US` | 🟢 Primary | ✅ Existing |
| `zh` | Mandarin Chinese | 中文 (简体) | LTR | `zh-CN` | 🟡 Secondary | 🆕 New |
| `ja` | Japanese | 日本語 | LTR | `ja-JP` | 🟡 Secondary | 🆕 New |
| `ar` | Arabic | العربية | **RTL** | `ar-SA` | 🟡 Secondary | 🆕 New |

### 1.2. Coverage per Komponen

| Komponen | Coverage v1.1 |
|---|---|
| **Kiosk App** (Self check-in) | ✅ 100% — semua text via i18n |
| **Front-Office App** (Receptionist) | ✅ 100% |
| **Email Templates** (F1 notif, F6 reminder) | ✅ 100% — auto-select per visitor `PreferredLanguage` |
| **Badge print** | ✅ Name in visitor's script + English fallback |
| **Power Pages Portal** | ✅ 100% (via built-in i18n) |
| **Power BI Dashboard** | ⬜ EN + ID only (v1.1); full i18n planned v1.2 |
| **Teams adaptive card** (Host notif) | ⬜ EN + ID only (Host = internal karyawan) |
| **Admin Panel** | ⬜ EN + ID only (Admin = IT staff) |

### 1.3. Prinsip Design

| # | Prinsip | Implementasi |
|---|---|---|
| P1 | **Key-based translation** | Semua UI text menggunakan **key** (bukan hardcoded string) |
| P2 | **Single source of truth** | Semua translation di **1 tabel Dataverse** — mudah update tanpa republish app |
| P3 | **Fallback chain** | `[user lang] → [en] → [key]` (jangan pernah tampilkan blank) |
| P4 | **Cultural sensitive** | Bukan hanya terjemahan literal — pertimbangkan norma (contoh: Arabic RTL, JP formal register) |
| P5 | **Performance** | Cache language pack di device pakai `Collect()` saat App.OnStart |
| P6 | **Fast toggle** | User bisa switch bahasa tanpa restart app (reactive UI) |

---

## 2. Arsitektur i18n

### 2.1. Diagram

```text
┌─────────────────────────────────────────────────────────────────┐
│                     Canvas App / Kiosk                          │
│                                                                 │
│  ┌───────────────────────────────────────────────────────┐     │
│  │  UI Layer                                              │     │
│  │  Label.Text = Loc("welcome_title")                    │     │
│  │  Button.Text = Loc("btn_submit")                      │     │
│  │  ...                                                   │     │
│  └────────────────────┬───────────────────────────────────┘     │
│                       │                                          │
│                       ▼                                          │
│  ┌───────────────────────────────────────────────────────┐     │
│  │  i18n Component (cmpI18n)                             │     │
│  │  - Loc(key) function                                  │     │
│  │  - Fallback logic                                     │     │
│  │  - Format helpers (date, number, currency)            │     │
│  └────────────────────┬───────────────────────────────────┘     │
│                       │                                          │
│                       ▼                                          │
│  ┌───────────────────────────────────────────────────────┐     │
│  │  colLanguagePack (collection, in-memory)              │     │
│  │  {key, id, en, zh, ja, ar}                            │     │
│  └────────────────────┬───────────────────────────────────┘     │
│                       │                                          │
│                       │ Loaded on App.OnStart                    │
│                       │ via ClearCollect                         │
│                       ▼                                          │
└───────────────────────┼─────────────────────────────────────────┘
                        │
                        ▼
                ┌───────────────────┐
                │   Dataverse       │
                │   LanguageResources│
                │   ~500 entries    │
                └───────────────────┘
```

### 2.2. Load Strategy

```powerfx
// App.OnStart
ClearCollect(
    colLanguagePack,
    'LanguageResources'
);

// Detect user preferred language
Set(
    varUserLang,
    Coalesce(
        Param("lang"),                                       // 1. URL parameter (deep link)
        LookUp('Visitors', Email = User().Email).PreferredLanguage,  // 2. Saved preference
        Left(Language(), 2),                                 // 3. Device locale
        "en"                                                 // 4. Fallback to English
    )
);

// Set RTL flag
Set(varIsRTL, varUserLang = "ar");
```

---

## 3. Data Model — Language Resources

### 3.1. Skema Tabel `visman_language_resource`

| Nama Kolom | Data Type | Required | Deskripsi |
|---|---|---|---|
| **ResourceID** *(PK)* | Autonumber (LR-0001) | ✅ | Primary key |
| **Key** | Text (100) | ✅ (unique) | Namespaced key: `screen.section.element` |
| **Category** | Choice | ✅ | UI / Email / Badge / Notification / Legal |
| **Screen** | Text (50) | ⬜ | Screen name (untuk grouping) |
| **id** | Multiline (500) | ✅ | Bahasa Indonesia |
| **en** | Multiline (500) | ✅ | English (mandatory — sebagai fallback) |
| **zh** | Multiline (500) | ⬜ | 中文 |
| **ja** | Multiline (500) | ⬜ | 日本語 |
| **ar** | Multiline (500) | ⬜ | العربية |
| **Notes** | Multiline (500) | ⬜ | Context untuk translator (contoh: "This appears as button label, max 20 chars") |
| **HasPlaceholder** | Yes/No | ⬜ | True kalau string ada `{0}`, `{1}` untuk parameter |
| **LastUpdatedBy** | Lookup → User | ✅ | Siapa terakhir update |
| **LastUpdatedDate** | DateTime | ✅ | Kapan terakhir update |
| **Status** | Choice | ✅ | Draft / Reviewed / Approved / Deprecated |

### 3.2. Namespace Convention

Format key: `[category].[screen].[element].[modifier]`

Contoh:

| Key | id | en | zh | ja | ar |
|---|---|---|---|---|---|
| `common.button.save` | Simpan | Save | 保存 | 保存 | حفظ |
| `common.button.cancel` | Batal | Cancel | 取消 | キャンセル | إلغاء |
| `common.button.checkin` | Check-in | Check-in | 签到 | チェックイン | تسجيل الدخول |
| `common.label.name` | Nama | Name | 姓名 | 名前 | الاسم |
| `common.label.phone` | Nomor HP | Phone Number | 电话号码 | 電話番号 | رقم الهاتف |
| `common.label.email` | Email | Email | 电子邮件 | メール | البريد الإلكتروني |
| `kiosk.welcome.title` | Selamat Datang | Welcome | 欢迎 | ようこそ | مرحباً |
| `kiosk.welcome.subtitle` | Silakan pilih opsi di bawah | Please select an option below | 请选择以下选项 | 以下のオプションを選択してください | يرجى تحديد أحد الخيارات أدناه |
| `kiosk.button.iHaveQR` | Saya Punya QR Code | I have a QR code | 我有二维码 | QRコードがあります | لدي رمز QR |
| `kiosk.button.walkin` | Registrasi Walk-in | Walk-in Registration | 现场登记 | ウォークイン登録 | التسجيل المباشر |
| `kiosk.step.photo.instruction` | Silakan lihat kamera | Please look at the camera | 请看摄像头 | カメラを見てください | يرجى النظر إلى الكاميرا |
| `kiosk.success.title` | Berhasil! | Success! | 成功！| 成功しました！| نجح! |
| `kiosk.success.pickBadge` | Silakan ambil badge Anda dari printer | Please collect your badge from the printer | 请从打印机取您的胸卡 | プリンターからバッジをお取りください | يرجى أخذ شارتك من الطابعة |
| `form.validation.required` | Field ini wajib diisi | This field is required | 此字段为必填项 | この項目は必須です | هذا الحقل مطلوب |
| `form.validation.email_invalid` | Format email tidak valid | Invalid email format | 电子邮件格式无效 | メール形式が無効です | تنسيق البريد الإلكتروني غير صالح |
| `form.validation.phone_invalid` | Format nomor HP tidak valid | Invalid phone format | 电话号码格式无效 | 電話番号の形式が無効です | تنسيق رقم الهاتف غير صالح |
| `visit.status.scheduled` | Terjadwal | Scheduled | 已预约 | 予約済み | مجدول |
| `visit.status.checkedin` | Sudah Check-in | Checked-in | 已签到 | チェックイン済み | تم تسجيل الدخول |
| `visit.status.completed` | Selesai | Completed | 已完成 | 完了 | مكتمل |
| `email.notify_host.subject` | Tamu Anda {0} telah tiba | Your visitor {0} has arrived | 您的访客 {0} 已到达 | ご来訪者様 {0} が到着しました | وصل ضيفك {0} |
| `email.notify_host.greeting` | Halo {0}, | Hello {0}, | 您好 {0}， | {0} 様、| مرحباً {0}، |
| `error.network` | Koneksi terputus. Coba lagi. | Connection lost. Please try again. | 连接中断。请重试。| 接続が切れました。もう一度お試しください。| فُقد الاتصال. يرجى المحاولة مرة أخرى. |
| `error.blacklist_hit_hard` | Registrasi diblokir. Silakan hubungi Security. | Registration blocked. Please contact Security. | 登记被阻止。请联系保安。| 登録がブロックされました。警備員にお問い合わせください。| تم حظر التسجيل. يرجى الاتصال بالأمن. |
| `legal.consent.title` | Persetujuan Data Pribadi | Personal Data Consent | 个人数据同意书 | 個人情報に関する同意 | موافقة على البيانات الشخصية |
| `legal.consent.body` | Saya menyetujui data pribadi saya diproses sesuai UU PDP No. 27/2022 | I consent to processing of my personal data per Indonesian PDP Law No. 27/2022 | 我同意根据印度尼西亚个人数据保护法处理我的个人数据 | 私は、インドネシア個人情報保護法に従って個人情報が処理されることに同意します | أوافق على معالجة بياناتي الشخصية وفقاً لقانون حماية البيانات الشخصية الإندونيسي |

> 💡 Estimasi jumlah key untuk v1.1: **~500 entries** covering semua UI text.

### 3.3. Tambahan Field di Tabel `Visitors`

| Nama Kolom | Data Type | Deskripsi |
|---|---|---|
| **PreferredLanguage** | Choice (id/en/zh/ja/ar) | Bahasa preferensi visitor (untuk email & badge print) |

---

## 4. Language Detection & Switching

### 4.1. Detection Order (Priority)

Saat App/Kiosk pertama kali dibuka, pilih bahasa dengan urutan:

1. **URL param** — `?lang=zh` (untuk deep link dari email)
2. **Visitor `PreferredLanguage`** — jika visitor sudah pre-registered
3. **Device Locale** — `Language()` function di Power Fx (return `zh-CN`, `ja-JP`, dll)
4. **Fallback** — `en` (universal fallback)

### 4.2. Language Switcher UI

**Kiosk App**:
- 5 flag button di **header** (🇮🇩 🇬🇧 🇨🇳 🇯🇵 🇸🇦)
- Selalu visible di semua screen
- On tap → update `varUserLang` → UI reactive re-render

**Canvas App Front-Office**:
- Dropdown di top-right corner
- Format: `🇮🇩 ID | 🇬🇧 EN | 🇨🇳 中文 | 🇯🇵 日本語 | 🇸🇦 العربية`

**Power Pages Portal**:
- Native language switcher Power Pages (built-in feature)

### 4.3. Persist User Preference

Saat visitor submit form, save `PreferredLanguage` ke record `Visitors`:

```powerfx
Patch(
    'Visitors',
    Defaults('Visitors'),
    {
        Name: txtName.Text,
        Email: txtEmail.Text,
        Phone: txtPhone.Text,
        // ...
        PreferredLanguage: varUserLang
    }
);
```

Untuk kunjungan berikutnya → auto-detect dari record.

---

## 5. Implementation di Canvas Apps

### 5.1. Function `Loc(key)` — Core

Buat sebagai **User Defined Function** (di App.Formulas):

```powerfx
// App.Formulas
Loc(key: Text): Text =
    With(
        {
            row: LookUp(colLanguagePack, Key = key)
        },
        Switch(
            varUserLang,
            "id", Coalesce(row.id, row.en, "[" & key & "]"),
            "en", Coalesce(row.en, "[" & key & "]"),
            "zh", Coalesce(row.zh, row.en, "[" & key & "]"),
            "ja", Coalesce(row.ja, row.en, "[" & key & "]"),
            "ar", Coalesce(row.ar, row.en, "[" & key & "]"),
            row.en  // default fallback
        )
    );
```

### 5.2. Function `LocFmt(key, params)` — with Parameters

Untuk string dengan placeholder `{0}`, `{1}`, dll:

```powerfx
LocFmt(key: Text, params: Table): Text =
    With(
        { template: Loc(key) },
        Concat(
            AddColumns(
                Sequence(CountRows(params)),
                "output",
                Substitute(
                    template,
                    "{" & (Value - 1) & "}",
                    LookUp(params, Index = Value, Value)
                )
            ),
            output
        )
    );
```

**Contoh usage:**

```powerfx
// Email subject: "Your visitor {0} has arrived"
lblEmailSubject.Text = LocFmt("email.notify_host.subject", 
    Table({Index: 1, Value: txtVisitorName.Text})
)
// → "Your visitor Alice has arrived" (en)
// → "您的访客 Alice 已到达" (zh)
```

### 5.3. Best Practice Penggunaan di Control

**❌ Bad** — hardcoded:

```powerfx
Label1.Text = "Welcome!"
Button1.Text = "Save"
```

**✅ Good** — via `Loc()`:

```powerfx
Label1.Text = Loc("kiosk.welcome.title")
Button1.Text = Loc("common.button.save")
```

### 5.4. Reactive UI (Auto-refresh saat Ganti Bahasa)

Karena Power Fx reactive by nature, cukup update `varUserLang` → semua control akan re-evaluate:

```powerfx
// btnLangIndonesia.OnSelect
Set(varUserLang, "id");
Set(varIsRTL, false);

// btnLangArabic.OnSelect
Set(varUserLang, "ar");
Set(varIsRTL, true);
```

---

## 6. RTL Support (Arabic)

Bahasa Arab menggunakan **Right-to-Left (RTL)** direction. Butuh handling khusus.

### 6.1. Konsep RTL di Canvas App

Power Apps **tidak punya native RTL support** (per 2026), jadi kita simulasi via:
- Flip layout horizontal (Align Right)
- Reverse icon direction (arrow ←→ menjadi →←)
- Padding & margin di-swap left↔right

### 6.2. Layout Formula RTL-aware

```powerfx
// Label alignment
lblTitle.Align = If(varIsRTL, Align.Right, Align.Left)

// Padding
lblField.PaddingLeft = If(varIsRTL, 0, 20)
lblField.PaddingRight = If(varIsRTL, 20, 0)

// Icon position (contoh: label + icon di kanan/kiri)
icoArrow.X = If(varIsRTL, 20, Parent.Width - 60)

// Reverse icon
icoArrow.Icon = If(
    varIsRTL,
    Icon.ChevronLeft,
    Icon.ChevronRight
)
```

### 6.3. Screen Template RTL

**Best practice**: buat 2 varian screen untuk RTL (jika layout kompleks) — Or gunakan **Container control** dengan property `Direction`:

```powerfx
// Container Direction
Container_Main.Direction = If(varIsRTL, LayoutDirection.RightToLeft, LayoutDirection.LeftToRight)
```

### 6.4. Testing RTL

Wajib QA rebuild untuk Arabic:
- Text truncation di ujung kanan (bukan kiri) 
- Icon direction (arrow, checkmark, dll)
- Number tetap LTR **di dalam** Arabic sentence (contoh: nama badge `A-123`)
- Timestamp format: `24/12/2026 14:30` tetap LTR

---

## 7. Font & Typography

### 7.1. Font Recommendation per Bahasa

| Bahasa | Font Family (Fallback Chain) |
|---|---|
| ID / EN | `"Segoe UI", "Helvetica Neue", Arial, sans-serif` |
| ZH (Chinese) | `"Microsoft YaHei", "PingFang SC", "SimHei", "Segoe UI", sans-serif` |
| JA (Japanese) | `"Yu Gothic UI", "Meiryo UI", "MS Gothic", "Segoe UI", sans-serif` |
| AR (Arabic) | `"Segoe UI Arabic", "Tahoma", "Traditional Arabic", "Arial", sans-serif` |

### 7.2. Font Loading Strategy di Power Apps

Power Apps Canvas **support system fonts saja** (tidak bisa embed custom font di v1.1).

**Solusi**:
- **Kiosk device (Windows/iPad)**: Pre-install font di device via MDM (Intune)
- **Power Pages Portal**: Bisa embed **Google Fonts** atau **Adobe Fonts** via CSS custom

**Font Google alternatif untuk web (Power Pages):**
- ID/EN: `Inter` atau `Roboto`
- ZH: `Noto Sans SC`
- JA: `Noto Sans JP`
- AR: `Noto Sans Arabic` atau `Cairo`

### 7.3. Font Size Adjustment per Bahasa

Karakter CJK & Arabic biasanya butuh **font size lebih besar** untuk readability:

```powerfx
// Label font size berdasarkan bahasa
lblTitle.Size = Switch(
    varUserLang,
    "zh", 26,   // CJK butuh lebih besar
    "ja", 26,
    "ar", 24,   // Arabic butuh sedikit lebih besar
    22          // ID/EN default
)
```

### 7.4. Line Height

CJK & Arabic butuh **line-height lebih longgar** (1.5–1.8 vs 1.2–1.4 untuk Latin):

Power Apps tidak punya property `line-height` explicit, tapi bisa akal-akalan via:
- Height container yang lebih besar
- Padding vertical yang lebih besar

---

## 8. Multi-language Email Templates

### 8.1. Strategi

Untuk setiap flow email (F1, F6), gunakan **HTML template dinamis** yang isi contentnya di-pull dari `LanguageResources`.

### 8.2. Template Structure

File: `docs/templates/email_notify_host_multilang.html` *(v1.2 planned)*

**Struktur:**

```html
<!DOCTYPE html>
<html lang="{{lang}}" dir="{{direction}}">
<head>
  <meta charset="UTF-8">
  <title>{{subject}}</title>
  <style>
    body { font-family: {{fontFamily}}, sans-serif; direction: {{direction}}; }
    .header { background: #742774; color: white; padding: 20px; text-align: {{textAlign}}; }
    .content { padding: 20px; }
  </style>
</head>
<body>
  <div class="header">
    <h1>{{title}}</h1>
  </div>
  <div class="content">
    <p>{{greeting}}</p>
    <p>{{bodyMessage}}</p>
    <ul>
      <li>{{labelName}}: <strong>{{visitorName}}</strong></li>
      <li>{{labelCompany}}: <strong>{{visitorCompany}}</strong></li>
      <li>{{labelTime}}: <strong>{{checkinTime}}</strong></li>
    </ul>
    <a href="{{ctaUrl}}" class="button">{{ctaText}}</a>
  </div>
</body>
</html>
```

### 8.3. Flow F1 Update (Multi-language)

Update logic Flow **F1 — Notify Host on Check-in**:

```text
[Trigger: Visit status = Checked-in]
      ↓
[Get Visitor record] → get Visitor.PreferredLanguage
[Get Host record]    → get Host.PreferredLanguage
      ↓
[Determine Host communication lang]
   - Karena Host = internal → default `en` atau `id`
   - Visitor content di email tetap di bahasa Visitor.PreferredLanguage
      ↓
[Get language resources for both langs]
   - LookUp LanguageResources filter by Category='Email'
      ↓
[Compose bilingual email]
   - Section 1: Konten untuk Host (bahasa Host)
   - Section 2 (opsional): Konten reference (bahasa Visitor)
      ↓
[Send email via Outlook connector]
```

### 8.4. Contoh Output — Bilingual Email

```
Subject: [EN] Your visitor Chen Wei has arrived / [ZH] 您的访客 陈伟 已到达
```

**Body:**

```
━━━ ENGLISH ━━━

Hello Alice,

Your visitor has arrived at the lobby:
- Name: Chen Wei
- Company: ACME China Ltd.
- Meeting Time: 14:00
- Room: Sakura (3F)

[View Details] [I'm on my way]

━━━ 中文 (供访客参考) ━━━

您好 陈伟,

我们已通知 Alice。请稍候在大堂。

您的胸卡: [QR Code]
```

---

## 9. Date/Time/Number Localization

### 9.1. Format per Locale

| Type | ID | EN | ZH | JA | AR |
|---|---|---|---|---|---|
| **Date** | 24/12/2026 | 12/24/2026 | 2026年12月24日 | 2026/12/24 | 24/12/2026 (Hijri parallel) |
| **Time** | 14:30 | 2:30 PM | 14:30 | 14:30 | ٢:٣٠ م |
| **Number** | 1.234,56 | 1,234.56 | 1,234.56 | 1,234.56 | ١٬٢٣٤٫٥٦ |
| **Weekday** | Sabtu | Saturday | 星期六 | 土曜日 | السبت |

### 9.2. Power Fx Helper Functions

```powerfx
// Function untuk format date sesuai locale
FormatDateLoc(dt: DateTime): Text =
    Switch(
        varUserLang,
        "id", Text(dt, "[$-id-ID]dd/mm/yyyy"),
        "en", Text(dt, "[$-en-US]mm/dd/yyyy"),
        "zh", Text(dt, "[$-zh-CN]yyyy年mm月dd日"),
        "ja", Text(dt, "[$-ja-JP]yyyy/mm/dd"),
        "ar", Text(dt, "[$-ar-SA]dd/mm/yyyy"),
        Text(dt, "yyyy-mm-dd")
    );

// Format time
FormatTimeLoc(dt: DateTime): Text =
    Switch(
        varUserLang,
        "en", Text(dt, "[$-en-US]h:mm AM/PM"),
        Text(dt, "HH:mm")   // 24-hour untuk selain EN
    );

// Format number
FormatNumberLoc(n: Number): Text =
    Switch(
        varUserLang,
        "id", Text(n, "[$-id-ID]#.##0,00"),
        "en", Text(n, "[$-en-US]#,##0.00"),
        Text(n, "#,##0.00")
    );
```

### 9.3. Timezone Consideration

- Semua timestamp disimpan di Dataverse dalam **UTC**
- Display di-convert ke **timezone user** (biasanya WIB `Asia/Jakarta`)
- Untuk visitor internasional: bisa tampilkan **dual timezone** (WIB + visitor's TZ)

```powerfx
// Display timestamp dengan timezone visitor
Text(
    DateAdd(dtUTC, TimeZoneOffset(dtUTC) * -1, TimeUnit.Minutes),
    "yyyy-mm-dd HH:mm"
) & " " & Loc("common.timezone_wib")
```

---

## 10. Translation Workflow

### 10.1. Roles & Responsibilities

| Role | Tanggung Jawab |
|---|---|
| **Product Owner** | Define string yang butuh translation |
| **Developer** | Extract key dari code, populate ke tabel `LanguageResources` dengan value `id` + `en` |
| **Translator (native speaker)** | Isi kolom `zh` / `ja` / `ar` untuk key yang di-assign |
| **Reviewer (bilingual)** | Verify accuracy + cultural appropriateness |
| **QA Tester** | Test di app dengan setiap bahasa, cek truncation & layout |

### 10.2. Workflow

```text
1. Developer add key baru
   → Insert record ke LanguageResources dengan status "Draft"
   → Fill id + en, biarkan zh/ja/ar blank
       ↓
2. Export ke Excel untuk translator
   → Filter: Status = Draft
   → Export selected columns (Key, id, en, zh, ja, ar, Notes)
       ↓
3. Translator isi kolom target bahasa di Excel
       ↓
4. Reviewer approve translation
       ↓
5. Bulk import balik ke Dataverse
   → Update record dengan Status = "Approved"
       ↓
6. QA test di app
   → Deploy ke UAT
   → Screen-by-screen visual test
       ↓
7. Production release
```

### 10.3. Tools untuk Translator

- **Excel template** untuk offline translation (kalau translator external tanpa akses M365)
- **Model-Driven App** khusus translator (untuk translator internal)
- **Power Pages portal** internal untuk crowd-sourced translation (untuk community language contribution)

### 10.4. Contoh Excel Template

| Key | Category | Screen | Notes | id (source) | en (source) | zh (fill) | ja (fill) | ar (fill) |
|---|---|---|---|---|---|---|---|---|
| `kiosk.welcome.title` | UI | Kiosk | Homepage h1, max 20 chars | Selamat Datang | Welcome | 欢迎 | ようこそ | مرحباً |
| `common.button.save` | UI | Common | Button label, max 15 chars | Simpan | Save | 保存 | 保存 | حفظ |

---

## 11. Testing Checklist

### 11.1. Functional

- [ ] Language switcher visible di semua screen
- [ ] Tap flag → UI update reactive tanpa restart
- [ ] URL param `?lang=ja` → app open dengan Japanese
- [ ] Visitor pre-registered dengan `PreferredLanguage=zh` → app auto-switch ke ZH
- [ ] Missing translation → fallback ke EN, bukan blank atau `[key]`
- [ ] Email F1 dikirim dengan bahasa Host + section reference bahasa Visitor
- [ ] Email F6 (reminder) dikirim dengan bahasa Visitor
- [ ] Badge print dengan nama script asli (contoh: nama Arabic dalam huruf Arab)

### 11.2. Visual / Layout

- [ ] Chinese: no karakter kotak-kotak (□) — artinya font kurang
- [ ] Japanese: kana + kanji render correctly
- [ ] Arabic: RTL layout benar (title kanan, icon flipped)
- [ ] Text truncation: Arabic bisa lebih panjang 20-30% → cek button/label tidak overflow
- [ ] Font size CJK sedikit lebih besar dari Latin (readability)

### 11.3. Cultural

- [ ] Nama formal register di JP (contoh: sapa dengan `様` suffix)
- [ ] ZH: Simplified (v1.1) — tidak Traditional
- [ ] AR: standar Modern Standard Arabic (MSA), bukan dialek
- [ ] Date format ID: `dd/mm/yyyy` — bukan US format

### 11.4. Accessibility

- [ ] Screen reader (NVDA/JAWS) baca dengan pronunciation benar per bahasa
- [ ] Kontras warna WCAG AA di semua bahasa
- [ ] Font size min 14px equivalent

---

## 12. Deployment Steps

### 12.1. Prasyarat

- ✅ VisMan v1.0 sudah live
- ✅ Translator team sudah identified (internal atau vendor)
- ✅ Font CJK/Arabic sudah di-install di device kiosk (via Intune)

### 12.2. Langkah Deployment

**Phase 1 — Setup Data Layer** (1 jam)

1. Buat tabel `visman_language_resource` di Solution VisMan
2. Import ~500 key dengan value `id` + `en` yang sudah ada
3. Add field `PreferredLanguage` di tabel `Visitors` (Choice: id/en/zh/ja/ar)

**Phase 2 — Translation** (2-4 minggu tergantung vendor)

4. Export template Excel untuk translator
5. Distribute ke translator per bahasa
6. Review + import balik translations
7. Set status `Approved` untuk translation yang siap deploy

**Phase 3 — Update Canvas Apps** (2 hari dev + 1 hari QA)

8. Refactor Canvas App: replace hardcoded string dengan `Loc()` call
9. Add language switcher component
10. Add RTL support di screen critical (Kiosk welcome, form registration)
11. Update font family & size logic
12. Test di device kiosk & PC

**Phase 4 — Update Email Flows** (1 hari)

13. Update F1 (Notify Host) → bilingual template
14. Update F6 (Reminder) → visitor's preferred language
15. Test email delivery dengan setiap bahasa

**Phase 5 — Font Deployment** (1 hari untuk MDM setup)

16. Push font pack via Intune ke device kiosk:
    - Windows: Font `.ttf` copy ke `C:\Windows\Fonts\`
    - iPad: Configuration Profile dengan font TrueType
17. Verify font render benar di tablet

**Phase 6 — Rollout** (Gradual)

18. Enable untuk pilot 1 location (soft launch 1 minggu)
19. Collect feedback dari visitor asing (via survey link)
20. Fix issues → rollout ke semua location
21. Communicate ke Host: badge visitor sekarang bisa dalam bahasa asli

### 12.3. Estimasi Total Effort

| Phase | Effort (person-days) |
|---|---|
| Setup Data | 0.5 |
| Translation (per bahasa) | 3-5 (~500 keys @ 15 keys/hour) × 3 bahasa = 9-15 hari |
| Canvas App update | 3 |
| Email template update | 1 |
| Font deployment | 0.5 |
| Testing (QA) | 3 |
| **Total** | **~17-23 person-days** |

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview project
- [`../DATABASE_SCHEMA.md`](../DATABASE_SCHEMA.md) — Skema akan di-update (add `LanguageResources` + `Visitors.PreferredLanguage`)
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup end-to-end
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — NFR §9.5 Multi-language
- [`USER_GUIDE.md`](./USER_GUIDE.md) — FAQ Q2 (Visitor Asing WNA)
- [`CANVAS_APP_REGISTRATION.md`](./CANVAS_APP_REGISTRATION.md) — Front-Office (akan di-refactor untuk i18n)
- [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md) — Kiosk (akan di-refactor untuk i18n)
- [Microsoft docs — Building multilingual apps](https://learn.microsoft.com/en-us/power-apps/maker/canvas-apps/global-apps)

---

**Versi Dokumen**: 1.1
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: UX Lead & Localization Manager
