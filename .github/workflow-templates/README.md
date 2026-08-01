# GitHub Actions Workflow Templates

⚠️ **IMPORTANT**: These YAML files are stored here (not in `.github/workflows/`) because our GitHub OAuth token lacks the `workflow` scope required to push directly.

## 📦 Activation Steps (Manual — one time)

After merging this PR, **an administrator with `workflow` scope** must move these files into the active `.github/workflows/` directory:

```bash
# From repository root
git checkout main
git pull

# Move templates to active location
mkdir -p .github/workflows
mv .github/workflow-templates/*.yml .github/workflows/

# Remove empty template directory (optional)
rmdir .github/workflow-templates

# Commit and push (requires token with 'workflow' scope)
git add .github/
git commit -m "chore(ci): activate workflow templates from PR3"
git push origin main
```

Alternatively, use `gh auth refresh -h github.com -s workflow` to add the workflow scope, then re-push directly.

## 📁 Workflows Included

| File | Trigger | Purpose |
|------|---------|---------|
| [`build-solution.yml`](./build-solution.yml) | Push, PR, manual | Validate + Build + Test + Release |
| [`deploy-solution.yml`](./deploy-solution.yml) | Manual only | Deploy to dev/uat/prod |
| [`pr-checks.yml`](./pr-checks.yml) | All PRs | Lint, validate, secret scan |
| [`weekly-health.yml`](./weekly-health.yml) | Mon 2AM UTC + manual | Entity drift check + audit |

## 📚 Full Documentation

See [`.github/CI_CD.md`](../CI_CD.md) for:
- Required secrets configuration
- Service Principal setup
- Rollback strategy
- Troubleshooting guide

## 🔒 Why This Workaround?

GitHub restricts OAuth apps from creating/modifying files under `.github/workflows/` unless they have the `workflow` scope. Personal access tokens with the full `repo` scope may or may not include `workflow` — check with `gh auth status`.

To grant workflow scope to gh CLI:

```bash
gh auth refresh -h github.com -s workflow
```
