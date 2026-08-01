#Requires -Version 7.0
<#
.SYNOPSIS
    Build VisMan Solution Package (.zip) for import to Power Platform.

.DESCRIPTION
    Packs the unpacked solution source at ../src/ into a .zip file that can be
    imported to any Power Platform environment.
    
    Includes Canvas App packing (YAML → .msapp) and full solution packaging.

.PARAMETER Version
    Solution version (default: 2.0.0.0)

.PARAMETER Managed
    Build as Managed solution (default: Unmanaged)

.PARAMETER OutputDir
    Output directory (default: ../dist)

.EXAMPLE
    .\build.ps1

.EXAMPLE
    .\build.ps1 -Version "2.1.0.0" -Managed

.NOTES
    Prerequisites:
      - PowerShell 7+
      - Power Platform CLI (pac): dotnet tool install --global Microsoft.PowerApps.CLI.Tool
#>

[CmdletBinding()]
param(
    [string]$Version = "2.0.0.0",
    [switch]$Managed,
    [string]$OutputDir = (Join-Path $PSScriptRoot ".." "dist")
)

$ErrorActionPreference = "Stop"

# ============================================================================
# Config
# ============================================================================
$ScriptDir = $PSScriptRoot
$SrcDir = Join-Path $ScriptDir ".." "src"
$SolutionName = "VisMan"
$PackageType = if ($Managed) { "Managed" } else { "Unmanaged" }
$ZipName = "$SolutionName" + "_" + ($Version -replace "\.", "_") + ".zip"
$OutputPath = Join-Path $OutputDir $ZipName

function Write-Section {
    param([string]$Message)
    Write-Host ""
    Write-Host "===================================" -ForegroundColor Cyan
    Write-Host $Message -ForegroundColor Cyan
    Write-Host "===================================" -ForegroundColor Cyan
}

# ============================================================================
# Preflight
# ============================================================================
Write-Section "VisMan Solution Build"
Write-Host "Solution: $SolutionName"
Write-Host "Version : $Version"
Write-Host "Type    : $PackageType"
Write-Host "Source  : $SrcDir"
Write-Host "Output  : $OutputPath"

# 1. Check pac CLI
try {
    $pacVersion = pac --version 2>&1 | Select-Object -First 1
    Write-Host "[OK] pac CLI: $pacVersion" -ForegroundColor Green
} catch {
    Write-Host "[ERROR] Power Platform CLI (pac) not installed." -ForegroundColor Red
    Write-Host "Install: dotnet tool install --global Microsoft.PowerApps.CLI.Tool" -ForegroundColor Yellow
    exit 1
}

# 2. Check source
if (-not (Test-Path (Join-Path $SrcDir "Other" "Solution.xml"))) {
    Write-Host "[ERROR] Solution source not found: $SrcDir/Other/Solution.xml" -ForegroundColor Red
    exit 1
}

# 3. Update version in Solution.xml
if ($Version -ne "2.0.0.0") {
    Write-Host "Updating Version in Solution.xml to $Version..."
    $solutionXml = Join-Path $SrcDir "Other" "Solution.xml"
    $content = Get-Content $solutionXml -Raw
    $content = $content -replace "<Version>[^<]*</Version>", "<Version>$Version</Version>"
    Set-Content $solutionXml $content -NoNewline
}

# ============================================================================
# Pack Canvas Apps
# ============================================================================
Write-Section "Packing Canvas Apps"

$canvasAppsDir = Join-Path $SrcDir "CanvasApps"
if (Test-Path $canvasAppsDir) {
    Get-ChildItem $canvasAppsDir -Directory | ForEach-Object {
        $appName = $_.Name
        $appSrcDir = Join-Path $_.FullName "Src"
        $msappOutput = Join-Path $_.FullName "$appName.msapp"
        
        if (Test-Path $appSrcDir) {
            Write-Host "  Packing $appName..." -ForegroundColor White
            pac canvas pack --sources $appSrcDir --msapp $msappOutput
            if (Test-Path $msappOutput) {
                Write-Host "  [OK] $appName.msapp created" -ForegroundColor Green
            }
        } else {
            Write-Host "  [SKIP] $appName (no Src/ folder)" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "  [SKIP] No CanvasApps folder" -ForegroundColor Yellow
}

# ============================================================================
# Prepare output
# ============================================================================
Write-Section "Building Solution"

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}
if (Test-Path $OutputPath) {
    Remove-Item $OutputPath
}

# ============================================================================
# Pack Solution
# ============================================================================
Write-Host "Running: pac solution pack..." -ForegroundColor White

pac solution pack --zipfile $OutputPath --folder $SrcDir --packagetype $PackageType

if (Test-Path $OutputPath) {
    $sizeMB = [math]::Round((Get-Item $OutputPath).Length / 1MB, 2)
    Write-Section "Build Complete!"
    Write-Host "File: $OutputPath" -ForegroundColor Green
    Write-Host "Size: $sizeMB MB" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Import to environment:" -ForegroundColor Cyan
    Write-Host "     pac solution import --path $OutputPath" -ForegroundColor White
    Write-Host "  2. Or manual upload:" -ForegroundColor Cyan
    Write-Host "     https://make.powerapps.com → Solutions → Import" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host "[ERROR] Build failed. Output file not created." -ForegroundColor Red
    exit 1
}
