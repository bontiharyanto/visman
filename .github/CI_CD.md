## VisMan CI/CD Pipeline

**Automated build, test, and deployment** untuk VisMan via GitHub Actions dan Azure DevOps.

## 🔄 Workflow Overview

```
Developer commits → Push to main
                         │
                         ▼
   ┌─────────────────────────────────────────────────┐
   │  1. PR Checks (pr-checks.yml)                   │
   │     ├── Lint Markdown                           │
   │     ├── Validate Flow JSON                       │
   │     ├── Validate Canvas YAML                     │
   │     ├── Size check (fail if >5MB files)         │
   │     └── Secret scan (TruffleHog)                 │
   └─────────────────────────────────────────────────┘
                         │
                         ▼
   ┌─────────────────────────────────────────────────┐
   │  2. Build Solution (build-solution.yml)          │
   │     ├── Validate (Node.js on Linux)             │
   │     ├── Test Flows (validate-flows.js)          │
   │     ├── Test Power Fx (node --test)             │
   │     └── Build (Windows + pac CLI)               │
   │         ├── Pack Canvas Apps → .msapp           │
   │         ├── Build unmanaged .zip                 │
   │         └── Build managed .zip                   │
   │     → artifact: VisMan-Solution-2.1.0.0.zip     │
   └─────────────────────────────────────────────────┘
                         │
                         ▼
   ┌─────────────────────────────────────────────────┐
   │  3. Deploy (deploy-solution.yml)                 │
   │     [manual trigger only]                        │
   │     ├── Choose environment: dev/uat/prod        │
   │     ├── Auth via Service Principal              │
   │     ├── (prod only) Take backup                  │
   │     ├── Import solution + env vars               │
   │     ├── Verify version                           │
   │     ├── Smoke test                               │
   │     └── Notify Teams                             │
   └─────────────────────────────────────────────────┘
                         │
                         ▼
   ┌─────────────────────────────────────────────────┐
   │  4. Release (auto on git tag v*)                 │
   │     └── Attach .zip + generate release notes    │
   └─────────────────────────────────────────────────┘
```

---

## 🎯 Workflows

### `build-solution.yml`

**Trigger**: Push to `main`, `cursor/**` branches; PRs; manual.

**Jobs**:
1. **validate** (Linux) — JSON validation, entity regeneration check
2. **build** (Windows) — Pack Canvas Apps + Solution ZIP via `pac CLI`
3. **test-flows** (Linux) — Static flow validation
4. **test-powerfx** (Linux) — Node.js Power Fx emulator tests
5. **release** (Linux, only on tags) — Create GitHub Release

**Artifacts**: `VisMan_<version>_unmanaged.zip`, `VisMan_<version>_managed.zip`

### `deploy-solution.yml`

**Trigger**: Manual (`workflow_dispatch`) only.

**Inputs**:
- `environment`: dev / uat / prod
- `version`: solution version (empty = latest)
- `overwriteUnmanaged`: true/false

**Requires** (GitHub Secrets/Vars):
- `PP_CLIENT_ID` (secret)
- `PP_CLIENT_SECRET` (secret)
- `PP_TENANT_ID` (secret)
- `PP_ENVIRONMENT_URL` (variable, per environment)
- `PP_CONFIG_JSON` (variable, per environment, optional)
- `TEAMS_WEBHOOK_URL` (secret, optional)

**Protection**: Environments `dev`, `uat`, `prod` di GitHub — require manual approval untuk UAT/PROD.

### `pr-checks.yml`

**Trigger**: All PRs to `main`.

Runs: markdownlint, JSON validation, YAML validation, size check, secret scan.

### `weekly-health.yml`

**Trigger**: Monday 2AM UTC + manual.

Checks:
- Regenerate `Entity.xml` from schema — fails if drift detected
- NPM audit for test dependencies

---

## 🔐 Required Secrets

### GitHub

```bash
# Set via: gh secret set NAME --body "value"
gh secret set PP_CLIENT_ID
gh secret set PP_CLIENT_SECRET
gh secret set PP_TENANT_ID
gh secret set TEAMS_WEBHOOK_URL     # optional
```

### Environment Variables (per environment)

```bash
gh variable set PP_ENVIRONMENT_URL --env prod --body "https://your-prod.crm.dynamics.com"
gh variable set PP_ENVIRONMENT_URL --env uat  --body "https://your-uat.crm.dynamics.com"
gh variable set PP_ENVIRONMENT_URL --env dev  --body "https://your-dev.crm.dynamics.com"
```

### Service Principal Setup

1. Register app di Entra ID
2. Grant admin consent untuk **Dynamics CRM `user_impersonation`**
3. Add SP sebagai **System Administrator** di Power Platform Admin Center
4. Generate secret + copy client ID + tenant ID

Detail: [Power Platform SP docs](https://learn.microsoft.com/power-platform/admin/powershell-create-service-principal).

---

## 🏭 Azure DevOps Alternative

Same pipeline structure di `azure-pipelines/build-deploy.yml`. Uses:

- `PowerPlatformToolInstaller@2`
- `PowerPlatformImportSolution@2`
- `PowerPlatformApplySolutionUpgrade@2`
- `PowerPlatformBackupEnvironment@2`

Setup:
1. Install Power Platform Build Tools extension di Azure DevOps organization
2. Create Service Connection **PowerPlatformSPN** per environment (`VisMan-Dev-SP`, `VisMan-UAT-SP`, `VisMan-Prod-SP`)
3. Import `azure-pipelines/build-deploy.yml` sebagai new pipeline
4. Configure environments (`VisMan-Dev`, `VisMan-UAT`, `VisMan-Prod`) dengan approval gates

---

## 🚨 Rollback Strategy

Failed deploy? See [`solutions/IMPORT_GUIDE.md § Rollback`](../../solutions/IMPORT_GUIDE.md#rollback-strategy).

Quick rollback via CLI:
```bash
# 1. Import previous known-good version
pac solution import --path VisMan_2.0.0.0_managed.zip

# 2. Or restore from backup (prod)
pac admin restore --environment $URL --backup-id <backup-id>
```

---

## 📊 Monitoring

Post-deploy monitoring integrated via Teams webhook. Extend with:
- **Application Insights** — Application performance
- **Power Platform Analytics** — App usage
- **Azure Monitor** — Infrastructure health

Configure in `.github/workflows/deploy-solution.yml` → "Notify Teams" step.

---

## 🐛 Troubleshooting

| Issue | Solution |
|-------|----------|
| `pac auth create` fails | Check SP has admin consent + is added to environment |
| Solution import "conflict" | Enable `overwriteUnmanaged: true` (dev only, never prod) |
| Windows runner slow | Pin `windows-2022` explicitly, cache `pac CLI` install |
| Test flakes | Run `npm test:watch` locally to diagnose |
| Missing env vars post-import | Ensure `PP_CONFIG_JSON` variable has env values |
