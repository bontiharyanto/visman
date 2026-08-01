# 🎙 Voice Command Kiosk — VisMan Voice Interface

> **Versi**: v2.0 Blueprint  
> **Status**: Design & Spec  
> **Owner**: VisMan Solution Architect  
> **Terkait**: [`CANVAS_APP_CHECKIN_KIOSK.md`](./CANVAS_APP_CHECKIN_KIOSK.md), [`MULTI_LANGUAGE.md`](./MULTI_LANGUAGE.md), [`COPILOT_BOT.md`](./COPILOT_BOT.md)

---

## 📚 Daftar Isi

1. [Overview & Objectives](#1-overview--objectives)
2. [Persona & Use Cases](#2-persona--use-cases)
3. [Arsitektur Voice Kiosk](#3-arsitektur-voice-kiosk)
4. [Azure Speech Service Setup](#4-azure-speech-service-setup)
5. [Wake Word Detection](#5-wake-word-detection)
6. [Voice Interaction Design (VUI)](#6-voice-interaction-design-vui)
7. [Multi-Language Voice](#7-multi-language-voice)
8. [Accessibility Compliance](#8-accessibility-compliance)
9. [Kiosk Hardware Requirements](#9-kiosk-hardware-requirements)
10. [Noise Handling & Robustness](#10-noise-handling--robustness)
11. [Privacy & Security](#11-privacy--security)
12. [Fallback & Coexistence dengan Touch](#12-fallback--coexistence-dengan-touch)
13. [Cost Estimation](#13-cost-estimation)
14. [Testing & Validation](#14-testing--validation)
15. [Deployment & Maintenance](#15-deployment--maintenance)

---

## 1. Overview & Objectives

**Voice Command Kiosk** adalah antarmuka suara **berdampingan dengan touch** (Full Alternative) di kiosk check-in VisMan. Pengguna bisa memilih interaksi via **voice** atau **touch** kapan saja — keduanya coexist.

### 🎯 Objectives

| No | Objective | KPI Target |
|----|-----------|-----------|
| 1 | Accessibility untuk visual/motor impaired | WCAG 2.2 AAA voice access |
| 2 | Hands-free check-in (tangan bawa barang) | 30% adoption |
| 3 | Faster check-in (tanpa mengetik) | Median 45 → 25 detik |
| 4 | Multi-language voice (ID/EN/ZH/JA/AR) | 5 languages |
| 5 | Better UX di kondisi tangan basah / sarung tangan | Complete without touching |

### 🚫 Non-Goals (v2.0)

- ❌ Voice biometric authentication (roadmap v2.1)
- ❌ Voice-only kiosk (touch tetap available)
- ❌ Bot conversational panjang (bot ada di [`COPILOT_BOT.md`](./COPILOT_BOT.md))
- ❌ Voice di mobile app (kiosk-focused)
- ❌ Custom neural voice/voice cloning brand mascot (post-v2)

### 🎨 Design Principles

1. **Voice + Touch coexist** — user bisa switch anytime, dalam 1 session
2. **Predictable feedback** — visual + audio + haptic (jika ada speaker & light bar)
3. **Short & structured** — max 2 kalimat per prompt, kalimat aktif
4. **Fail gracefully** — 2 STT error → auto-fallback ke touch
5. **Privacy visible** — indicator "Recording" light + on-screen icon
6. **Cultural adaptive** — Bahasa tone: formal (Anda), tapi tidak kaku

---

## 2. Persona & Use Cases

### 👥 Persona Utama

| Persona | Kebutuhan | Adopsi Voice |
|---------|-----------|--------------|
| **Visitor Regular** | Cepat, hands-free (bawa laptop bag) | Medium |
| **Visually Impaired Visitor** | Screen reader tidak cukup — full voice | High |
| **Motor Impaired Visitor** | Tidak bisa touch akurat (Parkinson, arthritis) | High |
| **Elderly Visitor** | Kesulitan touch layar, prefer suara | High |
| **Bilingual/Foreign Visitor** | Kesulitan baca aksara asing | Medium |
| **Non-Literate Visitor** | Tidak bisa baca | High |
| **Frequent Visitor (Delivery)** | Sudah hafal, ingin super cepat | High |

### 📋 Use Cases

| UC | Skenario | Voice Interaction |
|----|----------|-------------------|
| UC-V01 | Check-in dengan QR code | "Saya sudah pre-register, ini QR code" (scan QR) |
| UC-V02 | Walk-in check-in | "Saya walk-in, mau ketemu Alice di lantai 5" |
| UC-V03 | Ganti bahasa | "Change to English" / "Ganti bahasa Inggris" |
| UC-V04 | Cek jadwal | "Kapan meeting saya?" |
| UC-V05 | Check-out | "Saya mau check-out" |
| UC-V06 | Request bantuan | "Saya butuh bantuan" / "Panggil resepsionis" |
| UC-V07 | Emergency | "Tolong!" / "Emergency" |
| UC-V08 | Cetak ulang badge | "Cetak ulang badge saya" |
| UC-V09 | Cari toilet/room | "Di mana toilet?" / "Cara ke lantai 5?" |
| UC-V10 | Confirmation | "Ya" / "Konfirmasi" / "Setuju" |

---

## 3. Arsitektur Voice Kiosk

### 🏗 High-Level Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                     KIOSK HARDWARE (Windows 11)                  │
│                                                                  │
│  ┌─────────────┐   ┌──────────────┐   ┌─────────────────┐       │
│  │  Microphone │──▶│  Wake Word   │──▶│  Voice UI Layer │       │
│  │  Array      │   │  Detector    │   │  (Canvas App    │       │
│  │  (4-mic     │   │  (Porcupine  │   │   + Native      │       │
│  │  beamform)  │   │   / Custom)  │   │   Bridge)       │       │
│  └─────────────┘   └──────────────┘   └────────┬────────┘       │
│                                                 │                │
│  ┌─────────────┐   ┌──────────────┐            │                │
│  │  Speaker    │◀──│  TTS Player  │◀───────────┤                │
│  │  (Stereo)   │   │  (Cache +    │            │                │
│  │             │   │   Stream)    │            │                │
│  └─────────────┘   └──────────────┘            │                │
│                                                 │                │
│  ┌─────────────┐   ┌──────────────┐            │                │
│  │  LED Ring   │   │  Touchscreen │            │                │
│  │  (status)   │   │  (fallback   │            │                │
│  │             │   │   & visual)  │            │                │
│  └─────────────┘   └──────────────┘            │                │
└─────────────────────────────────────────────────┼────────────────┘
                                                  │ HTTPS
                                                  ▼
┌──────────────────────────────────────────────────────────────────┐
│              AZURE COGNITIVE SERVICES (Southeast Asia)           │
│                                                                  │
│  ┌───────────────────┐  ┌───────────────────┐                   │
│  │  Speech-to-Text   │  │  Text-to-Speech   │                   │
│  │  (Fast Transcription)│  │ (Neural Voices)│                   │
│  │  + Speech SDK     │  │                   │                   │
│  │  + Custom Model   │  │                   │                   │
│  │    (VisMan lex)   │  │                   │                   │
│  └───────────────────┘  └───────────────────┘                   │
│                                                                  │
│  ┌───────────────────┐  ┌───────────────────┐                   │
│  │  Language ID      │  │  Content Safety   │                   │
│  │  (auto-detect)    │  │  (profanity)      │                   │
│  └───────────────────┘  └───────────────────┘                   │
└──────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌──────────────────────────────────────────────────────────────────┐
│         COPILOT STUDIO / DIRECT LINE (Intent Router)             │
│  ├── Fast intents (check-in, check-out): direct → Flow           │
│  └── Complex query: forward → Copilot Bot (v2.0)                 │
└──────────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌──────────────────┐
                    │ Power Automate   │
                    │ + Dataverse      │
                    └──────────────────┘
```

### 🧩 Component Roles

| Layer | Component | Tech |
|-------|-----------|------|
| **Hardware** | 4-mic array, speaker, LED, touchscreen | Recommended: Elo I-Series 22" + Shure MXA310 array |
| **Wake Word** | On-device detection | Porcupine Wake Word (Picovoice) — offline |
| **STT** | Cloud | Azure Speech-to-Text (Fast Transcription API) |
| **TTS** | Cloud + edge cache | Azure Neural TTS (SSML supported) |
| **NLU** | Cloud | Copilot Studio (leverages v2.0 bot topics) OR Azure Conversational Language Understanding (CLU) |
| **UI** | Kiosk canvas app + native wrapper | Canvas App + Windows Native Speech Bridge |
| **Storage** | Session state | Dataverse (leverages existing) |

---

## 4. Azure Speech Service Setup

### 🚀 Provision Resource

```bash
# 1. Create Speech resource
az cognitiveservices account create \
  --name "visman-speech-prod" \
  --resource-group "rg-visman-prod" \
  --location "southeastasia" \
  --kind "SpeechServices" \
  --sku "S0" \
  --custom-domain "visman-speech-prod"

# 2. Get keys + endpoint
az cognitiveservices account keys list \
  --name "visman-speech-prod" \
  --resource-group "rg-visman-prod"

# Output:
# key1: xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# key2: yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy
# endpoint: https://southeastasia.api.cognitive.microsoft.com/
```

### 🎙 Speech-to-Text Configuration

**Fast Transcription API** (v2.0 default):
- Latency: < 500ms untuk utterance < 60 detik
- Streaming mode: partial results setiap 200ms
- Word-level timestamps

**Language Coverage** (leverage v1.1 5 bahasa):

| Language | Code | STT Model | TTS Neural Voice |
|----------|------|-----------|------------------|
| Indonesian | `id-ID` | `id-ID` | `id-ID-ArdiNeural` / `id-ID-GadisNeural` |
| English (US) | `en-US` | `en-US` | `en-US-AriaNeural` / `en-US-GuyNeural` |
| Chinese (Simplified) | `zh-CN` | `zh-CN` | `zh-CN-XiaoxiaoNeural` |
| Japanese | `ja-JP` | `ja-JP` | `ja-JP-NanamiNeural` |
| Arabic (MSA) | `ar-SA` | `ar-SA` | `ar-SA-ZariyahNeural` |

**Auto Language Detection**:
```
Speech SDK config:
  candidate_languages: ["id-ID", "en-US", "zh-CN", "ja-JP", "ar-SA"]
  detection_mode: Continuous   // real-time switching
  priority: id-ID (fallback default)
```

### 📝 Custom Speech Model (VisMan Lexicon)

Untuk boost akurasi pada istilah VisMan spesifik:

**Custom Vocabulary File** (`visman-lexicon.txt`):
```
VisMan
Bonti
QR code
pre-register
pre-registration
badge
check-in
check-out
lobby
resepsionis
lantai satu, lantai dua, ...
[nama-nama karyawan dari HR directory]
[nama-nama meeting room]
```

**Custom Pronunciation** (SSML lexicon):
```xml
<lexicon xmlns="http://www.w3.org/2005/01/pronunciation-lexicon" 
         alphabet="ipa" xml:lang="id-ID">
  <lexeme>
    <grapheme>VisMan</grapheme>
    <phoneme>vɪsmɛn</phoneme>
  </lexeme>
  <lexeme>
    <grapheme>Bonti</grapheme>
    <phoneme>bɔnti</phoneme>
  </lexeme>
</lexicon>
```

**Training Process**:
1. Upload 200+ audio samples dengan ground truth transcript
2. Include istilah-istilah spesifik VisMan
3. Train custom endpoint (~1-2 jam)
4. Evaluate Word Error Rate (target: < 8% vs baseline ~15%)
5. Deploy endpoint ke production

### 🔊 Text-to-Speech Configuration

**SSML untuk Natural Voice**:
```xml
<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="id-ID">
  <voice name="id-ID-GadisNeural">
    <mstts:express-as style="friendly" xmlns:mstts="http://www.w3.org/2001/mstts">
      <prosody rate="0%" pitch="+2%">
        Selamat datang di VisMan! 
        <break time="300ms"/>
        Silakan katakan <emphasis level="moderate">"pre-register"</emphasis> 
        untuk mendaftar tamu, atau <emphasis level="moderate">"check-in"</emphasis> 
        untuk langsung check-in.
      </prosody>
    </mstts:express-as>
  </voice>
</speak>
```

**TTS Caching Strategy**:
- Static prompts (welcome, menu, confirmation) → **pre-generated & cached** di kiosk local storage (offline capable)
- Dynamic prompts (nama tamu, jam meeting) → **streamed** dari Azure TTS
- Cache invalidation: 30 hari atau saat template berubah

---

## 5. Wake Word Detection

### 🎯 Wake Word: "Hey VisMan" (Recommended)

Alternative: "OK VisMan", "Halo VisMan"

### 🛠 Technology: Porcupine (Picovoice)

**Kenapa Porcupine?**
- ✅ Fully offline (no cloud, low latency ~50ms)
- ✅ Custom wake word (upload phrase → generate model)
- ✅ Cross-platform (Windows, Linux, RPi, Android)
- ✅ Very lightweight (~150KB model)
- ✅ Multiple wake words simultaneously (multi-language)
- ✅ Low false-positive rate (< 1 per 10 hours)
- ⚠️ Berbayar (~USD 100/kiosk/tahun untuk commercial)

**Alternative jika budget ketat**:
- **Azure Speech SDK KeywordRecognizer** (built-in, free, tapi keyword model harus di-train Microsoft custom = butuh 12 jam audio)
- **openWakeWord** (open source, free, akurasi lebih rendah)

### 🎬 Wake Word Flow

```
State: LISTENING_FOR_WAKE (idle, mic active)
  │
  │ User: "Hey VisMan"
  │
  ▼
Porcupine detects → confidence > 0.7
  │
  ▼
State: WAKE_DETECTED
  ├── LED ring: pulse blue
  ├── Screen: "🎙 I'm listening..."
  ├── Play sound: soft "ding"
  │
  ▼
State: STT_STREAMING (Azure STT active for max 8 seconds)
  │
  │ User: "Saya mau pre-register"
  │
  ▼
STT result received (with 500ms silence detection)
  │
  ▼
State: PROCESSING (send to NLU)
  ├── LED ring: rotating cyan
  ├── Screen: "..."
  │
  ▼
State: RESPONDING (TTS playback)
  ├── LED ring: solid green
  ├── Screen: transcript + response text (WCAG)
  │
  ▼
Back to LISTENING_FOR_WAKE (jika session end)
  ATAU
State: CONVERSATIONAL (continuous listening, tanpa wake word, 60s timeout)
```

### 🔇 Push-to-Talk Mode (Alternative)

Untuk lingkungan sangat noisy → wake word disable, gunakan tombol:
- Physical button di kiosk ("Press to speak")
- Atau on-screen large button
- User tap → mic aktif langsung → STT

---

## 6. Voice Interaction Design (VUI)

### 🎨 VUI Principles

1. **Prompt design**: Question form, singkat, jawaban dibimbing
   - ❌ "Silakan berikan detail visit Anda"
   - ✅ "Tamu Anda siapa? Bilang nama saja."

2. **Confirmation critical actions**:
   - Selalu confirm sebelum submit (pre-reg, cancel)
   - ✅ "Konfirmasi: John Doe, besok jam 2 siang. Bilang 'ya' atau 'tidak'."

3. **Progress feedback**:
   - Setiap step user tahu di mana:
   - ✅ "Langkah 2 dari 4: siapa nama tamu Anda?"

4. **Barge-in support**:
   - User bisa interrupt bot mid-sentence
   - Auto-cancel TTS saat STT detects speech

5. **Silent timeout**:
   - No response 5s → re-prompt sekali
   - Still no response 10s → auto-fallback ke touch

### 📜 Sample VUI Script — Walk-in Check-in

```
🔊 Bot: "Selamat datang di [Company]. Silakan bilang 'pre-register' 
         atau 'walk-in'."

👤 User: "Walk-in"

🔊 Bot: "Baik, walk-in. Siapa nama Anda?"

👤 User: "John Doe"

🔊 Bot: "John Doe. Ejaan JOHN DOE, benar? Bilang 'ya' atau 'tidak'."
        [Screen shows: "JOHN DOE" — user can also tap Yes/No]

👤 User: "Ya"

🔊 Bot: "Anda mau ketemu siapa?"

👤 User: "Alice Wonderland"

🔊 Bot: "Ada 2 karyawan bernama Alice: Alice Wonderland di Marketing, 
        atau Alice Smith di Engineering. Yang mana?"
        [Screen shows: 2 cards for touch selection]

👤 User: "Yang di Marketing"

🔊 Bot: "Alice Wonderland dari Marketing. Saya kirim notifikasi ke Alice 
        sekarang. Sambil menunggu, silakan lihat kamera untuk foto badge."
        [Screen: countdown 3-2-1, camera capture]

🔊 Bot: "Badge Anda sedang dicetak. Silakan ambil di printer sebelah kanan. 
        Terima kasih!"
        [LED green solid, badge prints]
```

### 🎛 Intent Slots

Setiap topic memiliki **slots** yang harus di-fill:

| Topic | Required Slots | Optional Slots |
|-------|----------------|----------------|
| Walk-in check-in | visitor_name, host_name | company, purpose |
| Pre-registered check-in | qr_code OR (name + booking_ref) | - |
| Cancel visit | visit_id OR (visitor_name + date) | reason |
| Change language | new_language | - |
| Emergency | emergency_type | location |

**Slot Filling Strategy**:
- **Directed**: Bot ask 1 slot at a time (safest untuk voice)
- **Mixed-initiative**: User bisa provide multiple slots di 1 turn
  - "Saya John Doe mau ketemu Alice di Marketing besok jam 2"
  - → Extract: name=John Doe, host=Alice Marketing, date=besok, time=14:00
- **Confirmation**: Slot-by-slot ATAU final all-at-once

### 🎨 Multimodal Feedback

| State | LED Ring | Screen | Audio | Haptic |
|-------|----------|--------|-------|--------|
| Idle | Off / slow breathing white | Attract loop | Silent | - |
| Wake detected | Pulse blue | "🎙 Listening..." | Soft "ding" | - |
| STT streaming | Solid blue | Live transcript | Silent | - |
| Processing | Rotating cyan | "..." | Silent | - |
| Responding (TTS) | Solid green | Response text | Voice | - |
| Success | Green pulse | ✅ Confirmation | "Success" chime | Vibrate 1x |
| Error | Amber pulse | ⚠️ Error text | "Try again" | Vibrate 2x |
| Emergency | Red flash + siren | Emergency screen | Alarm | Vibrate long |

---

## 7. Multi-Language Voice

### 🌐 Language Selection Strategy

**Auto Language Detection (LID)** saat user pertama bicara:
```
Speech SDK:
  auto_detect_source_language: true
  candidate_languages: ["id-ID", "en-US", "zh-CN", "ja-JP", "ar-SA"]
  
Result includes: detected_language
```

**Explicit switch**:
- Voice: "Change to English", "Ganti bahasa Inggris", "英文", "日本語"
- Touch: language flag di top-right layar
- Auto detect from face (v2.1) — passenger language hint

### 🎤 Voice Selection per Language

| Language | Voice (Female) | Voice (Male) | Fallback |
|----------|----------------|--------------|----------|
| id-ID | GadisNeural | ArdiNeural | (default: Gadis) |
| en-US | AriaNeural (Chat style) | GuyNeural | (default: Aria) |
| zh-CN | XiaoxiaoNeural | YunyangNeural | - |
| ja-JP | NanamiNeural | KeitaNeural | - |
| ar-SA | ZariyahNeural | HamedNeural | - |

**Configurable per Kiosk**: admin bisa pilih default voice + gender preference.

### 📖 Language-Specific Considerations

**Bahasa Indonesia**:
- Formal tone default ("Anda", "Silakan")
- Number reading: "dua ratus empat puluh tiga" atau "dua empat tiga"
- Support code-switching (ID + EN campur) — sering di kalangan urban

**Chinese (zh-CN)**:
- Simplified script di layar
- Tone accuracy critical (拼音 pinyin STT)
- Number reading: 万 (10K), 亿 (100M) conventions

**Japanese (ja-JP)**:
- Politeness level: keigo (ですます形) untuk formal
- Katakana untuk nama asing (visitor foreign names)
- Time: 「午前9時」 vs 「9AM」

**Arabic (ar-SA)**:
- MSA (Modern Standard Arabic) untuk voice — bukan dialect
- RTL text di layar (leverage v1.1 CSS)
- Number reading: eastern Arabic numerals vs western

### 🔄 Translation Fallback

Jika user bicara di bahasa **tidak di-support** (mis. Spanish, Vietnamese):
1. STT deteksi language (fallback ke `en-US`)
2. Confidence rendah → Bot say (dalam EN + ID + ZH): "Sorry, I don't support your language. Please try English, Indonesian, or ask receptionist."
3. Auto-highlight "Request Help" button di layar

---

## 8. Accessibility Compliance

### ♿ WCAG 2.2 AAA Voice Compliance

| Guideline | Compliance |
|-----------|-----------|
| **1.1.1 Non-text Content** | ✅ All UI elements have voice equivalent |
| **1.2.5 Audio Description (AAA)** | ✅ Screen descriptions available |
| **1.3.1 Info & Relationships** | ✅ Voice + visual state matched |
| **2.1.1 Keyboard** | ✅ Voice can navigate all screens |
| **2.5.5 Target Size (AAA)** | ✅ Voice bypasses touch target size |
| **3.3.3 Error Suggestion** | ✅ Voice error + suggestion + retry |
| **4.1.2 Name/Role/Value** | ✅ ARIA labels + voice equivalents |

### 🧑‍🦯 Visually Impaired Support

- **Screen reader compatibility**: Voice UI juga expose ARIA tree (NVDA, JAWS, VoiceOver, TalkBack)
- **Verbal navigation**: "Read screen", "Next option", "Go back"
- **Audio orientation**: Bot describes layout on request: "Ada 4 tombol: pre-register, check-in, help, dan bahasa"
- **High contrast**: LED ring color-blind safe (blue + orange primary, tidak red-green only)
- **Voice-guided QR scan**: "Angkat QR code di depan kamera. Kamera ada di atas layar. Saya beritahu saat sudah terbaca."

### 🦻 Hearing Impaired Support

- Voice bot **not required** — full touch alternative
- Transcript **selalu visible** di layar (live captions)
- Vibration feedback (haptic) untuk konfirmasi
- Visual alert (LED flash) untuk emergency

### 🖐 Motor Impaired Support

- **Voice complete flow** — tanpa touch sama sekali possible
- **Extended silence timeout** (default 5s → configurable 15s)
- **Slow-speech mode**: Bot bicara 20% lebih lambat jika detect struggle
- **Repeat command**: "Ulangi", "Say again" — bot ulangi last prompt

### 👴 Elderly-Friendly Adjustments

- Voice pitch lebih dalam (calming)
- Slightly slower default speech rate
- Simpler vocabulary (avoid jargon)
- Longer pauses between sentences

---

## 9. Kiosk Hardware Requirements

### 🖥 Recommended Configuration

| Component | Spec | Vendor/Model |
|-----------|------|--------------|
| **Kiosk PC** | Intel i5 8th gen+, 8GB RAM, 256GB SSD, Windows 11 IoT Enterprise | Elo I-Series 22" AiO |
| **Display** | 22" touchscreen, 1080p, anti-glare | (built-in) |
| **Microphone** | 4-mic array with beamforming | Shure MXA310 (ceiling) OR ReSpeaker Mic Array v2.0 |
| **Speaker** | Stereo 2x 5W, front-facing | (integrated or external) |
| **Camera** | 1080p webcam (for face recognition v1.2 + QR) | Logitech Brio |
| **QR Scanner** | Alt jika kamera lambat | Zebra DS9308 |
| **LED Ring** | 12-24 RGB LEDs (WS2812B) | ReSpeaker LED ring |
| **Badge Printer** | Zebra ZC300 (leveraging v1.2) | (existing) |
| **Network** | Ethernet (primary) + WiFi (backup) | - |
| **UPS** | 30-min backup | APC Back-UPS |

### 🎤 Microphone Placement

**Best practice**:
- Beamform mic array pointing to user position (60cm - 100cm dari layar)
- Ceiling mic ideal untuk lobby tinggi > 3m
- Avoid HVAC vents & speakers (echo)
- Test SNR (Signal-to-Noise Ratio) > 15 dB

### 🔊 Speaker Placement

- Front-facing, di bawah layar
- Volume: adjustable, default 70 dB @ 1m distance
- Do not aim langsung ke mic (feedback loop)

### 💡 Environmental Requirements

- **Ambient light**: 200-500 lux (for camera visibility)
- **Ambient noise**: < 60 dB (comfortable conversation)
- **Temperature**: 18-25°C (kiosk operating temp)
- **Humidity**: 40-70%

---

## 10. Noise Handling & Robustness

### 🔊 Noise Environment Categories

| Env | Noise Level | Strategy |
|-----|-------------|----------|
| Quiet office lobby | < 45 dB | Standard mode |
| Busy corporate lobby | 45-65 dB | Beamform + noise suppression |
| Airport-like lobby | 65-80 dB | Push-to-talk + noise cancel |
| Very noisy > 80 dB | > 80 dB | Voice disabled, touch only |

### 🎛 Noise Suppression Techniques

**Client-side (real-time)**:
- **Beamforming**: 4-mic array pinpoint user direction
- **Acoustic Echo Cancellation (AEC)**: hilangkan speaker echo dari mic input
- **Automatic Gain Control (AGC)**: normalize volume
- **Voice Activity Detection (VAD)**: hanya kirim ke cloud saat ada speech

**Cloud-side (Azure Speech)**:
- Built-in noise reduction (Speech SDK `AudioConfig`)
- Custom Speech Model dengan noisy training data (augment)

### ⚠️ Handling Concurrent Voices

Jika 2 orang bicara bersamaan di kiosk:
- STT confidence akan rendah (mixed speech)
- Bot: "Maaf, saya kurang jelas. Bisa satu orang saja yang bicara?"
- Beamform mic prioritize suara yang paling depan

### 🛡 Robustness Testing

Test suite dengan noise samples:
- White noise 40/50/60/70 dB
- Crowd babble (recorded lobby)
- HVAC hum
- Music background (elevator music)
- Foreign language chatter (bystander conversation)

Target: **Word Error Rate < 15% at 60 dB ambient noise**.

---

## 11. Privacy & Security

### 🔒 Privacy Principles

1. **Transparency**: Selalu ada visual indicator saat mic aktif
   - LED ring blue = listening
   - Screen icon 🎙 = recording
2. **Consent**: First-time user acknowledgment (touch screen "I agree")
3. **Minimization**: Store audio hanya jika diperlukan (default: transcript only)
4. **Retention**: 
   - Audio: **0 hari** (real-time processing, no persist)
   - Transcript: **7 hari** (untuk debugging), lalu auto-delete
   - Session log: 30 hari (leverage `visman_bot_session` dari [`COPILOT_BOT.md`](./COPILOT_BOT.md))

### 🎙 Audio Recording Policy

**Default**: **NO AUDIO PERSISTED**
- Speech SDK streams audio → Azure STT
- Transcript received → audio buffer discarded
- No local recording

**Exception**: 
- Emergency (T12) → 30 sec pre/post recorded (untuk investigation)
- User explicit opt-in ("Record for training") — untuk improve Custom Speech Model
- Retention emergency audio: 90 hari, encrypted at rest, access-controlled

### 🛡 Compliance UU PDP + GDPR

**Consent Flow (First Time)**:
```
🖥 Kiosk display:
   "Untuk pengalaman voice, kami akan memproses suara Anda via 
    Azure (Microsoft) di Southeast Asia. Suara tidak disimpan, 
    hanya transkrip untuk 7 hari."
   
   [Setuju & Lanjut Voice]  [Tidak, Gunakan Touch]

Jika Setuju:
- Save consent record di visman_consent table
- Consent valid 90 hari
- Re-prompt jika kadaluarsa
```

**Right to Erasure**:
- User bisa request: "Hapus data saya"
- Bot: verify identity → delete transcripts + session logs
- Kompliance: response < 24 jam per UU PDP

**Data Residency**:
- Azure Speech Service di **Southeast Asia** (Singapore)
- No cross-border transfer
- Compliance report tersedia (Azure Trust Center)

### 🚫 Voice Anti-Abuse

**Profanity Filter**:
- Azure Content Safety pada transcript
- Detect: hate speech, sexual, violence, self-harm
- Action: bot deflect politely, log incident, alert security jika berulang

**Repeated Abuse**:
- 3 profanity incidents in 1 hour → auto-lock voice for that kiosk 10 minutes
- Physical security patrol alert

**Voice Spoofing** (v2.1):
- Anti-replay (unique challenge token in audio)
- Speaker verification (compare voiceprint)

---

## 12. Fallback & Coexistence dengan Touch

### 🔄 Voice + Touch Coexistence

**Design principle**: **Every voice action has touch equivalent, and vice versa.**

**Kapan auto-fallback ke touch?**
- STT confidence < 0.5 dua kali berturut
- Silent timeout (no voice detected 10s)
- User explicit: "Gunakan touch"
- Noise level > 80 dB
- Voice service outage (Azure down)

**Kapan promote voice?**
- User accessible feature detected (screen reader on)
- User idle di layar 5 detik tanpa touch → prompt "Say 'hey VisMan' or tap to start"

### 🎬 Coexistence Flow Example

```
[Voice attempt]
User: "Walk-in check-in"
Bot: "Siapa nama Anda?"
User: (silent 10s)

Bot: "Sepertinya saya tidak dengar. 
      Mau ketik di layar saja, atau coba lagi?"

[Screen shows: 
  - Large keyboard 
  - "Try Voice Again" button
  - "Call Receptionist" button
]

User: (taps keyboard) → types "John Doe"

Bot: (voice + screen text) "Terima kasih John. 
      Bisa lanjut voice atau tetap ketik saja."
```

### 🚨 Emergency Fallback

Jika **Azure Speech Service outage** > 60 detik:
1. Kiosk masuk mode "Touch Only"
2. LED ring: purple (indicator degraded mode)
3. Banner di layar: "Voice sedang maintenance, silakan gunakan touch"
4. Auto-restore saat service kembali

**Monitoring**:
- Health check ping ke Azure Speech setiap 60 detik
- Log ke Application Insights
- Alert ke ops team jika > 5 min outage

---

## 13. Cost Estimation

### 💰 Monthly Cost (1 kiosk, ~300 voice interactions/day)

| Component | Unit Cost | Volume | Cost |
|-----------|-----------|--------|------|
| **Azure STT Standard** | $1.00 / audio hour | ~9K interactions × 20s = 50 hours | $50 |
| **Azure Custom Speech** | $2.10 / audio hour | Same 50 hours | $105 |
| **Azure Neural TTS** | $16 / 1M characters | ~9K interactions × 100 chars = 900K chars | $14.40 |
| **Azure Language ID** | $2.50 / 1000 requests | 9K requests | $22.50 |
| **Content Safety** | $0.75 / 1000 requests | 9K requests | $6.75 |
| **Porcupine Wake Word** | $100/year per device | Per kiosk | $8.33 |
| **Bandwidth** | Included in Azure | - | $0 |
| **Kiosk hardware amortization** | $3000 / 3 years / 12 mo | Per kiosk | $83 |
| **Total per kiosk** | | | **~$290/month** |

### 📊 Scale Costs

| Number of Kiosks | Monthly Cost | Annual Cost |
|------------------|--------------|-------------|
| 1 | $290 | $3,480 |
| 5 | $1,450 | $17,400 |
| 10 | $2,900 | $34,800 |
| 25 | $7,250 | $87,000 |

### 💡 Cost Optimization

- **Skip Custom Speech** if baseline accuracy sufficient: save $105/kiosk/month
- **TTS Caching**: pre-generate static prompts → reduce API calls 60%
- **Batch STT**: (not applicable for realtime, but for feedback/training)
- **Regional deployment**: SEA endpoint cheaper than East US

### 📈 ROI

| Value Driver | Estimated Value/month |
|--------------|----------------------|
| Faster check-in (20s savings × 300 visits × 30 days) | 50 hours saved staff time = ~$500 |
| Accessibility compliance | (qualitative — legal risk mitigation) |
| Reduced Receptionist workload | ~$300 |
| Brand differentiation | (qualitative) |
| **Net ROI per kiosk** | **~$510/mo net value; positive after month 3** |

---

## 14. Testing & Validation

### 🧪 Test Strategy

| Layer | Test Type | Method |
|-------|-----------|--------|
| **Wake Word** | False Accept Rate (FAR), False Reject Rate (FRR) | Play 1000 non-wake audio, measure FAR |
| **STT Accuracy** | Word Error Rate (WER) | 500 utterance test set per language |
| **NLU Intent** | Top-1 accuracy | 200 test utterances per topic |
| **TTS Quality** | Naturalness MOS score | Human evaluation (5-point scale) |
| **E2E Flow** | Complete tasks | Manual UAT |
| **Noise Robustness** | WER under noise | 4 noise levels tested |
| **Accessibility** | WCAG compliance | axe-core + manual (VoiceOver, NVDA) |
| **Multi-Lang** | Cross-language switching | Native speaker QA |
| **Performance** | Latency P50, P95, P99 | Automated load test |
| **Privacy** | Audio not persisted | Storage audit |

### 📋 Sample Test Cases

**TC-VOX-01**: Wake word detected in quiet room
- Given: Ambient noise 40 dB, mic 60cm away
- When: User says "Hey VisMan"
- Then: Wake detected within 300ms, LED blue

**TC-VOX-02**: Walk-in check-in happy path (ID)
- Given: New visitor at kiosk
- When: Says "walk-in", answers 3 prompts in ID
- Then: Visit created, badge printed, session logged

**TC-VOX-03**: STT accuracy in noisy environment
- Given: 65 dB ambient
- When: 100 test utterances
- Then: WER < 15%

**TC-VOX-04**: Auto-language detection
- Given: Visitor speaks Chinese "我要预约"
- Then: Detected zh-CN, bot responds in Chinese

**TC-VOX-05**: Barge-in during TTS
- Given: Bot mid-sentence "Selamat datang di..."
- When: User starts speaking
- Then: TTS immediately stops, STT activated

**TC-VOX-06**: Silent timeout fallback
- Given: User silent 10s after wake
- Then: Bot offers touch fallback, keyboard shown

**TC-VOX-07**: Emergency escalation
- Given: User says "Tolong! Ada api!"
- Then: Emergency topic triggered <2s, security notified via Flow F29

**TC-VOX-08**: Consent flow first time
- Given: New user, no consent record
- When: User initiates voice
- Then: Consent screen shown, blocked until accepted

**TC-VOX-09**: Profanity handling
- Given: User utters profanity
- Then: Bot polite deflect, incident logged, no repeat with harshness

**TC-VOX-10**: Voice service outage
- Given: Azure Speech returns 503
- When: Kiosk detects (health check fail)
- Then: Fallback to touch, banner shown, alert to ops team

**TC-VOX-11**: WCAG voice compliance
- Given: NVDA screen reader active
- Then: All ARIA labels announced, voice output paired

**TC-VOX-12**: Cross-language switching mid-session
- Given: Session started in ID
- When: User says "Change to English"
- Then: Bot switches voice + UI language, retains state

### 🎯 Acceptance Criteria

| Criteria | Target |
|----------|--------|
| Wake word FAR | < 1 per 10 hours |
| Wake word FRR | < 5% |
| STT WER (quiet) | < 8% |
| STT WER (60 dB noise) | < 15% |
| Intent accuracy | > 85% top-1 |
| TTS MOS score | > 4.0 / 5 |
| E2E latency (wake → response) | < 3 seconds P95 |
| WCAG 2.2 AA | 100% compliance |
| WCAG 2.2 AAA voice-specific | 100% compliance |

---

## 15. Deployment & Maintenance

### 🚀 Deployment Steps

**Phase 1 — Foundation (Week 1-2)**
1. Procure kiosk hardware (mic array, LED, etc.)
2. Provision Azure Speech resource + Custom Speech model
3. Provision Porcupine wake word license
4. Setup kiosk Windows 11 IoT with kiosk mode

**Phase 2 — Development (Week 3-6)**
5. Build voice UI layer (native wrapper + Canvas App)
6. Integrate Speech SDK + Wake Word SDK
7. Build multimodal feedback (LED, screen, audio)
8. Cache static TTS prompts

**Phase 3 — Content & Training (Week 7-9)**
9. Record & label 500+ test utterances per language
10. Train Custom Speech Model
11. Write VUI scripts + review with UX writer
12. Approve TTS prompts (multi-language)

**Phase 4 — Testing (Week 10-12)**
13. Functional testing
14. Noise robustness testing (in-lobby)
15. Accessibility audit (external)
16. Security review (privacy, consent, injection)
17. Multi-language QA (native speakers)

**Phase 5 — Pilot (Week 13-14)**
18. Deploy 1 pilot kiosk in main lobby
19. Collect feedback (survey + analytics)
20. Iterate VUI + Custom Speech Model

**Phase 6 — Rollout (Week 15-16)**
21. Deploy to all kiosks
22. Signage: "Try Voice — Say 'Hey VisMan'"
23. Staff training (Receptionist troubleshoot)
24. Monitor 24/7 first month

### 🛠 Maintenance

**Daily**:
- Health check: Azure Speech ping, kiosk uptime
- Review error logs (Application Insights)

**Weekly**:
- Review failed conversations (transcript analysis)
- Update Custom Vocabulary (new employee names, room names)

**Monthly**:
- Retrain Custom Speech Model dengan data baru
- Review CSAT + WER metrics
- Cost review

**Quarterly**:
- Review privacy compliance (consent renewal, retention audit)
- Refresh TTS voice (jika Azure release voice baru)

### 🚨 Incident Response

| Issue | Severity | Response |
|-------|----------|----------|
| Wake word not triggering | High | Restart wake word service, check mic hardware |
| STT continually failing | High | Fallback to touch, alert ops |
| High WER complaint | Medium | Log utterances, retrain model |
| Consent record loss | High | Notify DPO, review Dataverse backup |
| Voice service abuse | Medium | Log incident, lock voice for kiosk temp |
| Hardware failure (mic) | High | Swap kiosk (spare units), send for repair |

---

## 📖 References

- [Azure AI Speech](https://learn.microsoft.com/azure/ai-services/speech-service/)
- [Azure Neural TTS Voices](https://learn.microsoft.com/azure/ai-services/speech-service/language-support?tabs=tts)
- [Porcupine Wake Word](https://picovoice.ai/docs/porcupine/)
- [WCAG 2.2](https://www.w3.org/TR/WCAG22/)
- [ARIA Authoring Practices Guide](https://www.w3.org/WAI/ARIA/apg/)
- [SSML Reference](https://learn.microsoft.com/azure/ai-services/speech-service/speech-synthesis-markup)
- [VisMan CANVAS_APP_CHECKIN_KIOSK.md](./CANVAS_APP_CHECKIN_KIOSK.md)
- [VisMan MULTI_LANGUAGE.md](./MULTI_LANGUAGE.md)
- [VisMan COPILOT_BOT.md](./COPILOT_BOT.md) — shared NLU/topics

---

**Blueprint Version**: v2.0.0 (Draft)  
**Last Updated**: 2026-08-01  
**Reviewers**: Solution Architect, Accessibility Lead, Privacy Officer, UX Writer
