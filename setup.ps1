# Windows (PowerShell) version of setup.sh. Run:  powershell -ExecutionPolicy Bypass -File .\setup.ps1
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

flutter create --org com.jj --project-name messenger --platforms android,web .
if (Test-Path 'test\widget_test.dart') { Remove-Item 'test\widget_test.dart' -Force }

$utf8 = New-Object System.Text.UTF8Encoding $false

# --- AndroidManifest: permissions + app label ---
$p = 'android\app\src\main\AndroidManifest.xml'
$s = [System.IO.File]::ReadAllText((Resolve-Path $p))
$add = ''
foreach ($x in 'INTERNET', 'RECORD_AUDIO', 'CAMERA', 'POST_NOTIFICATIONS', 'MODIFY_AUDIO_SETTINGS', 'ACCESS_NETWORK_STATE', 'CHANGE_NETWORK_STATE', 'BLUETOOTH_CONNECT') {
  if (-not $s.Contains("android.permission.$x`"")) {
    $add += "    <uses-permission android:name=`"android.permission.$x`"/>`n"
  }
}
$i = $s.IndexOf('<application')
$s = $s.Insert($i, $add + '    ')
$s = ([regex]'android:label="[^"]*"').Replace($s, 'android:label="J&amp;J Messenger"', 1)
[System.IO.File]::WriteAllText((Resolve-Path $p), $s, $utf8)

# --- minSdk 23 ---
foreach ($g in Get-ChildItem 'android\app' -Filter 'build.gradle*') {
  $t = [System.IO.File]::ReadAllText($g.FullName)
  $t = [regex]::Replace($t, 'minSdk(Version)?(\s*=\s*|\s+)flutter\.minSdkVersion', 'minSdk${1}${2}23')
  [System.IO.File]::WriteAllText($g.FullName, $t, $utf8)
}
Write-Host 'Android configuration updated.'

# --- App icon (Android) ---
if (Test-Path 'assets\icon\android\res') {
  Copy-Item 'assets\icon\android\res\*' 'android\app\src\main\res\' -Recurse -Force
  Write-Host 'App icon applied.'
}

# --- Web: J&J favicon, icons, manifest and index.html ---
if (Test-Path 'assets\web_template') {
  Copy-Item 'assets\web_template\index.html' 'web\index.html' -Force
  Copy-Item 'assets\web_template\manifest.json' 'web\manifest.json' -Force
  Copy-Item 'assets\icon\web\favicon.png' 'web\favicon.png' -Force
  New-Item -ItemType Directory -Force 'web\icons' | Out-Null
  Copy-Item 'assets\icon\web\icons\*' 'web\icons\' -Recurse -Force
  Write-Host 'Web icon and index.html applied.'
}

flutter pub get
Write-Host ''
Write-Host 'Done. Run: flutter run -d chrome'
