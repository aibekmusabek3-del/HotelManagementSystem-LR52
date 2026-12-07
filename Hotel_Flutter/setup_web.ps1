$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter SDK is not in PATH.' }
flutter config --enable-web
if ($LASTEXITCODE -ne 0) { throw 'flutter config failed' }
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('hotel_web_' + [guid]::NewGuid().ToString('N'))
try {
    if (-not (Test-Path 'web/index.html')) {
        flutter create --no-pub --platforms=web --project-name hotel_flutter --org kz.hotel $tmp
        if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
        if (-not (Test-Path 'web')) { Copy-Item (Join-Path $tmp 'web') -Destination 'web' -Recurse }
        else { Copy-Item (Join-Path $tmp 'web/*') -Destination 'web' -Recurse -Force }
    }
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
    Write-Host 'Ready: flutter test; flutter run -d chrome --web-hostname localhost --web-port 5173'
} finally { if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force } }
