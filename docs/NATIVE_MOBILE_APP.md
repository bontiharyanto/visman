# 📱 Native Mobile App — VisMan Mobile (iOS + Android)

> **Versi**: v2.0 Blueprint  
> **Status**: Design & Spec  
> **Owner**: VisMan Solution Architect  
> **Terkait**: [`ARCHITECTURE.md`](./ARCHITECTURE.md), [`COPILOT_BOT.md`](./COPILOT_BOT.md), [`FACE_RECOGNITION.md`](./FACE_RECOGNITION.md)

---

## 📚 Daftar Isi

1. [Overview & Objectives](#1-overview--objectives)
2. [Persona & Use Cases](#2-persona--use-cases)
3. [Tech Stack: React Native](#3-tech-stack-react-native)
4. [Arsitektur Aplikasi](#4-arsitektur-aplikasi)
5. [Design System & UI/UX](#5-design-system--uiux)
6. [Feature Modules](#6-feature-modules)
7. [Backend API](#7-backend-api)
8. [Authentication & Biometric](#8-authentication--biometric)
9. [Push Notifications](#9-push-notifications)
10. [Offline Mode & Sync](#10-offline-mode--sync)
11. [Native Integrations (Camera, QR, Face ID, Widget)](#11-native-integrations)
12. [Security & Privacy](#12-security--privacy)
13. [DevOps & CI/CD](#13-devops--cicd)
14. [App Store Submission](#14-app-store-submission)
15. [Analytics & Crash Reporting](#15-analytics--crash-reporting)
16. [Cost & Team Effort](#16-cost--team-effort)
17. [Testing Strategy](#17-testing-strategy)
18. [Deployment Roadmap](#18-deployment-roadmap)

---

## 1. Overview & Objectives

**VisMan Mobile** adalah **native mobile app** (iOS + Android) yang di-build dengan **React Native** (Expo bare workflow) — **bukan** Power Apps wrapper. Fokus utama: **Host** dan **Security Officer** yang butuh notifikasi realtime, biometric login, offline capability, dan mobile-optimized UX.

### 🎯 Business Objectives

| No | Objective | KPI Target |
|----|-----------|-----------|
| 1 | Reduce email/Teams notifications lag | Push < 3 detik dari trigger |
| 2 | Enable quick host approval on-the-go | 80% approve dari mobile |
| 3 | Security patrol dengan mobile access | 100% security uses app |
| 4 | Reduce reliance on desktop for Managers | 50% dashboard views via mobile |
| 5 | Extend VisMan reach beyond office | Available 24/7 anywhere |

### 🚫 Non-Goals (v2.0)

- ❌ Public visitor app (visitor pakai portal atau WhatsApp bot)
- ❌ Full receptionist app (canvas app existing sudah cukup)
- ❌ Windows Mobile / Web-only (mobile-first native)
- ❌ AR features (roadmap v2.1)
- ❌ Wearable app (Apple Watch, WearOS) — v2.1

### 🎨 Design Principles

1. **Mobile-first UX**: Not a scaled-down web app. Thumb-friendly, one-handed.
2. **Native performance**: 60fps animations, instant transitions.
3. **Offline-capable**: Kritikal flow bisa jalan tanpa internet.
4. **Privacy-first**: Biometric login, encrypted storage, minimum permissions.
5. **Accessible**: Full VoiceOver / TalkBack, dynamic type, high contrast.
6. **Battery-friendly**: Efficient background tasks, no polling.

---

## 2. Persona & Use Cases

### 👥 Persona Utama

| Persona | Frekuensi Pakai | Key Actions |
|---------|-----------------|-------------|
| **Host (Employee)** | Daily | Approve pre-reg, receive visitor arrival, extend visit |
| **Security Officer** | Every shift | Patrol log, blacklist check, incident report, emergency |
| **Manager** | Weekly | View dashboard, anomaly alerts, approvals |
| **Executive Assistant** | Daily | Pre-register on behalf, manage exec calendar |
| **Facility Manager** | On-demand | Meeting room updates, badge inventory |

### 📋 Top 20 Use Cases

#### For Host

| UC | Skenario | Priority |
|----|----------|----------|
| UC-M01 | Receive push: "Tamu Anda sudah arrive" | P0 |
| UC-M02 | Quick action from notification: "Coming" / "Delayed 5 min" | P0 |
| UC-M03 | View today's schedule (visitors) | P0 |
| UC-M04 | Approve pre-registration request | P0 |
| UC-M05 | Pre-register new visitor (mobile form) | P1 |
| UC-M06 | Extend visitor duration | P1 |
| UC-M07 | Cancel visit | P1 |
| UC-M08 | Chat with visitor via bot (WhatsApp/Teams) | P2 |
| UC-M09 | Directions to meeting room (offline map) | P2 |

#### For Security

| UC | Skenario | Priority |
|----|----------|----------|
| UC-M10 | Receive blacklist alert push | P0 |
| UC-M11 | View current visitor list (with photos) | P0 |
| UC-M12 | Manual check-in (kiosk down backup) | P0 |
| UC-M13 | Incident report with photo/voice | P1 |
| UC-M14 | Patrol log with GPS timestamp | P1 |
| UC-M15 | Emergency broadcast to team | P0 |

#### For Manager/Executive

| UC | Skenario | Priority |
|----|----------|----------|
| UC-M16 | View Power BI dashboard (mobile-optimized) | P1 |
| UC-M17 | View anomaly alerts (v1.2 integration) | P1 |
| UC-M18 | Approve escalated pre-registrations | P0 |
| UC-M19 | Widget: today's visitors count | P2 |
| UC-M20 | Deep link from email → open specific visit | P0 |

---

## 3. Tech Stack: React Native

### 🎯 Kenapa React Native?

| Criteria | React Native | Flutter | Native | MAUI |
|----------|--------------|---------|--------|------|
| Codebase | 1 (JS/TS) | 1 (Dart) | 2 (Swift+Kotlin) | 1 (.NET) |
| Performance | Very Good | Excellent | Excellent | Good |
| Native module access | Excellent | Excellent | Native | Good |
| Team availability (ID market) | High | Medium | High | Low |
| Ecosystem maturity | Excellent | Excellent | Excellent | Growing |
| M365/Azure integrations | Excellent (community) | Good | Excellent | Excellent |
| Time-to-market | 3-4 months | 3-4 months | 6-8 months | 4-5 months |
| **Selected** | ✅ | | | |

**Rasional**: React Native (Expo bare workflow) menyeimbangkan speed-to-market, cost, dan performa. Ekosistem besar, banyak library untuk M365/Entra ID, dan tim mobile lokal familiar.

### 🛠 Tech Stack Detail

| Layer | Technology | Version |
|-------|------------|---------|
| **Framework** | React Native | 0.80+ |
| **Build tool** | Expo (Bare workflow) | SDK 55+ |
| **Language** | TypeScript | 5.5+ |
| **State Management** | Zustand + React Query | latest |
| **Navigation** | React Navigation | 7+ |
| **UI Kit** | Tamagui (theme-able) OR NativeBase | latest |
| **Forms** | React Hook Form + Zod | latest |
| **HTTP Client** | Axios + React Query | latest |
| **Auth** | MSAL React Native | 3.x |
| **Push** | Expo Notifications + FCM/APNs | - |
| **Storage** | MMKV (encrypted) + expo-secure-store | latest |
| **DB (offline)** | WatermelonDB atau SQLite | latest |
| **Biometric** | expo-local-authentication | latest |
| **Camera/QR** | expo-camera + react-native-vision-camera | latest |
| **Maps** | react-native-maps (Google/Apple) | latest |
| **Charts** | Victory Native XL | latest |
| **Testing** | Jest + Detox (E2E) | latest |
| **Crash reporting** | Sentry | latest |
| **Analytics** | App Insights + Firebase Analytics | latest |

### 📦 Project Structure

```
visman-mobile/
├── src/
│   ├── api/               # Axios clients + React Query hooks
│   ├── auth/              # MSAL config, token management
│   ├── components/        # Reusable UI (Button, Card, Badge)
│   ├── features/          # Feature modules
│   │   ├── auth/
│   │   ├── home/          # Dashboard by role
│   │   ├── visitors/      # List, detail, approve
│   │   ├── preregister/   # Create pre-reg form
│   │   ├── security/      # Blacklist, patrol, incident
│   │   ├── notifications/ # Push handlers
│   │   └── settings/
│   ├── navigation/        # Stack + Tab navigator
│   ├── db/                # WatermelonDB models + sync
│   ├── i18n/              # i18next config (leverage v1.1)
│   ├── theme/             # Tamagui theme
│   ├── utils/             # Helpers, formatters
│   └── App.tsx
├── ios/                   # Native iOS project
├── android/               # Native Android project
├── assets/                # Icons, fonts, animations
├── __tests__/             # Jest unit tests
├── e2e/                   # Detox E2E tests
├── app.config.ts          # Expo config (dynamic per env)
├── eas.json               # EAS Build config
├── .env.dev / .env.uat / .env.prod
└── package.json
```

---

## 4. Arsitektur Aplikasi

### 🏗 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     MOBILE DEVICES                          │
│                                                             │
│  ┌────────────────┐          ┌────────────────┐            │
│  │   iOS App      │          │  Android App   │            │
│  │  (iOS 15+)     │          │  (API 26+)     │            │
│  └────────┬───────┘          └────────┬───────┘            │
│           └──────┬─────────────────────┘                    │
│                  │  (React Native shared code)              │
│                  ▼                                          │
│  ┌────────────────────────────────────────────┐             │
│  │  React Native App                          │             │
│  │  ├── UI Layer (Tamagui components)         │             │
│  │  ├── State (Zustand + React Query cache)   │             │
│  │  ├── Local DB (WatermelonDB, offline)      │             │
│  │  ├── Secure Store (biometric-guarded)      │             │
│  │  └── Native Modules (camera, biometric)    │             │
│  └────────────┬───────────────────────────────┘             │
└───────────────┼─────────────────────────────────────────────┘
                │ HTTPS + JWT
                ▼
┌─────────────────────────────────────────────────────────────┐
│              BACKEND FOR FRONTEND (BFF)                     │
│                                                             │
│  ┌─────────────────────────────────────────────────┐        │
│  │  Azure Functions / API Management (mobile-BFF)  │        │
│  │  ├── Auth middleware (Entra ID validation)      │        │
│  │  ├── Rate limiting                              │        │
│  │  ├── Request aggregation (batch API)            │        │
│  │  ├── Response shaping (mobile-optimized JSON)   │        │
│  │  └── Caching (Redis, 60s TTL for hot data)      │        │
│  └────────────┬────────────────────────────────────┘        │
└───────────────┼─────────────────────────────────────────────┘
                │
        ┌───────┴────────┬─────────────┬──────────────┐
        ▼                ▼             ▼              ▼
┌──────────────┐  ┌──────────────┐ ┌──────────┐ ┌────────────┐
│ Dataverse    │  │ Power        │ │ Azure    │ │ Notification│
│ Web API      │  │ Automate     │ │ Blob     │ │ Hub         │
│ (visitors,   │  │ (business    │ │ (visitor │ │ (FCM+APNs) │
│  visits,     │  │  flows)      │ │  photos) │ │             │
│  hosts...)   │  │              │ │          │ │             │
└──────────────┘  └──────────────┘ └──────────┘ └────────────┘
```

### 🎯 Why BFF Pattern?

- **Response shaping**: Dataverse returns bloated OData JSON → BFF trims to mobile-needed fields (reduce bandwidth ~70%)
- **Aggregation**: 1 mobile screen = 5 Dataverse queries → BFF combines into 1 call (reduce latency)
- **Version pinning**: Mobile app version 1.0 can call BFF v1, mobile 2.0 can call BFF v2 (backward compat)
- **Cross-cutting**: Auth, rate limit, telemetry, logging centralized
- **Native mobile push**: BFF triggers push via Azure Notification Hub (bukan direct dari Flow)

**BFF Tech**: **Azure Functions (Node.js/TypeScript)** — serverless, auto-scale, sinergi dengan mobile team's JS knowledge.

---

## 5. Design System & UI/UX

### 🎨 Design System: "VisMan Mobile"

**Foundation**:
- **Colors**: 
  - Primary: `#0078D4` (Microsoft blue, leverage v1.0 brand)
  - Success: `#107C10` (visitor arrived)
  - Warning: `#FCA000` (delayed)
  - Danger: `#D13438` (blacklist/emergency)
  - Neutral: `#605E5C` (secondary text)
- **Dark Mode**: Full support (auto + manual toggle)
- **Typography**: 
  - iOS: SF Pro Display + SF Pro Text
  - Android: Roboto (system)
  - Arabic: Noto Naskh Arabic (leverage v1.1)
- **Icons**: Lucide Icons React Native (consistent stroke)
- **Spacing scale**: 4-8-12-16-24-32-48-64 (Tamagui tokens)
- **Border radius**: 8 (card), 12 (button), 24 (avatar)

### 🖼 Key Screens

**Login Screen**
- Entra ID SSO button (primary)
- "Sign in with Face ID / Touch ID" quick access (after first login)
- Language toggle bottom
- Company logo top

**Home (Host)**
- Header: greeting + role badge
- Today's visitors card (list, tap for detail)
- Pending approvals section
- Quick action: "Pre-register" FAB (Floating Action Button)
- Bottom nav: Home | Visitors | Notifications | Profile

**Visitor Detail**
- Visitor photo (from face enrollment v1.2)
- Name, company, purpose
- Check-in status timeline
- Actions: Message | Extend | Cancel

**Pre-Register Form**
- Multi-step wizard (5 steps)
- Native pickers (date/time)
- Auto-complete visitor lookup (search from past visits)
- QR code preview after submit

**Notifications**
- Grouped by day
- Swipe actions: mark read / archive
- Rich notifications with visitor photo

**Security Dashboard**
- Live visitor count
- Blacklist alert banner (if any)
- Map view: current visitor locations (if enabled)
- Patrol checklist

**Emergency Screen**
- Big red button "SOS"
- Auto-share GPS location
- Quick call to Security office

### 🎬 Micro-interactions

- **Skeleton loaders**: for initial data fetch
- **Pull-to-refresh**: on lists
- **Swipe actions**: on notifications
- **Haptic feedback**: on approve/reject (native)
- **Animations**: react-native-reanimated 3+ (60fps)
- **Screen transitions**: shared element (Hero animations)

### ♿ Accessibility

- **VoiceOver / TalkBack**: All UI labeled
- **Dynamic Type**: Font scales with system settings
- **Color contrast**: WCAG AA (4.5:1 minimum)
- **Touch targets**: minimum 44×44 pt (iOS) / 48×48 dp (Android)
- **Reduce motion**: honor system preference
- **Screen reader hints**: "double tap to approve"

---

## 6. Feature Modules

### 🎯 Module 1: Authentication (MSAL)

**Flow**:
1. First launch → Entra ID SSO (MSAL browser-based)
2. Token acquired → save to secure store
3. Prompt: "Enable Face ID / Touch ID for faster login?"
4. Subsequent launches → biometric prompt → refresh token silently

**Fallback**:
- Passcode (device-level)
- "Sign in again" (full MSAL flow)

### 🎯 Module 2: Home Dashboard

**Content by Role** (dynamic layout):

| Role | Sections |
|------|----------|
| Host | Today's visitors, Pending approvals, Quick pre-reg |
| Security | Live visitors, Blacklist alerts, Patrol log, Incident report |
| Manager | Anomaly alerts, Daily summary, Approvals, Dashboard link |
| Receptionist | (redirect ke Canvas App, mobile has read-only) |

### 🎯 Module 3: Visitor Management

- **List**: infinite scroll, filter (today/upcoming/past), search
- **Detail**: full profile + timeline
- **Actions**: extend, cancel, message, print badge (via v1.2)

### 🎯 Module 4: Pre-Registration

Multi-step form:
1. Visitor info (name, email, company, phone)
2. Visit info (date, time, purpose, meeting room)
3. Additional (accompanying visitors, parking, dietary)
4. Consent (NDA if required)
5. Confirmation + submit → QR code shown

### 🎯 Module 5: Notifications

- **In-app inbox**: all notifications
- **Push handling**: deep link to relevant screen
- **Actions**: "Approve", "Coming", "Delayed" — from notification without opening app
- **Notification categories**: 
  - Visitor arrival (P0 — sound + badge)
  - Pre-reg approval request (P0)
  - Blacklist alert (P0 — critical, override DND)
  - Daily summary (P2 — silent)

### 🎯 Module 6: Security (Security role only)

- **Live visitor map**: current visitors + their locations (if opted in)
- **Blacklist tools**: search, add, review alerts
- **Incident report**: form with photo + voice memo + location
- **Patrol log**: checkpoints, GPS-verified

### 🎯 Module 7: Analytics (Manager role)

- Embedded Power BI (mobile-optimized)
- Anomaly alerts feed (from v1.2)
- Approval queue

### 🎯 Module 8: Settings

- Language switch (5 languages)
- Notification preferences (per category)
- Biometric toggle
- Data & Privacy (see privacy policy, delete data)
- About (version, build number, licenses)
- Sign out

---

## 7. Backend API

### 🎯 API Design: BFF (Backend for Frontend)

**Base URL**: `https://api-mobile.visman.company.com/v1`

**Authentication**: Bearer JWT (from Entra ID via MSAL)

**Content-Type**: `application/json`

### 📋 Key Endpoints

#### Auth

```
POST   /auth/refresh          # Refresh access token
POST   /auth/logout            # Revoke tokens
GET    /auth/me               # Current user profile + role
```

#### Visitors

```
GET    /visitors/today                   # Today's visitors (role-filtered)
GET    /visitors/upcoming                # Next 7 days
GET    /visitors/:id                     # Detail
POST   /visitors/preregister             # Create pre-reg
PATCH  /visitors/:id                     # Update (extend, cancel)
POST   /visitors/:id/checkout            # Manual check-out
GET    /visitors/search?q=...            # Search past visitors
```

#### Notifications

```
GET    /notifications                    # Inbox (paginated)
PATCH  /notifications/:id/read           # Mark read
POST   /notifications/register-device    # FCM/APNs token registration
DELETE /notifications/:id                # Delete
POST   /notifications/action             # Quick action (approve/reject)
```

#### Security

```
GET    /security/blacklist               # List blacklist
POST   /security/blacklist               # Add entry
GET    /security/alerts                  # Recent alerts (24h)
POST   /security/incident                # Report incident (multipart with photo)
POST   /security/patrol                  # Log patrol checkpoint
POST   /security/emergency               # Emergency broadcast
```

#### Analytics

```
GET    /analytics/summary                # Daily/weekly stats
GET    /analytics/anomalies              # Anomaly alerts (v1.2)
GET    /analytics/powerbi-embed          # Get embed token for PBI
```

#### Sync (Offline)

```
GET    /sync/pull?lastSyncTs=...         # Pull changes since last sync
POST   /sync/push                        # Push offline mutations
```

### 🎯 API Response Format

**Success**:
```json
{
  "success": true,
  "data": { ... },
  "meta": { "timestamp": "2026-08-01T09:00:00Z", "traceId": "..." }
}
```

**Error**:
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Visit date cannot be in the past",
    "details": { "field": "visitDate" }
  },
  "meta": { "traceId": "..." }
}
```

### 🚀 Performance Optimization

- **Compression**: Brotli/gzip
- **Field selection**: `?fields=id,name,arrivalTime` (avoid over-fetching)
- **Pagination**: cursor-based (`?cursor=xxx&limit=20`)
- **ETag / If-None-Match**: for caching
- **HTTP/2**: multiplex requests
- **Response cache**: Redis, 60s TTL for hot endpoints

---

## 8. Authentication & Biometric

### 🔐 Auth Flow

```
[First Launch]
    │
    ▼
Show "Sign in with Microsoft" button
    │
    ▼
MSAL browser flow → Entra ID login → consent
    │
    ▼
Access token + refresh token received
    │
    ▼
Save to Secure Store (biometric-protected via expo-secure-store)
    │
    ▼
Prompt: "Enable Face ID / Touch ID for faster login?"
    │
    ├── Yes → Enable biometric flag in Secure Store
    └── No → Skip
    │
    ▼
Navigate to Home

[Subsequent Launch]
    │
    ▼
Biometric enabled? 
    │
    ├── YES:
    │    Show Face ID / Touch ID prompt
    │    ├── Success → Silent token refresh → Home
    │    └── Fail 3× → Fallback to MSAL login
    │
    └── NO:
        Silent token refresh (if refresh token valid)
        ├── Success → Home
        └── Expired → MSAL login
```

### 🎯 MSAL Config

```typescript
import { PublicClientApplication } from '@azure/msal-react-native';

const msalConfig = {
  auth: {
    clientId: process.env.EXPO_PUBLIC_ENTRA_CLIENT_ID,
    authority: `https://login.microsoftonline.com/${TENANT_ID}`,
    redirectUri: 'msauth.com.company.visman://auth',
  },
  cache: {
    cacheLocation: 'localStorage',
  },
};

const msalInstance = new PublicClientApplication(msalConfig);

// Scopes needed
const scopes = [
  'openid',
  'profile',
  'offline_access',
  `${API_APP_ID_URI}/access_as_user`,   // Custom BFF scope
];
```

### 🔒 Biometric with expo-local-authentication

```typescript
import * as LocalAuthentication from 'expo-local-authentication';

async function biometricLogin(): Promise<boolean> {
  const hasHardware = await LocalAuthentication.hasHardwareAsync();
  const isEnrolled = await LocalAuthentication.isEnrolledAsync();
  
  if (!hasHardware || !isEnrolled) {
    return false;
  }
  
  const result = await LocalAuthentication.authenticateAsync({
    promptMessage: 'Login VisMan',
    fallbackLabel: 'Use passcode',
    disableDeviceFallback: false,
    cancelLabel: 'Cancel',
  });
  
  return result.success;
}
```

### 🎯 Token Storage

**iOS**: Keychain via `expo-secure-store`
**Android**: Encrypted SharedPreferences via `expo-secure-store` (with Keystore)

- Access token: 1 hour lifetime
- Refresh token: 90 days (Entra ID default)
- Silent refresh: 5 min before expiry

---

## 9. Push Notifications

### 🔔 Push Service: Azure Notification Hub

**Why Azure Notification Hub?**
- ✅ Cross-platform (FCM Android + APNs iOS + WNS Windows)
- ✅ Single API call → multi-device delivery
- ✅ Tag-based routing (per user, per role, per department)
- ✅ Rich content (images, actions)
- ✅ 10M free notifications/month

### 📋 Notification Categories

| Category | Trigger | Priority | Sound | Actions |
|----------|---------|----------|-------|---------|
| **VisitorArrived** | Flow F1 | High | Default | "Coming (5 min)", "Delayed (15 min)" |
| **PreRegRequest** | Flow F5 | High | Default | "Approve", "Reject" |
| **BlacklistAlert** | Flow F8 (v1.1) | CRITICAL | Alarm | "Acknowledge", "View" |
| **AnomalyAlert** | Flow F25 (v1.2) | Medium | Default | "View Details" |
| **DailySummary** | Flow F32 (daily 8am) | Low | Silent | - |
| **EmergencyBroadcast** | Flow F29 (v2.0) | CRITICAL | Alarm | Bypasses DND |

### 🎬 Rich Notification Example

**iOS (APNs)**:
```json
{
  "aps": {
    "alert": {
      "title": "🔔 Tamu Anda Sudah Arrive",
      "body": "John Doe dari Acme Corp. di lobby",
      "subtitle": "Meeting jam 14:00 di Ruang Anggrek"
    },
    "badge": 1,
    "sound": "default",
    "category": "VISITOR_ARRIVED",
    "mutable-content": 1
  },
  "visitor": {
    "id": "abc-123",
    "photoUrl": "https://storage.../photo.jpg",
    "arrivalTime": "2026-08-01T14:05:00Z"
  }
}
```

**Android (FCM)**:
```json
{
  "notification": {
    "title": "🔔 Tamu Anda Sudah Arrive",
    "body": "John Doe dari Acme Corp. di lobby",
    "image": "https://storage.../photo.jpg",
    "sound": "default",
    "click_action": "VISITOR_ARRIVED"
  },
  "data": {
    "visitId": "abc-123",
    "deepLink": "visman://visitors/abc-123"
  }
}
```

### 🎯 Deep Linking

**URL Scheme**: `visman://`
- `visman://visitors/:id` → Visitor detail screen
- `visman://approve/:visitId` → Approval screen
- `visman://emergency` → Emergency screen
- Universal Links (iOS) + App Links (Android) with fallback to web

### 🎬 Quick Actions from Notification

Notification actions handled by native code:
- **"Approve"**: calls `PATCH /visitors/:id { status: approved }` → toast confirmation
- **"Coming"**: calls `POST /visitors/:id/message { text: "Coming 5 min" }` → sends to visitor
- **"Delayed"**: prompt for minutes, then message

---

## 10. Offline Mode & Sync

### 🎯 Offline-First Features

Critical flows that MUST work offline:
- ✅ View today's visitors (cached)
- ✅ Read notifications history
- ✅ Create draft pre-registration (queue for sync)
- ✅ Log patrol checkpoints (queue for sync)
- ✅ View visitor detail (from cache)

**Requires online**:
- ❌ Real-time visitor status
- ❌ Approvals (need server confirmation)
- ❌ Emergency broadcast

### 🗄 Local Database: WatermelonDB

**Schema**:
```typescript
// db/schema.ts
export default appSchema({
  version: 1,
  tables: [
    tableSchema({
      name: 'visitors',
      columns: [
        { name: 'name', type: 'string' },
        { name: 'email', type: 'string' },
        { name: 'company', type: 'string' },
        { name: 'photo_url', type: 'string', isOptional: true },
        { name: 'sync_status', type: 'string' }, // synced | pending | error
        { name: 'server_id', type: 'string', isOptional: true },
        { name: 'created_at', type: 'number' },
        { name: 'updated_at', type: 'number' },
      ],
    }),
    tableSchema({
      name: 'visits',
      columns: [
        { name: 'visitor_id', type: 'string', isIndexed: true },
        { name: 'host_id', type: 'string' },
        { name: 'visit_date', type: 'number' },
        { name: 'status', type: 'string' },
        { name: 'sync_status', type: 'string' },
        { name: 'server_id', type: 'string', isOptional: true },
      ],
    }),
    tableSchema({
      name: 'notifications',
      columns: [
        { name: 'title', type: 'string' },
        { name: 'body', type: 'string' },
        { name: 'category', type: 'string' },
        { name: 'read', type: 'boolean' },
        { name: 'created_at', type: 'number' },
      ],
    }),
    tableSchema({
      name: 'sync_queue',
      columns: [
        { name: 'entity', type: 'string' },
        { name: 'operation', type: 'string' }, // create | update | delete
        { name: 'payload', type: 'string' }, // JSON
        { name: 'retry_count', type: 'number' },
        { name: 'created_at', type: 'number' },
      ],
    }),
  ],
});
```

### 🔄 Sync Strategy

**Pull sync** (server → local):
- On app open (foreground)
- On pull-to-refresh
- Every 5 min in foreground
- After push notification received

```typescript
async function pullSync() {
  const lastSync = await getLastSyncTimestamp();
  const changes = await api.get(`/sync/pull?lastSyncTs=${lastSync}`);
  
  await database.write(async () => {
    for (const change of changes.data) {
      await applyChange(change);
    }
  });
  
  await setLastSyncTimestamp(Date.now());
}
```

**Push sync** (local → server):
- Auto when connectivity restored
- Every 60s in background (if pending)
- Immediate when user submits

```typescript
async function pushSync() {
  const queue = await database.collections.get('sync_queue').query().fetch();
  
  for (const item of queue) {
    try {
      await api.post('/sync/push', JSON.parse(item.payload));
      await database.write(() => item.destroyPermanently());
    } catch (err) {
      if (item.retry_count > 5) {
        await handleSyncFailure(item);
      } else {
        await database.write(() => item.update(i => i.retry_count++));
      }
    }
  }
}
```

**Conflict resolution**:
- **Last-write-wins** (default)
- **Server-wins** for status changes (approvals, check-ins)
- **Merge** for editable fields (rare)

### 📡 Network Detection

```typescript
import NetInfo from '@react-native-community/netinfo';

NetInfo.addEventListener(state => {
  if (state.isConnected && state.isInternetReachable) {
    pushSync();
    pullSync();
  }
});
```

---

## 11. Native Integrations

### 📸 Camera & QR Scanning

**react-native-vision-camera**:
- QR code scan (for badge/pre-reg lookup)
- Photo capture (for incident report)
- Face capture (for face enrollment v1.2)

```typescript
import { Camera, useCameraDevice, useCodeScanner } from 'react-native-vision-camera';

function QRScanner({ onDetected }) {
  const device = useCameraDevice('back');
  
  const codeScanner = useCodeScanner({
    codeTypes: ['qr'],
    onCodeScanned: (codes) => {
      onDetected(codes[0].value);
    },
  });
  
  return <Camera device={device} isActive={true} codeScanner={codeScanner} />;
}
```

### 👤 Face ID / Touch ID (already covered in Section 8)

### 🌍 Location (for Patrol & Emergency)

**expo-location**:
- Foreground: user-initiated (patrol log, emergency)
- No background tracking (privacy)
- Precision: room-level (10m) sufficient

### 📅 Calendar Integration

**expo-calendar**:
- Add visit to host's calendar
- Optional (permission-gated)

### 📞 Phone Integration

- Deep link `tel:` for security calling
- SMS deep link for OTP fallback

### 🎨 iOS Widget

**iOS 16+ Interactive Widget**:
- Small: "Today: 5 visitors"
- Medium: List top 3 visitors + times
- Large: Full today's schedule

Built with **WidgetKit** (native Swift bridge from React Native).

### 🤖 Android Widget

**App Widget** via Glance API:
- Home screen widget: today's visitor count + next visit
- Refresh every 30 min or on push

### ⌚ Complications (v2.1 — Apple Watch)

Placeholder in v2.0 → post-v2.0.

---

## 12. Security & Privacy

### 🔒 Application Security

| Threat | Mitigation |
|--------|-----------|
| **Reverse engineering** | Code obfuscation (JS: metro-plugin-obfuscator, Native: iXGuard/DexGuard) |
| **Jailbreak / Root** | Detection library (jail-monkey), block sensitive actions on rooted devices |
| **Man-in-the-middle** | Certificate pinning (react-native-ssl-pinning) |
| **Tampering** | App integrity check (Play Integrity API + DeviceCheck iOS) |
| **Data-at-rest** | MMKV encrypted + expo-secure-store (Keychain/Keystore) |
| **Data-in-transit** | HTTPS + HSTS + TLS 1.3 |
| **Screen recording** | FLAG_SECURE Android + iOS screen recording detection |
| **Screenshots (sensitive)** | Block on visitor detail (privacy) |
| **Clipboard leakage** | No sensitive copy-to-clipboard |
| **Keyboard cache** | Disable auto-complete on sensitive fields |
| **Malicious deep links** | Validate deep link scheme + payload before action |
| **Weak biometric** | Require device passcode enrolled |

### 🛡 Runtime Application Self-Protection (RASP)

- Detect debugger attached
- Detect emulator (production build should refuse)
- Detect hooking (Frida)
- Certificate transparency check

### 📋 Privacy Compliance

**Data Collected**:
- User identity (from Entra ID)
- Device info (model, OS version, app version)
- Push token
- Location (only on-demand, patrol/emergency)
- Photos (incident, visitor)
- App usage analytics (anonymized)

**Data NOT Collected**:
- ❌ Contact list
- ❌ Photo library (only camera capture)
- ❌ Background location
- ❌ Advertising ID

**Privacy Manifest (iOS 17+)**:
- Declare data types + purposes
- Track "reason API" usage

**Google Play Data Safety**:
- Complete Data Safety form
- Provide privacy policy URL

### 🌏 Data Residency

- Backend: Southeast Asia (Singapore)
- Notification Hub: Southeast Asia
- Blob Storage: Southeast Asia
- App logs (Sentry): EU or SEA (configurable)

---

## 13. DevOps & CI/CD

### 🚀 CI/CD: EAS Build + GitHub Actions

**Environments**:
- **dev**: internal testing, hot reload, dev BFF
- **uat**: UAT testing, staging BFF
- **prod**: production, prod BFF, code signed

**Build Matrix**:
```yaml
# .github/workflows/mobile-ci.yml
name: Mobile CI
on:
  push:
    branches: [main, develop, 'feature/*']
  pull_request:

jobs:
  lint-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with: { node-version: '20' }
      - run: npm ci
      - run: npm run lint
      - run: npm run type-check
      - run: npm test -- --coverage

  build-android:
    runs-on: ubuntu-latest
    needs: lint-test
    if: github.event_name == 'push'
    steps:
      - uses: actions/checkout@v4
      - uses: expo/expo-github-action@v8
      - run: eas build --platform android --profile ${{ github.ref_name == 'main' && 'prod' || 'uat' }} --non-interactive

  build-ios:
    runs-on: macos-latest
    needs: lint-test
    if: github.event_name == 'push'
    steps:
      - uses: actions/checkout@v4
      - uses: expo/expo-github-action@v8
      - run: eas build --platform ios --profile ${{ github.ref_name == 'main' && 'prod' || 'uat' }} --non-interactive

  e2e-detox:
    runs-on: macos-latest
    needs: [build-ios]
    steps:
      - uses: actions/checkout@v4
      - run: npm ci
      - run: npm run detox:build:ios
      - run: npm run detox:test:ios
```

### 📦 EAS Build Profiles (`eas.json`)

```json
{
  "cli": { "version": ">= 12.0.0" },
  "build": {
    "dev": {
      "developmentClient": true,
      "distribution": "internal",
      "env": { "APP_ENV": "dev" }
    },
    "uat": {
      "distribution": "internal",
      "channel": "uat",
      "env": { "APP_ENV": "uat" },
      "ios": { "simulator": false },
      "android": { "buildType": "apk" }
    },
    "prod": {
      "channel": "prod",
      "env": { "APP_ENV": "prod" },
      "ios": { "resourceClass": "large" },
      "android": { "buildType": "aab" }
    }
  },
  "submit": {
    "prod": {
      "ios": { "appleId": "team@company.com", "ascAppId": "..." },
      "android": { "serviceAccountKeyPath": "./secrets/gplay-key.json" }
    }
  }
}
```

### 🔄 Over-the-Air (OTA) Updates

**Expo Updates** (EAS Update):
- JS-only changes → push instantly (no store review)
- Native changes → new build required
- Channel-based (dev/uat/prod)
- Rollback: revert to previous update version

**Update Strategy**:
- **Critical bug fix**: OTA push immediately
- **New feature**: bundle with next store release
- **Force update**: version check + block if outdated

---

## 14. App Store Submission

### 🍎 Apple App Store

**Requirements**:
- Apple Developer Program (USD 99/year)
- App name: "VisMan Mobile" (unique in App Store)
- Bundle ID: `com.company.visman`
- Icons: 1024×1024 + all sizes (generate via EAS)
- Screenshots: 6.7" (iPhone) + 12.9" (iPad if supporting)
- Privacy nutrition label (data collected, purposes)
- Privacy Manifest (`PrivacyInfo.xcprivacy`)
- Age rating: 4+
- Category: Business

**Review Process**:
- Typical 24-48 hours
- Common rejections: unclear login, missing test account, privacy issues
- Solution: internal enterprise distribution (skip App Store) — if company has Apple Developer Enterprise Program

### 🤖 Google Play Store

**Requirements**:
- Google Play Console (USD 25 one-time)
- App name, description
- Screenshots (min 2, max 8)
- Feature graphic 1024×500
- Icons: 512×512
- Content rating (IARC)
- Data Safety declaration
- Privacy policy URL
- Target API level: latest (Play policy)

**Distribution Options**:
- **Public Play Store**: full review + public
- **Internal testing**: fast (< 1 hour)
- **Managed Google Play (MDM)**: Intune-managed distribution — RECOMMENDED for enterprise VisMan

### 🏢 Enterprise MDM Distribution (Recommended for VisMan)

- **Microsoft Intune**: distribute via Company Portal (no public store)
- **Apple Business Manager (ABM)**: iOS enterprise distribution
- **Managed Google Play (MGP)**: Android enterprise
- **Benefits**:
  - Skip public store review
  - Auto-install for employees
  - Enforce policies (VPN, MFA, wipe)
  - No public visibility (VisMan internal-only)

### 📱 Distribution Strategy

| Audience | Method |
|----------|--------|
| Company employees | Intune Managed Distribution |
| BYOD employees | Company Portal (Intune) |
| Contractors | Enterprise MDM with device compliance |
| Public visitor | ❌ NOT distributed (use bot/portal instead) |

---

## 15. Analytics & Crash Reporting

### 📊 Analytics Stack

- **Application Insights** (Azure): backend + mobile bridge, correlate BFF ↔ mobile traces
- **Firebase Analytics** (Google): event tracking, funnels, cohorts
- **App Center Analytics** (Microsoft): backup/deprecated fallback
- **Sentry**: crash reports, performance monitoring, source maps

### 🎯 Events to Track

| Event | Purpose |
|-------|---------|
| `app_open` | DAU/MAU |
| `login_success` / `login_failure` | Auth conversion |
| `pre_reg_start` / `pre_reg_complete` | Funnel |
| `visitor_view` | Feature usage |
| `notification_open` | Push effectiveness |
| `notification_action` (approve/reject/coming) | Quick action adoption |
| `deep_link_open` | Deep link usage |
| `sync_error` | Offline reliability |
| `biometric_success` / `biometric_fail` | Auth UX |

### 💥 Crash Reporting

- Automatic capture (Sentry SDK)
- Source maps upload during build (readable stack traces)
- Release tagging (correlate crashes to app version)
- User context (id, role, device) — anonymized for privacy

**Alerts**:
- Crash-free session rate < 99% → alert to Slack
- Any crash affecting > 10 users in 1 hour → alert
- Critical severity crash (auth broken) → PagerDuty

---

## 16. Cost & Team Effort

### 💰 Development Cost Estimate

**One-time Development** (assumsi Indonesian rates):

| Role | Rate | Duration | Cost |
|------|------|----------|------|
| Mobile Lead (React Native) | IDR 30M/mo | 4 months | IDR 120M |
| Mobile Developer × 2 | IDR 20M/mo | 4 months | IDR 160M |
| Backend Developer (BFF) | IDR 25M/mo | 3 months | IDR 75M |
| UX Designer | IDR 20M/mo | 2 months | IDR 40M |
| QA Engineer | IDR 15M/mo | 3 months | IDR 45M |
| DevOps | IDR 25M/mo | 1 month | IDR 25M |
| **Subtotal Development** | | | **IDR 465M (~USD 30K)** |

**Recurring Monthly**:

| Item | Cost/Month |
|------|-----------|
| Apple Developer Program | USD 8.25 ($99/year) |
| Google Play Developer | USD 0 ($25 one-time paid) |
| EAS Build Production plan | USD 99 |
| Azure Notification Hub (Basic) | USD 10 (10M free tier covers most) |
| Azure Functions Consumption (BFF) | USD 50 (varies by usage) |
| Azure API Management Consumption | USD 100 |
| Sentry Team plan | USD 26 (5 seats) |
| App Center | Free (included in Azure) |
| **Total Recurring** | **~USD 300/month** |

### 🎯 Team Composition

**Ideal team** (4 months):
- 1 Mobile Lead
- 2 Mobile Developers
- 1 Backend Developer (BFF)
- 1 UX Designer (part-time)
- 1 QA Engineer (part-time)
- 1 DevOps (part-time)

**Alternative — Lean team** (6 months):
- 1 Mobile Lead
- 1 Mobile Developer
- Backend covered by existing Power Platform team
- Design from existing v1.0 brand

### 📊 ROI

| Value | Estimate |
|-------|----------|
| Faster host response (reduce visitor wait 5 min avg × 200 visits/day) | 16 hours/day = ~USD 3,000/mo staff time |
| Reduce email volume | ~USD 500/mo (Receptionist time) |
| Better security response (blacklist push) | Qualitative (risk mitigation) |
| Executive productivity (approve on-the-go) | Qualitative (high value) |
| **Estimated monthly value** | **~USD 3,500/mo** |

**Payback**: Dev cost USD 30K / 3.5K/mo = **~9 months breakeven**.

---

## 17. Testing Strategy

### 🧪 Test Pyramid

| Layer | Framework | Coverage Target |
|-------|-----------|-----------------|
| **Unit** | Jest + React Native Testing Library | > 80% |
| **Component** | Storybook + Chromatic (visual regression) | Key components |
| **Integration** | MSW (mock server) + React Query | Feature flows |
| **E2E** | Detox (iOS + Android) | Critical paths |
| **Performance** | Flashlight (React Native perf) | 60fps target |
| **Accessibility** | @testing-library + manual (VoiceOver/TalkBack) | WCAG AA |
| **Security** | MobSF (Mobile Security Framework) | OWASP MASVS L2 |

### 📋 Sample Test Cases

**TC-M01**: Login with Entra ID SSO
- Open app → tap Sign In → complete SSO → land on Home

**TC-M02**: Enable Face ID first time
- Post-login prompt → enable → next launch uses Face ID

**TC-M03**: Receive push notification
- Server pushes → notification appears → tap → deep link to visitor detail

**TC-M04**: Quick action from notification
- Push notification with "Approve" action → tap → API call → confirmation

**TC-M05**: Pre-register visitor (happy path)
- Home → FAB → fill form 4 steps → submit → success

**TC-M06**: Offline pre-registration
- Airplane mode → create pre-reg → queued locally
- Restore network → auto-sync → server-confirmed

**TC-M07**: Biometric fail fallback
- Face ID fail 3× → fallback to MSAL browser login

**TC-M08**: Language switching
- Settings → change to ZH → UI switches, notifications localized

**TC-M09**: Blacklist alert push (Security)
- Blacklist entry added → Security role user gets CRITICAL push → override DND

**TC-M10**: Emergency broadcast
- Security taps SOS → GPS shared → alert to all Security devices within 3s

**TC-M11**: Deep link from external email
- Email link `visman://visitors/abc` → opens app → visitor detail

**TC-M12**: Certificate pinning
- MITM proxy attempt → SSL handshake fails → app refuses connection

**TC-M13**: Jailbreak detection
- Run on jailbroken device → app refuses to launch OR limits functionality

**TC-M14**: Widget refresh
- iOS widget shows today's count → visitor arrives → widget updates within 30 min

**TC-M15**: OTA update
- Push OTA → next app launch → downloads + applies → hot restart

### 🎯 Acceptance Criteria

| Criteria | Target |
|----------|--------|
| Crash-free sessions | > 99.5% |
| App start time (cold) | < 2 seconds |
| Screen transition | < 300ms |
| API response P95 | < 1.5s (with cache) |
| Push notification delivery | < 3 seconds end-to-end |
| Offline mode reliability | 100% for critical flows |
| Accessibility (WCAG AA) | 100% compliance |
| Security (OWASP MASVS L2) | 100% compliance |
| App size (initial download) | < 30 MB per platform |

---

## 18. Deployment Roadmap

### 📅 v2.0 Native Mobile Roadmap (4 months)

**Month 1: Foundation**
- Week 1: Setup React Native + Expo, EAS Build, GitHub Actions CI
- Week 2: Design system implementation (Tamagui), i18n setup (5 languages)
- Week 3: MSAL integration + biometric flow
- Week 4: BFF (Azure Functions) scaffold + first endpoints (auth, /me, /visitors/today)

**Month 2: Core Features**
- Week 5: Home dashboard by role
- Week 6: Visitors list + detail + actions
- Week 7: Pre-registration multi-step form
- Week 8: Notifications (Azure Notification Hub, deep linking, quick actions)

**Month 3: Advanced Features**
- Week 9: Offline mode (WatermelonDB + sync)
- Week 10: Security module (blacklist, patrol, emergency, incident)
- Week 11: Analytics module (Power BI embed, anomaly alerts)
- Week 12: Widgets (iOS + Android)

**Month 4: Polish, Test, Ship**
- Week 13: E2E testing (Detox), accessibility audit, security review
- Week 14: Pilot with 10 users (each role), collect feedback
- Week 15: Bug fixes, performance optimization, store submission
- Week 16: Production rollout via Intune, monitoring, hyper-care

### 🚀 Rollout Plan

**Pilot (Week 14)**:
- 10 employees per role (Host, Security, Manager)
- Distribute via Intune UAT ring
- Daily standup with pilot users

**Phase 1 Rollout (Week 16)**:
- 200 employees (Hosts + Security)
- Intune Production ring
- Company-wide comms + training

**Phase 2 Rollout (Week 18)**:
- All 1000+ employees
- Executive briefing
- Feature discovery campaign (Teams announcement, intranet)

**Success Metrics (30 days post-launch)**:
- Adoption: > 70% eligible users
- Daily Active Users: > 50%
- Crash-free rate: > 99.5%
- CSAT: > 4.2 / 5
- Push notification open rate: > 40%

---

## 📖 References

- [React Native](https://reactnative.dev/)
- [Expo](https://docs.expo.dev/)
- [MSAL React Native](https://github.com/AzureAD/microsoft-authentication-library-for-js)
- [Azure Notification Hubs](https://learn.microsoft.com/azure/notification-hubs/)
- [WatermelonDB](https://watermelondb.dev/)
- [Tamagui](https://tamagui.dev/)
- [OWASP MASVS](https://mas.owasp.org/MASVS/)
- [Apple App Store Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Google Play Policy](https://play.google.com/about/developer-content-policy/)
- [VisMan ARCHITECTURE.md](./ARCHITECTURE.md)
- [VisMan COPILOT_BOT.md](./COPILOT_BOT.md) — shared bot integration
- [VisMan FACE_RECOGNITION.md](./FACE_RECOGNITION.md) — reuse face enrollment

---

**Blueprint Version**: v2.0.0 (Draft)  
**Last Updated**: 2026-08-01  
**Reviewers**: Solution Architect, Mobile Lead, Security, UX Lead, DevOps
