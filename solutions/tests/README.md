# VisMan — Test Suite

Test harness untuk **Power Fx formulas** (Canvas Apps), **Cloud Flow JSON** (Power Automate), dan **end-to-end** scenarios.

## 📁 Struktur

```
solutions/tests/
├── powerfx/                   # Power Fx unit tests (Node.js emulator)
│   ├── package.json
│   ├── powerfx-emulator.js    # Minimal Power Fx interpreter subset
│   └── test/
│       ├── emulator-core.test.js
│       ├── reception-app.test.js
│       └── kiosk-app.test.js
│
├── flows/                     # Cloud Flow static validators
│   └── validate-flows.js      # JSON schema + broken refs + secrets scan
│
└── e2e/                       # End-to-end Playwright scenarios (v2.1+)
    └── README.md
```

---

## 🚀 Quick Start

### Prerequisites
- Node.js 20+ (built-in test runner)

### Run All Tests

```bash
# Power Fx unit tests
cd solutions/tests/powerfx
npm test

# Flow static validation
cd ../flows
node validate-flows.js

# From repo root — via GitHub Actions locally
gh workflow run build-solution.yml
```

---

## 🧪 Power Fx Testing

Karena Microsoft belum menyediakan native Power Fx test runner untuk Canvas Apps, kita pakai **Node.js emulator** untuk unit-test business logic.

### Contoh Test

```javascript
import { describe, it, before } from 'node:test';
import assert from 'node:assert/strict';
import { createTestContext } from '../powerfx-emulator.js';

describe('Reception App', () => {
  let ctx;
  before(() => {
    ctx = createTestContext({
      collections: {
        visman_blacklists: [
          { visman_email: 'bad@evil.com', visman_severity: 'Critical' }
        ]
      }
    });
  });

  it('detects blacklisted visitor', () => {
    assert.equal(ctx.isBlacklisted('bad@evil.com', '', ''), true);
    assert.equal(ctx.isBlacklisted('good@example.com', '', ''), false);
  });
});
```

### Coverage — 40 tests

| Suite | Tests | Focus |
|-------|-------|-------|
| `emulator-core.test.js` | 18 | Emulator functions (Filter, Set, DateDiff, etc.) |
| `reception-app.test.js` | 12 | Blacklist, lookup, check-out, translation |
| `kiosk-app.test.js` | 10 | Idle timer, language switch, face verify, state |

**Run**:
```bash
$ npm test
# ℹ tests 40   ℹ pass 40   ℹ fail 0
```

### Adding New Tests

1. Create `test/<screen>.test.js` in `solutions/tests/powerfx/test/`
2. Import `createTestContext` from `../powerfx-emulator.js`
3. Use `describe/it/assert` (Node.js built-in test runner)
4. Emulator subset supports: Filter, LookUp, Sort, Distinct, Patch, Collect, If, Coalesce, DateDiff, DateAdd, Concatenate, Substitute, IsBlank, T(), IsBlacklisted()

Extend `powerfx-emulator.js` to add more Power Fx functions as needed.

---

## 🔍 Flow Validation

Static analysis of Power Automate JSON files. Runs on **every PR + commit**.

**Checks**:
1. Valid JSON syntax
2. Has trigger + actions
3. All action names unique
4. `runAfter` references point to existing actions
5. Connection references declared
6. No hardcoded secrets (regex heuristics)

**Run**:
```bash
node solutions/tests/flows/validate-flows.js
```

**Sample output**:
```
📄 F01_NotifyHostVisitorArrived.json
  ℹ️ Trigger type: OpenApiConnectionWebhook
  ℹ️ Actions count: 15
  ℹ️ Connection refs: shared_commondataserviceforapps, shared_office365, shared_teams

Summary: 24/24 passed, 0 warnings, 0 failed
```

---

## 🎭 End-to-End (v2.1 Roadmap)

Planned Playwright-based E2E scenarios:
- **Reception flow**: Login → Register walk-in → Check-in → Print badge → Check-out
- **Kiosk flow**: Idle → Language → QR scan → Face verify → Badge print → Goodbye
- **Portal**: Pre-register → Email OTP → Confirm → Receive QR
- **Bot**: Ask reception hours → LLM response → Handoff to human

Implementation: `solutions/tests/e2e/` (pending v2.1).

---

## 🔄 CI Integration

Tests run automatically on:

| Event | Workflow | Tests |
|-------|----------|-------|
| Every PR | `.github/workflows/pr-checks.yml` | Flow JSON + Markdown lint + secret scan |
| Push to `main` or `cursor/**` | `.github/workflows/build-solution.yml` | Power Fx + flows + solution build |
| Weekly Mon 2AM | `.github/workflows/weekly-health.yml` | Regenerate Entity.xml + dep audit |
| Manual | `.github/workflows/deploy-solution.yml` | Deploy to dev/uat/prod |

---

## 📊 Coverage Goals

| Component | Target | Current |
|-----------|--------|---------|
| Reception App | 80% | ~50% (12 tests) |
| Kiosk App | 80% | ~40% (10 tests) |
| Cloud Flows (static) | 100% | 100% (validator covers all) |
| Cloud Flows (integration) | 60% | 0% (v2.1 target) |
| E2E scenarios | 90% happy path | 0% (v2.1 target) |

---

## 📚 References

- Blueprint: [`docs/TESTING.md`](../../docs/TESTING.md) (v2.1)
- Node.js test runner: [nodejs.org/api/test.html](https://nodejs.org/api/test.html)
- Power Fx docs: [learn.microsoft.com/power-platform/power-fx/](https://learn.microsoft.com/power-platform/power-fx/)
