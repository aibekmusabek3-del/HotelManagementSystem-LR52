$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter SDK is not in PATH. Install Flutter first: https://docs.flutter.dev/install' }
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('hotel_flutter_' + [guid]::NewGuid().ToString('N'))
try {
    flutter create --no-pub --platforms=android,windows --project-name hotel_flutter --org kz.hotel $tmp
    if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
    foreach ($platform in @('android','windows')) {
        if (-not (Test-Path $platform)) { Copy-Item (Join-Path $tmp $platform) -Destination $platform -Recurse }
    }
    $main = 'android\app\src\main\AndroidManifest.xml'
    $xml = Get-Content $main -Raw
    if ($xml -notmatch 'android.permission.INTERNET') {
        $xml = $xml.Replace('<application', '<uses-permission android:name="android.permission.INTERNET" />' + "`n    " + '<application')
    }
    $xml = $xml.Replace('android:label="hotel_flutter"','android:label="Hotel Management"')
    [IO.File]::WriteAllText((Join-Path $PSScriptRoot $main), $xml, (New-Object System.Text.UTF8Encoding($false)))
    $debug = 'android\app\src\debug\AndroidManifest.xml'
    $xml = Get-Content $debug -Raw
    if ($xml -notmatch 'usesCleartextTraffic') { $xml = $xml.Replace('</manifest>', '    <application android:usesCleartextTraffic="true" />' + "`n</manifest>") }
    [IO.File]::WriteAllText((Join-Path $PSScriptRoot $debug), $xml, (New-Object System.Text.UTF8Encoding($false)))
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
    Write-Host 'Ready. Run flutter analyze, flutter test, flutter devices.'
} finally { if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force } }
