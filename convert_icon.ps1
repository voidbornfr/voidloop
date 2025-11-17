# VoidLoop - Windows Icon Converter (PowerShell)
# This script helps you convert your PNG logo to Windows ICO format

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "VoidLoop - Windows Icon Converter" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$pngPath = "public\logo.png"
$icoPath = "windows\runner\resources\app_icon.ico"

# Check if PNG exists
if (-not (Test-Path $pngPath)) {
    Write-Host "❌ Error: Logo not found at: $pngPath" -ForegroundColor Red
    Write-Host "📁 Please make sure your logo.png is in the public folder" -ForegroundColor Yellow
    exit 1
}

Write-Host "✅ Found logo: $pngPath" -ForegroundColor Green
Write-Host ""

# Check if Python is installed
Write-Host "🔍 Checking for Python..." -ForegroundColor Yellow
$pythonInstalled = $false

try {
    $pythonVersion = python --version 2>&1
    if ($pythonVersion -match "Python") {
        Write-Host "✅ Python is installed: $pythonVersion" -ForegroundColor Green
        $pythonInstalled = $true
    }
} catch {
    Write-Host "⚠️  Python is not installed" -ForegroundColor Yellow
}

Write-Host ""

if ($pythonInstalled) {
    # Try to use Python script
    Write-Host "🔄 Using Python to convert icon..." -ForegroundColor Cyan
    Write-Host ""
    
    # Check if Pillow is installed
    $pillowInstalled = python -c "import PIL" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "📦 Installing Pillow..." -ForegroundColor Yellow
        pip install pillow
    }
    
    # Run the Python script
    python convert_icon.py
    
} else {
    # Manual instructions
    Write-Host "📝 Manual Conversion Required" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Since Python is not installed, please follow these steps:" -ForegroundColor White
    Write-Host ""
    Write-Host "Option 1: Use Online Converter (Easiest)" -ForegroundColor Cyan
    Write-Host "   1. Go to: https://convertio.co/png-ico/" -ForegroundColor White
    Write-Host "   2. Upload: $pngPath" -ForegroundColor White
    Write-Host "   3. Select sizes: 16, 32, 48, 64, 128, 256" -ForegroundColor White
    Write-Host "   4. Download the ICO file" -ForegroundColor White
    Write-Host "   5. Replace: $icoPath" -ForegroundColor White
    Write-Host ""
    Write-Host "Option 2: Install Python" -ForegroundColor Cyan
    Write-Host "   1. Download from: https://www.python.org/downloads/" -ForegroundColor White
    Write-Host "   2. Install Python (check 'Add to PATH')" -ForegroundColor White
    Write-Host "   3. Run this script again" -ForegroundColor White
    Write-Host ""
    Write-Host "Option 3: Use ImageMagick" -ForegroundColor Cyan
    Write-Host "   1. Install: choco install imagemagick" -ForegroundColor White
    Write-Host "   2. Run: magick convert $pngPath -define icon:auto-resize=256,128,64,48,32,16 $icoPath" -ForegroundColor White
    Write-Host ""
    
    # Open the online converter
    $openBrowser = Read-Host "Would you like to open the online converter? (Y/N)"
    if ($openBrowser -eq "Y" -or $openBrowser -eq "y") {
        Start-Process "https://convertio.co/png-ico/"
        Write-Host "✅ Browser opened" -ForegroundColor Green
    }
}

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "After converting the icon:" -ForegroundColor Yellow
Write-Host "   1. flutter clean" -ForegroundColor White
Write-Host "   2. flutter build windows" -ForegroundColor White
Write-Host "   3. flutter run -d windows" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

# Ask if user wants to rebuild now
if (Test-Path $icoPath) {
    $rebuild = Read-Host "Icon file exists. Would you like to rebuild the app now? (Y/N)"
    if ($rebuild -eq "Y" -or $rebuild -eq "y") {
        Write-Host ""
        Write-Host "🔄 Cleaning..." -ForegroundColor Cyan
        flutter clean
        
        Write-Host ""
        Write-Host "🔨 Building Windows app..." -ForegroundColor Cyan
        flutter build windows
        
        Write-Host ""
        Write-Host "✅ Done! You can now run: flutter run -d windows" -ForegroundColor Green
    }
}
