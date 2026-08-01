# 🌍 VisMan — Public Pre-Registration Portal (Power Pages) (v1.1)

> Blueprint **portal web publik** berbasis **Microsoft Power Pages** untuk visitor melakukan **pre-registration mandiri** — tanpa harus lewat Host / undangan email.
>
> Cocok untuk skenario: event / open house, walk-in appointment (misal untuk maintenance vendor), atau institusi dengan visitor umum (universitas, RS, mall office).
>
> **Authentication mode**: Email OTP verification (per keputusan design).

---

## 📖 Daftar Isi

- [1. Overview & Use Cases](#1-overview--use-cases)
- [2. Architecture Overview](#2-architecture-overview)
- [3. Power Pages Site Setup](#3-power-pages-site-setup)
- [4. Halaman & User Flow](#4-halaman--user-flow)
- [5. Email OTP Authentication](#5-email-otp-authentication)
- [6. Form Registrasi — Field & Validasi](#6-form-registrasi--field--validasi)
- [7. Anti-Spam & Rate Limiting](#7-anti-spam--rate-limiting)
- [8. Security Consideration](#8-security-consideration)
- [9. Integrasi dengan Dataverse & Flows](#9-integrasi-dengan-dataverse--flows)
- [10. Custom Domain & SSL](#10-custom-domain--ssl)
- [11. Deployment Steps](#11-deployment-steps)
- [12. Monitoring & Observability](#12-monitoring--observability)
- [13. Testing Checklist](#13-testing-checklist)

---

## 1. Overview & Use Cases

### 1.1. Use Cases

| # | Skenario | Actor | Alur |
|---|---|---|---|
| UC-01 | Vendor maintenance datang mingguan — daftar sendiri via portal | Vendor | Isi form → email OTP → submit → dapat QR |
| UC-02 | Event open house perusahaan | 100+ visitor umum | Poster QR di media sosial → landing page → registrasi |
| UC-03 | Konsultan datang berkala tanpa notif Host tiap kali | Konsultan | Isi portal → repeat visits pakai email sama → history recognized |
| UC-04 | Delivery kurir | Kurir | Form quick (nama + perusahaan kurir + no polisi) → langsung dapat QR sementara |
| UC-05 | Interview kandidat mass hiring | 50 kandidat | HR share link portal → kandidat isi sendiri sebelum hari-H |

### 1.2. Prinsip Design

| # | Prinsip | Implementasi |
|---|---|---|
| P1 | **Zero-friction UX** | Form 1 halaman, minimal field, no login account |
| P2 | **Email verification wajib** | Anti spam & anti bot; OTP 6 digit |
| P3 | **Data minimization** | Hanya minta yang benar-benar perlu untuk visit |
| P4 | **Progressive disclosure** | Optional field muncul kalau relevan |
| P5 | **Mobile-first** | 70% traffic diprediksi dari HP → responsive design wajib |
| P6 | **Privacy explicit** | Consent checkbox + link ke privacy policy sebelum submit |
| P7 | **Bilingual (min)** | ID + EN wajib; bahasa lain via Multi-Language feature |
| P8 | **Rate limited** | Max 3 submission per email per 24 jam |

---

## 2. Architecture Overview

### 2.1. Component Diagram

```text
            ┌─────────────────────────────────────────┐
            │       PUBLIC INTERNET                    │
            │                                          │
            │  [Visitor Browser: Mobile/Desktop]       │
            │           │                              │
            └───────────┼──────────────────────────────┘
                        │  HTTPS (TLS 1.3)
                        ▼
            ┌─────────────────────────────────────────┐
            │  Custom Domain (CNAME)                   │
            │  visitor.perusahaan.com                  │
            │  → visman-portal.powerappsportals.com    │
            └───────────┬──────────────────────────────┘
                        │
                        ▼
            ┌─────────────────────────────────────────┐
            │  Azure CDN + WAF                         │
            │  - DDoS protection                       │
            │  - Bot detection (Turnstile/reCAPTCHA)   │
            │  - Geo-block (opsional)                  │
            └───────────┬──────────────────────────────┘
                        │
                        ▼
            ┌─────────────────────────────────────────┐
            │  Microsoft Power Pages                   │
            │                                          │
            │  ┌──────────────────────────────────┐   │
            │  │  Pages:                          │   │
            │  │  - Landing / Home                │   │
            │  │  - Terms & Consent               │   │
            │  │  - Form Pre-Registration         │   │
            │  │  - Email OTP Verification        │   │
            │  │  - Success + QR Display          │   │
            │  │  - History (repeat visitor)      │   │
            │  └──────────────────────────────────┘   │
            │                                          │
            │  ┌──────────────────────────────────┐   │
            │  │  Web APIs (Dataverse REST):      │   │
            │  │  - POST /visitors                │   │
            │  │  - POST /visits                  │   │
            │  │  - GET /host-directory (limited) │   │
            │  └──────────────────────────────────┘   │
            └───────────┬──────────────────────────────┘
                        │
                        ▼
            ┌─────────────────────────────────────────┐
            │  Dataverse (VisMan)                      │
            │  + Power Automate Flows                  │
            │    - F2 (Generate QR)                    │
            │    - F6 (Send confirmation email)        │
            │    - F9 (Email OTP verification) 🆕      │
            │  + Blacklist check (from v1.1 feature)  │
            └──────────────────────────────────────────┘
```

### 2.2. Tech Stack

| Layer | Tech | Rationale |
|---|---|---|
| **Frontend** | Power Pages (Bootstrap 5 based) | Native integration Dataverse, low-code |
| **Auth** | Custom (Email OTP via F9) | No Microsoft account required untuk external visitor |
| **CAPTCHA** | Cloudflare Turnstile atau Google reCAPTCHA v3 | Bot protection tanpa friction UX |
| **CDN/WAF** | Azure Front Door | DDoS + geo-block + caching static assets |
| **Storage** | Dataverse | Single source of truth (sama dengan Canvas Apps) |
| **Email** | Outlook 365 connector | Konsisten dengan flow F1/F6 existing |

---

## 3. Power Pages Site Setup

### 3.1. Prasyarat

- ✅ **Power Pages license**: minimum 1 authenticated user + capacity untuk anonymous users
- ✅ Environment yang sama dengan VisMan (biar akses Dataverse langsung)
- ✅ Domain company yang bisa CNAME (contoh: `visitor.perusahaan.com`)
- ✅ SSL certificate (free via Power Pages managed cert)

### 3.2. Provisioning Steps

1. Login ke [https://make.powerpages.microsoft.com](https://make.powerpages.microsoft.com)
2. Pilih environment VisMan
3. Klik **+ Create site**
4. Pilih template: **Blank** (bukan template pre-existing supaya bisa custom)
5. Site name: `visman-portal`
6. Address: `visman-portal.powerappsportals.com` (default, akan di-alias ke custom domain)
7. Language: **Indonesian** (primary) + tambah **English** (secondary)
8. Klik **Create** → tunggu 5-10 menit provisioning

### 3.3. Global Settings

Setelah site provisioned, konfigurasi:

| Setting | Value | Rationale |
|---|---|---|
| **Site visibility** | Public | Untuk publik akses tanpa login |
| **Anonymous access** | Enabled | Visitor tidak perlu login akun MS |
| **Custom domain** | `visitor.perusahaan.com` | Branding perusahaan |
| **Language toggle** | ID + EN visible | Sesuai `Multi-Language` blueprint |
| **Analytics** | Enable Power Pages Analytics | Track submissions, drop-off, dll |
| **Site cache** | 60 minutes | Balance freshness + performance |

### 3.4. Web Roles

Buat 2 web roles:

| Role | Members | Permissions |
|---|---|---|
| **Anonymous Users** | (semua pengunjung) | Read: Hosts (limited fields), Post: Visitors, Visits |
| **Verified Visitor** | User yang sudah lewat OTP | Read: own Visit history |

Table Permissions:

```text
Table: visman_visitor
  Role: Anonymous Users
  Access: Create + Read Own (via cookie session token)

Table: visman_visit
  Role: Anonymous Users
  Access: Create + Read Own

Table: visman_host (READ-ONLY, filtered view)
  Role: Anonymous Users
  Access: Read All (fields: Name, Department; NOT Email/Phone)
  Filter: Status = "Active"
```

---

## 4. Halaman & User Flow

### 4.1. Sitemap

```text
/                          → Landing / Home
/pre-register              → Form Pre-Registration (main)
/verify-email              → Email OTP Verification
/success                   → Confirmation + QR display
/history                   → Visit history (untuk repeat visitor via magic link)
/privacy                   → Privacy Policy
/terms                     → Terms & Conditions
/help                      → FAQ + Contact support
```

### 4.2. User Flow Diagram

```text
┌───────────┐     ┌────────────┐     ┌──────────────┐
│  Landing  ├────►│ Form Pre-  ├────►│ Consent      │
│           │     │ Register   │     │ Checkbox     │
└───────────┘     └──────┬─────┘     └──────┬───────┘
                         │                  │
                         │                  ▼
                         │           ┌─────────────┐
                         │           │  CAPTCHA    │
                         │           └──────┬──────┘
                         │                  │
                         │                  ▼
                         │           ┌─────────────┐
                         │           │ Blacklist   │
                         │           │ Server Chk  │
                         │           └──────┬──────┘
                         │                  │
                         │        ┌─────────┴────────┐
                         │        │                  │
                         │        ▼                  ▼
                         │   [Hit HIGH]        [Not Blocked]
                         │        │                  │
                         │        ▼                  ▼
                         │  ┌───────────┐    ┌──────────────┐
                         │  │ Blocked   │    │ Send OTP     │
                         │  │ Screen    │    │ to email     │
                         │  │ + contact │    └──────┬───────┘
                         │  └───────────┘           │
                         │                          ▼
                         │                   ┌──────────────┐
                         │                   │ Verify OTP   │
                         │                   │ page         │
                         │                   └──────┬───────┘
                         │                          │
                         │            ┌─────────────┴────────┐
                         │            │                      │
                         │            ▼                      ▼
                         │       [Wrong 3x]              [Correct]
                         │            │                      │
                         │            ▼                      ▼
                         │       ┌────────┐         ┌──────────────┐
                         │       │Blocked │         │ Save to      │
                         │       │15 min  │         │ Dataverse    │
                         │       └────────┘         └──────┬───────┘
                         │                                 │
                         │                                 ▼
                         │                          ┌──────────────┐
                         │                          │ Trigger F2   │
                         │                          │ (Generate QR)│
                         │                          └──────┬───────┘
                         │                                 │
                         │                                 ▼
                         │                          ┌──────────────┐
                         │                          │ Trigger F6   │
                         │                          │ (Send email  │
                         │                          │  with QR)    │
                         │                          └──────┬───────┘
                         │                                 │
                         │                                 ▼
                         └────────────────────►     ┌──────────────┐
                                                    │  Success     │
                                                    │  page + QR   │
                                                    │  display     │
                                                    └──────────────┘
```

### 4.3. Detail per Halaman

#### `/` — Landing Page

**Layout**:
- Hero section: Logo + Welcome message (bilingual)
- 2 CTA button:
  - **📝 Register Kunjungan Baru** → `/pre-register`
  - **🎫 Lihat Riwayat Kunjungan** → `/history` (magic link)
- Info section: alamat perusahaan, jam operasional, kontak
- Footer: privacy, terms, help

**Purpose**: welcome + set expectation + drive to CTA

#### `/pre-register` — Form Registrasi

Lihat detail di [§6](#6-form-registrasi--field--validasi).

#### `/verify-email` — Email OTP

**Layout**:
- Title: **Masukkan Kode Verifikasi**
- Subtitle: "Kami telah kirim kode 6 digit ke `xxx@xxx.com`"
- 6-digit input (auto-focus, auto-tab)
- Countdown timer: **02:00** — expired
- Link: **Kirim Ulang Kode** (throttled, min 60 detik antara re-send)
- Button: **Verifikasi**

**Validation**:
- OTP harus 6 digit numeric
- Match dengan record di tabel `EmailOTP` (belum expired + belum used)
- Max 3 attempts → block 15 menit

#### `/success` — Confirmation

**Layout**:
- ✅ Success icon + Title: **Registrasi Berhasil!**
- Visit summary card:
  - Nama visitor
  - Tanggal & jam kunjungan
  - Host yang dituju
  - **QR Code** (embedded image, resolution 512×512)
- 3 opsi:
  - **📥 Download PDF Pass** (badge sementara)
  - **📧 Email QR ke saya** (sudah otomatis dikirim juga)
  - **📅 Add to Calendar** (ICS file download)
- Instruction: apa yang harus dilakukan saat tiba di lokasi

#### `/history` — Riwayat Kunjungan

Hanya bisa diakses via **magic link** yang dikirim ke email visitor:
- URL: `https://visitor.perusahaan.com/history?token=<hash>`
- Token = signed hash dengan expiry 24 jam
- Tampilkan list Visit terakhir 6 bulan + status
- Bisa **rebook** dari record lama (autofill data)

---

## 5. Email OTP Authentication

### 5.1. Tabel `visman_email_otp` (baru)

| Kolom | Data Type | Deskripsi |
|---|---|---|
| **OTPID** *(PK)* | Autonumber | PK |
| **Email** | Email | Email yang di-verify |
| **OTPHash** | Text | SHA-256 hash dari OTP (tidak simpan plain) |
| **CreatedAt** | DateTime | Timestamp buat |
| **ExpiresAt** | DateTime | 2 menit dari CreatedAt |
| **AttemptCount** | Number | Counter attempt (max 3) |
| **Status** | Choice | `Pending` / `Verified` / `Expired` / `Blocked` |
| **IPAddress** | Text | IP requester (untuk rate limit) |
| **UserAgent** | Text | Browser info |
| **SessionToken** | Text | Random token untuk link ke form data |

### 5.2. Flow F9 — Send Email OTP

**Nama**: `VM_F9_SendEmailOTP`

**Trigger**: Manual (dipanggil dari Power Pages via **Web API**)

**Input params**:
- `email` (string)
- `sessionToken` (string, generated di client)
- `ipAddress` (string)

**Steps:**

```text
1. [Rate limit check]
   - Query EmailOTP WHERE Email = @email AND CreatedAt > NOW() - 24h
   - IF count >= 3 → return error "Too many attempts, try tomorrow"

2. [Generate OTP]
   - random 6 digits (000000 - 999999)
   - hash = SHA-256(OTP + salt)

3. [Save to Dataverse]
   - Create EmailOTP record with hash, expires_at = NOW() + 2 min

4. [Compose email]
   - Subject: "Kode Verifikasi VisMan: {OTP}"
   - Body: HTML template with OTP prominently displayed
   - Include: expiry notice, warning "jangan share ke siapapun"

5. [Send via Outlook connector]

6. [Log to AuditLog]
   - EventType: "EMAIL_OTP_SENT"
   - Details: email (masked), IP, UserAgent

7. Return { success: true, expires_in: 120 }
```

### 5.3. Verify OTP (client-side)

Di halaman `/verify-email`:

```javascript
// JavaScript (Power Pages custom code)
async function verifyOTP() {
  const otp = document.getElementById('otp').value;
  const email = sessionStorage.getItem('email');
  const sessionToken = sessionStorage.getItem('sessionToken');
  
  const response = await fetch('/api/verify-otp', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, otp, sessionToken })
  });
  
  const result = await response.json();
  
  if (result.verified) {
    // Redirect to save form + trigger F2/F6
    window.location.href = '/success?visit_id=' + result.visitId;
  } else if (result.attempts >= 3) {
    showError('Too many wrong attempts. Blocked for 15 min.');
    document.getElementById('btnVerify').disabled = true;
  } else {
    showError(`Wrong code. ${3 - result.attempts} attempts remaining.`);
  }
}
```

Backend (Web API di Power Pages):

```text
[Endpoint: /_api/visman_email_otp/verify]
   ↓
1. Get EmailOTP record by Email + SessionToken (status=Pending)
2. IF not found OR expired → return { verified: false, error: "expired" }
3. Increment AttemptCount
4. Check hash = SHA-256(input_otp + salt)
5. IF match:
     - Status = "Verified"
     - Save Visitor + Visit ke Dataverse (dari session data)
     - Trigger F2 (generate QR)
     - Trigger F6 (send confirmation email)
     - Return { verified: true, visitId: ... }
   ELSE:
     - IF AttemptCount >= 3 → Status = "Blocked"
     - Return { verified: false, attempts: AttemptCount }
```

### 5.4. Cleanup Job

Buat Power Automate scheduled flow (harian jam 03:00):

```text
[Trigger: Schedule daily 03:00 WIB]
   ↓
[Delete EmailOTP records WHERE CreatedAt < NOW() - 7 days]
   → GDPR: don't retain unnecessary PII
```

---

## 6. Form Registrasi — Field & Validasi

### 6.1. Field List

**Section 1 — Visitor Info** (wajib)

| Field | Type | Required | Validation |
|---|---|---|---|
| Nama Lengkap | Text | ✅ | 3-100 chars, no special chars |
| Email | Email | ✅ | Valid format, disposable email domain blocked |
| Nomor HP | Phone | ✅ | Format Indonesia atau international (+xx) |
| Perusahaan / Institusi | Text | ⬜ | Max 100 chars |
| Nomor ID | Text | ✅ | KTP 16 digit / Passport A-Z0-9 |
| Tipe ID | Choice | ✅ | KTP / SIM / Passport |

**Section 2 — Visit Info** (wajib)

| Field | Type | Required | Validation |
|---|---|---|---|
| Tanggal Kunjungan | Date | ✅ | H+0 sampai H+30 (max 30 hari ke depan) |
| Estimasi Waktu Datang | Time | ✅ | Jam operasional 07:00-19:00 |
| Estimasi Durasi | Choice | ✅ | 30 min / 1 jam / 2 jam / 4 jam / seharian |
| Host / Karyawan yang Dituju | Lookup | ✅ | Dropdown dari Hosts table (filtered aktif) |
| Tujuan Kunjungan | Choice | ✅ | Meeting / Interview / Delivery / Maintenance / Other |
| Detail Tujuan | Multiline | ⬜ | Max 500 chars |

**Section 3 — Optional**

| Field | Type | Required | Validation |
|---|---|---|---|
| Foto (upload) | Image | ⬜ | Max 5 MB, JPG/PNG |
| Nomor Kendaraan | Text | ⬜ | Format plat Indonesia |
| Butuh Parking? | Yes/No | ⬜ | Info untuk building management |
| Bahasa Preferensi | Choice | ⬜ | ID/EN/ZH/JA/AR (default: dari browser locale) |
| Special Needs | Multiline | ⬜ | Wheelchair, translator, dll |

**Section 4 — Consent** (wajib)

- ☐ Saya menyetujui data pribadi diproses sesuai UU PDP No. 27/2022 dan [Privacy Policy](/privacy)
- ☐ Saya menyetujui [Terms & Conditions](/terms)
- ☐ (Opsional) Saya bersedia menerima email marketing dari perusahaan

### 6.2. Real-time Validation

Gunakan **HTML5 + JavaScript**:

```html
<input 
  type="email" 
  id="email"
  required
  pattern="[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$"
  data-validate-endpoint="/api/validate-email"
/>
```

```javascript
document.getElementById('email').addEventListener('blur', async (e) => {
  const email = e.target.value;
  // Cek disposable email
  const response = await fetch(`/api/validate-email?email=${email}`);
  const { valid, reason } = await response.json();
  if (!valid) {
    showError('email', reason);
  }
});
```

**Disposable email domain blocked** (partial list):
- `10minutemail.com`, `guerrillamail.com`, `mailinator.com`, `tempmail.plus`, `throwaway.email`

Simpan whitelist/blacklist di `AppConfig`:
- Key: `email_domain_blacklist`
- Value: JSON array

### 6.3. Progressive Enhancement

- Show/hide field berdasarkan pilihan:
  - "Tipe ID = KTP" → format input jadi `1234567890123456` (16 digit only)
  - "Tipe ID = Passport" → format alphanumeric
  - "Butuh Parking? = Yes" → tampil field "Nomor Kendaraan"
  - "Tujuan = Interview" → auto-set durasi = 2 jam

---

## 7. Anti-Spam & Rate Limiting

### 7.1. Layered Protection

| Layer | Tool | Purpose |
|---|---|---|
| **Layer 1: CDN** | Azure Front Door + WAF | DDoS, IP reputation, geo-block |
| **Layer 2: CAPTCHA** | Cloudflare Turnstile (invisible) | Bot detection, no UX friction |
| **Layer 3: Email OTP** | F9 (kita bangun) | Verify email ownership |
| **Layer 4: Rate limit** | Application logic | Per email, per IP |
| **Layer 5: Blacklist check** | Existing blacklist feature | Block known bad actors |

### 7.2. Rate Limits

| Metric | Limit | Action if Exceeded |
|---|---|---|
| Registration per **email** per 24 jam | 3 | Block registration, show msg |
| Registration per **IP** per hour | 10 | Block IP 1 jam |
| OTP request per **email** per 24 jam | 5 | Block OTP request |
| OTP verify attempt | 3 | Block OTP 15 menit |
| Concurrent registrations same email | 1 | Reject "already pending" |

### 7.3. CAPTCHA Integration

**Cloudflare Turnstile** (recommended, no cookie, GDPR-friendly):

```html
<div class="cf-turnstile" 
     data-sitekey="0x4AAAAAAA..." 
     data-callback="onTurnstileSuccess">
</div>

<script src="https://challenges.cloudflare.com/turnstile/v0/api.js" async></script>

<script>
function onTurnstileSuccess(token) {
  sessionStorage.setItem('turnstileToken', token);
  document.getElementById('btnSubmit').disabled = false;
}
</script>
```

Backend verification (di F9 SendOTP):
```text
Verify token dulu via API Turnstile:
  POST https://challenges.cloudflare.com/turnstile/v0/siteverify
  Body: { secret: <SECRET>, response: <token>, remoteip: <IP> }
  → success: true
```

### 7.4. Honeypot Field

Tambah **hidden field** yang bot biasanya isi tapi user tidak:

```html
<input type="text" name="website" style="display:none" tabindex="-1" autocomplete="off">
```

Backend logic:
```
IF request.website != "" → reject as bot (silent, return success without saving)
```

---

## 8. Security Consideration

### 8.1. OWASP Top 10 Mitigation

| Risk | Mitigasi di VisMan Portal |
|---|---|
| **A01 Broken Access Control** | Table Permissions per Web Role, no cross-tenant access |
| **A02 Cryptographic Failures** | HTTPS enforced, OTP di-hash SHA-256 + salt, TLS 1.3 |
| **A03 Injection** | Power Pages built-in ORM (no raw SQL), input sanitization di client + server |
| **A04 Insecure Design** | Threat modeling, defense in depth |
| **A05 Security Misconfiguration** | Follow Power Pages security baseline, disable debug in prod |
| **A06 Vulnerable Components** | Auto-update Power Pages runtime (Microsoft managed) |
| **A07 Authentication Failures** | OTP throttling, no password stored |
| **A08 Software & Data Integrity** | CSP (Content Security Policy), SRI for external scripts |
| **A09 Logging & Monitoring** | Full audit log di Dataverse + Application Insights |
| **A10 SSRF** | Power Pages tidak expose server-side fetch untuk user input |

### 8.2. Content Security Policy (CSP)

Set di Power Pages Site Settings:

```
Content-Security-Policy:
  default-src 'self';
  script-src 'self' https://challenges.cloudflare.com https://cdn.jsdelivr.net;
  style-src 'self' 'unsafe-inline' https://fonts.googleapis.com;
  font-src 'self' https://fonts.gstatic.com;
  img-src 'self' data: https:;
  frame-src https://challenges.cloudflare.com;
  connect-src 'self' https://*.dynamics.com;
  form-action 'self';
  base-uri 'self';
  frame-ancestors 'none';
```

### 8.3. Data at Rest

- Email OTP: hash-only, tidak simpan plaintext
- ID Number: encrypted column di Dataverse (via Column-level encryption, license Premium)
- Photo: signed URL dengan expiry 7 hari

### 8.4. GDPR / UU PDP Compliance

- ✅ Consent explicit + granular (marketing separate dari service)
- ✅ Privacy Policy accessible di footer setiap halaman
- ✅ Data Subject Request handling: form `/privacy-request` untuk akses/hapus data
- ✅ Cookie consent banner (default: essential only, opt-in analytics)
- ✅ Data retention policy visible (di privacy policy)

### 8.5. Threat Model Summary

**Threats identified:**

1. **Bot spam registration** → Turnstile + email OTP + rate limit
2. **Email harvesting** (attacker enumerate valid emails) → Same response untuk email valid/invalid (no distinction)
3. **Data exfiltration via portal** → Table Permissions strict, no bulk export
4. **Session hijacking** → Session token short-lived (15 min), HTTP-only cookie, SameSite=Strict
5. **Blacklisted person masuk via portal** → Server-side blacklist check saat submit
6. **Booking bombing** (competitor spam H-1 event) → Rate limit + admin dashboard untuk moderation

---

## 9. Integrasi dengan Dataverse & Flows

### 9.1. Data Flow saat Submit

```text
Portal /pre-register submit
   ↓
Client-side validation (HTML5 + JS)
   ↓
CAPTCHA verify (Turnstile)
   ↓
POST /_api/visman_email_otp (create OTP)
   ↓  ─────── F9 sends email ───────
User buka email → input OTP di /verify-email
   ↓
POST /_api/visman_email_otp/verify
   ↓
Backend:
  IF verified:
    1. Server-side blacklist check (query Blacklist table)
       IF hit HIGH → return error, don't save
    2. Create/Update record Visitors (upsert by email)
    3. Create record Visits (status = Scheduled)
    4. Trigger F2 (Generate QR)
    5. Trigger F6 (Send confirmation email)
   ↓
Return { visitId } → redirect ke /success
```

### 9.2. Existing Flow Updates

**F2 — Generate QR Code:**
- Sudah support Visit dari mana saja (Canvas / Kiosk / Portal)
- Add source field di Visit: `Source = "Portal"` untuk tracking
- **Tidak perlu update logic**

**F6 — Send Pre-registration Reminder:**
- Update template: kalau `Source = Portal` → include instruction spesifik untuk visitor
- Add link magic (untuk `/history`) di email footer
- Support bahasa sesuai `Visitors.PreferredLanguage`

**F1 — Notify Host on Check-in:**
- Tidak berubah (trigger saat check-in, bukan pre-reg)

### 9.3. Portal-specific Flow

**F10 — Portal Registration Post-Processing** (baru):

```text
[Trigger: Dataverse - new Visit with Source = "Portal"]
   ↓
[Notify Host (email only, low priority)]
   - "A new pre-registration for you: {visitor} on {date}"
   - Give option: Accept / Reject
   ↓
[If auto-approval enabled]:
   → Skip host approval, straight to F2 + F6
[Else]:
   → Wait for host response (7 day timeout)
   → If host reject → send apology to visitor
```

### 9.4. Sync Between Portal & Canvas Apps

- **Single Dataverse** = single source of truth
- Registrasi via portal → tampil di Canvas App **Scheduled Today**
- Saat visitor arrive → Receptionist / Kiosk check-in → status update di Dataverse → juga terlihat di portal `/history`

---

## 10. Custom Domain & SSL

### 10.1. DNS Configuration

Buat CNAME di DNS provider (Cloudflare / Route53 / etc):

```
Type:  CNAME
Name:  visitor
Value: visman-portal.powerappsportals.com
TTL:   3600
Proxy: Cloudflare Proxy (opsional, untuk WAF + CDN)
```

### 10.2. Setup di Power Pages

1. Portal Management → **Site Settings**
2. Add Custom Domain: `visitor.perusahaan.com`
3. Verify domain via TXT record atau HTTP file
4. Enable **Auto SSL** (managed cert, free, auto-renew 90 hari)
5. Enforce HTTPS redirect (HTTP → HTTPS 301)
6. Enable HSTS (Strict-Transport-Security header)

### 10.3. Multi-region CDN

Untuk performance visitor internasional:
- **Azure Front Door**: enable multi-region routing
- Cache static assets (CSS, JS, images) di edge
- Dynamic content (form submit) always ke origin (di data center Indonesia)

---

## 11. Deployment Steps

### 11.1. Prasyarat

- ✅ VisMan v1.0 sudah live di Dataverse
- ✅ Blacklist feature v1.1 sudah deployed (untuk server-side check di §9.1)
- ✅ Domain company siap untuk CNAME
- ✅ Cloudflare account (untuk Turnstile) atau Google reCAPTCHA account
- ✅ Legal team sudah review privacy policy & terms

### 11.2. Fase 1 — Setup Infra (2-3 hari)

1. Provisioning Power Pages site (§3)
2. Custom domain + SSL setup (§10)
3. Cloudflare Turnstile setup (site key + secret key)
4. Azure Front Door + WAF policy setup (opsional untuk enterprise)

### 11.3. Fase 2 — Build Pages (5-7 hari)

5. Buat 8 halaman sesuai sitemap (§4.1)
6. Design + branding (logo, warna, typography)
7. Form pre-registration dengan validation (§6)
8. Email OTP verification page (§5)
9. Success page dengan QR display

### 11.4. Fase 3 — Backend (2-3 hari)

10. Buat tabel `visman_email_otp` di Dataverse
11. Build Flow F9 (Send Email OTP)
12. Build Flow F10 (Portal post-processing)
13. Update F6 untuk multi-language email

### 11.5. Fase 4 — Integration & Testing (3-5 hari)

14. Wire up Web API di Power Pages ke Dataverse
15. Test end-to-end user flow (submit → OTP → verify → success)
16. Load test (simulasi 100 concurrent submissions)
17. Security test (OWASP Zap scan)
18. Multi-device test (mobile / desktop / tablet)

### 11.6. Fase 5 — Legal & Content (paralel, 3-5 hari)

19. Draft privacy policy specific untuk portal
20. Draft terms & conditions
21. Legal review + sign-off
22. FAQ content

### 11.7. Fase 6 — Soft Launch (1-2 minggu)

23. Deploy ke **UAT environment**
24. Invite 10-20 pilot user untuk trial
25. Collect feedback → iterate
26. Fix bugs

### 11.8. Fase 7 — Production Rollout

27. Deploy ke Prod
28. Comms plan:
    - Update signage di lobby dengan QR ke portal
    - Email announcement ke existing Host
    - Poster & flyer untuk vendor rutin
    - Update website perusahaan → link ke portal
29. Monitor daily untuk minggu pertama

### 11.9. Estimasi Total

**Timeline**: 4-6 minggu total (Fase 1-7)
**Effort**: ~25-35 person-days
**Cost estimasi**:
- Power Pages license: ~$200/bulan (anonymous capacity)
- Turnstile: FREE (Cloudflare)
- Custom domain SSL: FREE (managed by Power Pages)
- Azure Front Door (opsional): ~$50-200/bulan tergantung traffic

---

## 12. Monitoring & Observability

### 12.1. Metrics yang Dilacak

| Metric | Tool | Target |
|---|---|---|
| **Daily submissions** | Power Pages Analytics | Baseline vs anomaly |
| **Conversion rate** (landing → submit) | Analytics | > 30% |
| **Drop-off per step** (form → OTP → success) | Analytics | Identify friction |
| **OTP success rate** | Dataverse query | > 90% |
| **CAPTCHA challenge rate** | Turnstile dashboard | Detect bot surge |
| **Blacklist hit count** | Dataverse audit | Trend analysis |
| **Uptime** | Azure Monitor + Power Pages health | 99.5% |
| **API latency** | Application Insights | p95 < 500ms |

### 12.2. Alerts

Setup Azure Monitor alerts:

- 🚨 **High traffic spike** → 500 req/min → notify Ops (possible DDoS)
- 🚨 **Blacklist hit >5/hour** → notify Security
- 🚨 **OTP failure rate >50%** → notify IT (email service issue)
- 🚨 **Site uptime <99%** in 5 min → notify Ops
- 🚨 **CAPTCHA challenge >30%** → notify Security (bot attack likely)

### 12.3. Dashboard

Buat **Power BI page** khusus portal analytics:
- Traffic time-series
- Conversion funnel
- Geographic heatmap (by IP)
- Device breakdown (mobile vs desktop)
- Language usage distribution
- Top hosts requested
- Failed OTP attempts trend

Add sebagai page ke-6 di Power BI Dashboard existing.

---

## 13. Testing Checklist

### 13.1. Functional

- [ ] Landing page load < 2 detik di mobile 3G
- [ ] Form validation client-side (email format, phone format, etc)
- [ ] OTP email delivered < 30 detik
- [ ] OTP expire tepat 2 menit
- [ ] 3x wrong OTP → block 15 menit
- [ ] Re-send OTP throttled 60 detik
- [ ] Submit sukses → redirect ke `/success` dengan QR
- [ ] QR downloadable sebagai PDF
- [ ] Confirmation email dikirim ke visitor
- [ ] Visit tampil di Canvas App Front-Office `Scheduled Today`
- [ ] Repeat visitor (email sama) → history accessible via magic link

### 13.2. Cross-browser & Device

- [ ] Chrome (Windows, Mac, Android)
- [ ] Safari (Mac, iOS)
- [ ] Firefox
- [ ] Edge
- [ ] Samsung Internet
- [ ] Layout mobile portrait (iPhone SE 375px width)
- [ ] Layout tablet landscape

### 13.3. Multi-language

- [ ] ID → EN switch benar
- [ ] Semua string di-translate (tidak ada `[key]` yang bocor)
- [ ] Email confirmation dalam bahasa dipilih
- [ ] Date format sesuai locale

### 13.4. Security

- [ ] SQL injection attempt di form → sanitized
- [ ] XSS attempt (script di nama) → escaped
- [ ] CSRF token valid
- [ ] Direct API call tanpa CAPTCHA token → rejected
- [ ] Direct API call tanpa OTP verified → rejected
- [ ] Session cookie HttpOnly + Secure + SameSite=Strict
- [ ] Rate limit works: 10 req/min per IP → blocked
- [ ] Blacklisted person submit → server-side blocked

### 13.5. Load

- [ ] 50 concurrent submissions → all sukses
- [ ] 200 concurrent → degraded but no error (queueing)
- [ ] 500 concurrent → some fail gracefully, no crash

### 13.6. Accessibility (WCAG 2.1 AA)

- [ ] Keyboard navigation (tab order logis)
- [ ] Screen reader (NVDA/VoiceOver) → semua form field ada label
- [ ] Kontras warna >= 4.5:1
- [ ] Focus indicator visible
- [ ] Error message di-announce ke screen reader (aria-live)

---

## 📚 Dokumentasi Terkait

- [`../README.md`](../README.md) — Overview project
- [`ADMIN_GUIDE.md`](./ADMIN_GUIDE.md) — Setup end-to-end (akan diperluas untuk portal)
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) — §7 Integration Architecture
- [`BLACKLIST_MANAGEMENT.md`](./BLACKLIST_MANAGEMENT.md) — Integrasi blacklist check
- [`MULTI_LANGUAGE.md`](./MULTI_LANGUAGE.md) — i18n untuk portal
- [`POWER_AUTOMATE_FLOWS.md`](./POWER_AUTOMATE_FLOWS.md) — F9 & F10 baru
- [Microsoft docs — Power Pages fundamentals](https://learn.microsoft.com/en-us/power-pages/)
- [OWASP Top 10 2021](https://owasp.org/Top10/)
- [Cloudflare Turnstile docs](https://developers.cloudflare.com/turnstile/)

---

**Versi Dokumen**: 1.1
**Terakhir Diperbarui**: Agustus 2026
**Pemilik Dokumen**: Solution Architect & Security Officer
