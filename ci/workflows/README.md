# GitHub Actions workflows (not active yet)

GitHub only runs workflows from `.github/workflows/`. These files live here because the
first push was made without the GitHub CLI `workflow` permission.

Turn them on with **one** of these:

**A. From your laptop (recommended)**
```powershell
gh auth refresh -h github.com -s workflow     # approve in the browser
git mv ci/workflows .github/workflows
git commit -m "Turn on GitHub Actions"
git push
```

**B. On github.com**
Add file → Create new file → name it `.github/workflows/ios-testflight.yml` → paste the file's content → Commit.
Repeat for `ci.yml` and `android-release.yml`.
