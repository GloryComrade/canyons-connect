# Canyons Connect - deploy to Firebase (Windows PowerShell).
# Same steps as scripts/deploy.sh.
#
# Usage (from the repo folder):
#   .\scripts\deploy.ps1 env        # create firebase\functions\.env with fresh secrets (once)
#   .\scripts\deploy.ps1 rules      # Firestore rules + indexes   (free Spark plan OK)
#   .\scripts\deploy.ps1 storage    # Storage rules               (needs Blaze + Storage enabled)
#   .\scripts\deploy.ps1 functions  # Cloud Functions             (needs Blaze + .env)
#   .\scripts\deploy.ps1 web        # build Flutter web + Firebase Hosting
#   .\scripts\deploy.ps1 seed       # one-time school content
#   .\scripts\deploy.ps1 all        # all of the above, in order
#
# If PowerShell blocks the script:  powershell -ExecutionPolicy Bypass -File .\scripts\deploy.ps1 all
param([Parameter(Position = 0)][string]$Step = "")
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

$Project = if ($env:PROJECT) { $env:PROJECT } else { "canyons-connect-dbd53c" }
$Base = "https://us-central1-$Project.cloudfunctions.net"
$EnvFile = "firebase\functions\.env"

function Need($cmd, $hint) {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "Missing '$cmd'. $hint" }
}
function Check-Login {
  Need firebase "Install it with:  npm install -g firebase-tools"
  firebase projects:list *> $null
  if ($LASTEXITCODE -ne 0) { throw "Not signed in. Run:  firebase login" }
}
function Run($exe, [string[]]$argv) {
  & $exe @argv
  if ($LASTEXITCODE -ne 0) { throw "'$exe $($argv -join ' ')' failed." }
}
function Rand-Bytes { $b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); return ,$b }
function Rand-Hex { -join ((Rand-Bytes) | ForEach-Object { $_.ToString("x2") }) }
function Rand-B64 { [Convert]::ToBase64String((Rand-Bytes)) }

function Step-Env {
  if (Test-Path $EnvFile) {
    Write-Host "OK  $EnvFile already exists - leaving it alone (CREDENTIALS_ENC_KEY must not change)."
    return
  }
  $lines = Get-Content "firebase\functions\env.example" | ForEach-Object {
    switch -Regex ($_) {
      '^CREDENTIALS_ENC_KEY='   { "CREDENTIALS_ENC_KEY=$(Rand-B64)"; break }
      '^STATE_SIGNING_SECRET='  { "STATE_SIGNING_SECRET=$(Rand-Hex)"; break }
      '^SEED_SECRET='           { "SEED_SECRET=$(Rand-Hex)"; break }
      '^CANVAS_WEBHOOK_SECRET=' { "CANVAS_WEBHOOK_SECRET=$(Rand-Hex)"; break }
      '^FUNCTIONS_BASE_URL='    { "FUNCTIONS_BASE_URL=$Base"; break }
      default { $_ }
    }
  }
  # UTF-8 without BOM so the Functions dotenv loader reads the first key.
  [IO.File]::WriteAllLines((Join-Path (Get-Location) $EnvFile), $lines, (New-Object Text.UTF8Encoding $false))
  Write-Host "OK  Created $EnvFile with fresh secrets. Back it up and copy it to your Mac - don't regenerate it there."
}
function Step-Rules { Check-Login; Run firebase @("deploy", "--only", "firestore:rules,firestore:indexes", "--project", $Project) }
function Step-Storage {
  Check-Login
  try { Run firebase @("deploy", "--only", "storage", "--project", $Project) }
  catch { throw "Storage deploy failed. Turn on Storage first (needs Blaze): https://console.firebase.google.com/project/$Project/storage" }
}
function Step-Functions {
  Check-Login
  if (-not (Test-Path $EnvFile)) { throw "$EnvFile missing. Run:  .\scripts\deploy.ps1 env" }
  try { Run firebase @("deploy", "--only", "functions", "--project", $Project) }
  catch { throw "Functions deploy failed. If it mentions billing/Blaze: https://console.firebase.google.com/project/$Project/usage/details" }
}
function Step-Web {
  Check-Login; Need flutter "Install the Flutter SDK."
  # Sample-data demo (no sign-in needed) at /demo/, then the live app at /.
  Run flutter @("build", "web", "--release", "--base-href", "/demo/", "--dart-define=USE_MOCK_DATA=true")
  if (Test-Path "build\web-demo") { Remove-Item -Recurse -Force "build\web-demo" }
  Move-Item "build\web" "build\web-demo"
  Run flutter @("build", "web", "--release")
  Move-Item "build\web-demo" "build\web\demo"
  Run firebase @("deploy", "--only", "hosting", "--project", $Project)
  Write-Host "OK  Web app live at https://$Project.web.app (no-sign-in demo at /demo/)"
}
function Step-Seed {
  $secret = (Select-String -Path $EnvFile -Pattern '^SEED_SECRET=(.*)$').Matches[0].Groups[1].Value
  if (-not $secret) { throw "SEED_SECRET is empty in $EnvFile" }
  Invoke-RestMethod "$Base/seed?secret=$secret" | ConvertTo-Json
}

switch ($Step) {
  "env"       { Step-Env }
  "rules"     { Step-Rules }
  "storage"   { Step-Storage }
  "functions" { Step-Functions }
  "web"       { Step-Web }
  "seed"      { Step-Seed }
  "all"       { Step-Env; Step-Rules; Step-Storage; Step-Functions; Step-Web; Step-Seed }
  default     { Get-Content $PSCommandPath -TotalCount 13 | Select-Object -Skip 1; exit 1 }
}
