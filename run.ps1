# Run the app in Chrome (Windows):
#   powershell -ExecutionPolicy Bypass -File .\run.ps1
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
flutter run -d chrome @args
