# Puts the four iOS signing secrets into the GitHub repo, using the GitHub CLI (gh).
# Run from the project folder:
#   powershell -ExecutionPolicy Bypass -File tool\set_ios_secrets.ps1
#
# You need: the Issuer ID, the Key ID and the downloaded AuthKey_XXXX.p8 file
# from App Store Connect → Users and Access → Integrations → App Store Connect API.

$ErrorActionPreference = 'Stop'
$repo = 'abhi153628/goofu-app'

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Install the GitHub CLI first: winget install GitHub.cli' }
gh auth status | Out-Null

$issuer = Read-Host 'Issuer ID (looks like 69a6de7e-....)'
$keyId  = Read-Host 'Key ID (10 letters/numbers, e.g. 2X9R4HXF34)'
$p8     = Read-Host 'Full path to the AuthKey_XXXX.p8 file'
if (-not (Test-Path $p8)) { throw "File not found: $p8" }

# The distribution certificate's private key. Created once and kept outside the repo.
$dir  = Join-Path $env:USERPROFILE '.goofu-secrets'
$cert = Join-Path $dir 'ios_distribution_private_key'
if (-not (Test-Path $cert)) {
  New-Item -ItemType Directory -Force $dir | Out-Null
  $sshKeygen = 'C:\Program Files\Git\usr\bin\ssh-keygen.exe'
  if (-not (Test-Path $sshKeygen)) { $sshKeygen = 'ssh-keygen' }
  & $sshKeygen -t rsa -b 2048 -m PEM -f $cert -q -N '""'
  Write-Host "Created $cert (back it up somewhere safe)."
}

$issuer.Trim() | gh secret set APP_STORE_CONNECT_ISSUER_ID --repo $repo
$keyId.Trim()  | gh secret set APP_STORE_CONNECT_KEY_IDENTIFIER --repo $repo
Get-Content $p8 -Raw   | gh secret set APP_STORE_CONNECT_PRIVATE_KEY --repo $repo
Get-Content $cert -Raw | gh secret set CERTIFICATE_PRIVATE_KEY --repo $repo

Write-Host ''
Write-Host 'Done. Secrets now in the repo:'
gh secret list --repo $repo
