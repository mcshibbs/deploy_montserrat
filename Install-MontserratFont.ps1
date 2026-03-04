# Install-MontserratFont.ps1
# Downloads Montserrat.zip from GitHub and installs all fonts system-wide
# Run as Administrator for system-wide installation

#Requires -RunAsAdministrator

$ErrorActionPreference = "Stop"

$downloadUrl = "https://raw.githubusercontent.com/mcshibbs/deploy_montserrat/main/Montserrat.zip"
$zipPath     = "$env:TEMP\Montserrat.zip"
$extractPath = "$env:TEMP\Montserrat"
$fontsDir    = "C:\Windows\Fonts"
$regPath     = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts"

Write-Host "Downloading Montserrat.zip from GitHub..." -ForegroundColor Cyan

Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath -UseBasicParsing

# Verify it is actually a ZIP (magic bytes PK = 0x50 0x4B)
$bytes = [System.IO.File]::ReadAllBytes($zipPath)
if ($bytes[0] -ne 0x50 -or $bytes[1] -ne 0x4B) {
    Write-Error "Downloaded file is not a valid ZIP. Check that Montserrat.zip is correctly uploaded to your GitHub repo."
    exit 1
}

Write-Host "Extracting font files..." -ForegroundColor Cyan

if (Test-Path $extractPath) { Remove-Item $extractPath -Recurse -Force }
Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force

# Prefer static TTF files in a /static/ subfolder if present
$staticPath = Join-Path $extractPath "static"
$fontFiles  = if (Test-Path $staticPath) {
    Get-ChildItem -Path $staticPath -Filter "*.ttf"
} else {
    Get-ChildItem -Path $extractPath -Filter "*.ttf" -Recurse
}

if (-not $fontFiles) {
    Write-Error "No .ttf font files found in the archive. Please check the ZIP contents."
    exit 1
}

Write-Host "Found $($fontFiles.Count) font file(s). Installing..." -ForegroundColor Cyan

$installedCount = 0
$skippedCount   = 0

foreach ($font in $fontFiles) {
    $destFile = Join-Path $fontsDir $font.Name

    if (Test-Path $destFile) {
        Write-Host "  Skipped (already installed): $($font.Name)" -ForegroundColor Yellow
        $skippedCount++
        continue
    }

    Copy-Item -Path $font.FullName -Destination $destFile -Force

    $regName = [System.IO.Path]::GetFileNameWithoutExtension($font.Name) + " (TrueType)"
    New-ItemProperty -Path $regPath -Name $regName -Value $font.Name `
        -PropertyType String -Force | Out-Null

    Write-Host "  Installed: $($font.Name)" -ForegroundColor Green
    $installedCount++
}

# Clean up
Remove-Item $zipPath -Force
Remove-Item $extractPath -Recurse -Force

Write-Host ""
Write-Host "Done! $installedCount font(s) installed, $skippedCount skipped." -ForegroundColor Green
Write-Host "Restart any open applications to see Montserrat in font pickers." -ForegroundColor Yellow
