# VoidLoop - Windows App Packager (PowerShell)

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "VoidLoop - Windows App Packager" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "🔨 Building Windows release..." -ForegroundColor Yellow
flutter build windows --release

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "❌ Build failed!" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host ""
Write-Host "✅ Build successful!" -ForegroundColor Green
Write-Host ""

$buildDir = "build\windows\x64\runner\Release"
$packageDir = "VoidLoop-Windows"

Write-Host "📦 Creating package directory..." -ForegroundColor Yellow
if (Test-Path $packageDir) {
    Remove-Item -Recurse -Force $packageDir
}
New-Item -ItemType Directory -Path $packageDir | Out-Null

Write-Host ""
Write-Host "📋 Copying files..." -ForegroundColor Yellow
Copy-Item -Path "$buildDir\*" -Destination $packageDir -Recurse -Force

Write-Host ""
Write-Host "✅ Package created successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "📁 Location: $packageDir" -ForegroundColor Cyan
Write-Host "📦 Contents:" -ForegroundColor Cyan
Get-ChildItem $packageDir | Format-Table Name, Length -AutoSize

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "You can now:" -ForegroundColor White
Write-Host "  1. Run: $packageDir\voidloop.exe" -ForegroundColor White
Write-Host "  2. Zip the folder and distribute it" -ForegroundColor White
Write-Host "  3. Create an installer (optional)" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$run = Read-Host "Would you like to run the app now? (Y/N)"
if ($run -eq "Y" -or $run -eq "y") {
    Write-Host ""
    Write-Host "🚀 Starting VoidLoop..." -ForegroundColor Green
    Start-Process "$packageDir\voidloop.exe"
}

Write-Host ""
Write-Host "Done!" -ForegroundColor Green
