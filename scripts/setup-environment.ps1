# =============================================================================
# UniStore – environment check (Windows PowerShell)
# =============================================================================
# Mirrors scripts/setup-environment.sh for Windows developers. It only reports:
# installing system-wide toolchains from PowerShell would need administrator
# rights and package managers, so the script tells you exactly what to install.
#
#   powershell -ExecutionPolicy Bypass -File scripts\setup-environment.ps1
# =============================================================================

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)

function Test-Tool {
    param([string]$Name, [string]$VersionArgs, [string]$Minimum)

    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if (-not $cmd) {
        Write-Host ("  FAIL  {0} not found" -f $Name) -ForegroundColor Red
        return $null
    }

    $raw = (& $Name $VersionArgs 2>&1 | Out-String).Trim()
    $line = ($raw -split "`n")[0]
    $version = [regex]::Match($line, '(\d+\.\d+(\.\d+)?)').Value

    if ($Minimum -and $version) {
        if ([version]$version -ge [version]$Minimum) {
            Write-Host ("  OK    {0} {1}" -f $Name, $version) -ForegroundColor Green
        } else {
            Write-Host ("  FAIL  {0} {1} (need {2}+)" -f $Name, $version, $Minimum) -ForegroundColor Red
        }
    } else {
        Write-Host ("  OK    {0}" -f $line) -ForegroundColor Green
    }

    return $version
}

Write-Host "== Toolchain ==" -ForegroundColor Cyan
Test-Tool php      '-v'   '8.2' | Out-Null
Test-Tool composer '--version' $null | Out-Null
Test-Tool flutter  '--version' $null | Out-Null
Test-Tool java     '-version' '17' | Out-Null
Test-Tool mysql    '--version' $null | Out-Null

Write-Host "`n== PHP extensions ==" -ForegroundColor Cyan
if (Get-Command php -ErrorAction SilentlyContinue) {
    $required = @('mbstring', 'openssl', 'pdo_mysql', 'fileinfo', 'curl', 'xml', 'tokenizer')
    $loaded = (php -m) -split "`n" | ForEach-Object { $_.Trim().ToLower() }
    foreach ($ext in $required) {
        if ($loaded -contains $ext) {
            Write-Host ("  OK    {0}" -f $ext) -ForegroundColor Green
        } else {
            Write-Host ("  FAIL  {0} missing (enable extension={0} in php.ini)" -f $ext) -ForegroundColor Red
        }
    }
} else {
    Write-Host "  skipped (php not installed)" -ForegroundColor Yellow
}

Write-Host "`n== Android SDK ==" -ForegroundColor Cyan
$sdk = if ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT }
       elseif ($env:ANDROID_HOME) { $env:ANDROID_HOME }
       else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }

if (Test-Path (Join-Path $sdk 'platforms')) {
    $platforms = (Get-ChildItem (Join-Path $sdk 'platforms') -Directory).Name -join ', '
    Write-Host ("  OK    Android SDK at {0} ({1})" -f $sdk, $platforms) -ForegroundColor Green
} else {
    Write-Host ("  WARN  Android SDK not found at {0} (only needed to build the APK)" -f $sdk) -ForegroundColor Yellow
}

Write-Host "`n== Project ==" -ForegroundColor Cyan
$envFile = Join-Path $root 'backend\.env'
if (Test-Path $envFile) {
    Write-Host "  OK    backend\.env exists" -ForegroundColor Green
} else {
    Write-Host "  WARN  backend\.env missing - run: Copy-Item backend\.env.example backend\.env" -ForegroundColor Yellow
}

Write-Host @"

Next steps (Git Bash or WSL recommended for the .sh scripts):
  1. cd backend; composer install; php artisan key:generate
  2. php artisan migrate --seed
  3. php artisan serve --host=0.0.0.0 --port=8000
  4. cd ..\mobile; flutter pub get; flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
"@ -ForegroundColor Gray
