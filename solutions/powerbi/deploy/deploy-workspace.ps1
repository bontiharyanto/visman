#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Deploy VisMan.Analytics.pbip to a Power BI workspace.

.DESCRIPTION
    Uses the Microsoft.PowerBI.Deployment module (or REST API) to upload PBIP.
    Sets up scheduled refresh, RLS, and gateway (if OnPrem).

.PARAMETER WorkspaceId
    Target Power BI workspace GUID.

.PARAMETER PbipPath
    Path to the .pbip file. Default: ../VisMan.Analytics.pbip

.PARAMETER TenantId
    Azure AD tenant ID.

.PARAMETER ServicePrincipalId
    Service principal client ID (for CI/CD).

.EXAMPLE
    .\deploy-workspace.ps1 -WorkspaceId "abc-def-123" -PbipPath ".\VisMan.Analytics.pbip"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$WorkspaceId,
    
    [Parameter(Mandatory=$false)]
    [string]$PbipPath = "../VisMan.Analytics.pbip",
    
    [Parameter(Mandatory=$false)]
    [string]$TenantId,
    
    [Parameter(Mandatory=$false)]
    [string]$ServicePrincipalId,
    
    [Parameter(Mandatory=$false)]
    [switch]$SetupRLS,
    
    [Parameter(Mandatory=$false)]
    [switch]$EnableScheduledRefresh
)

$ErrorActionPreference = 'Stop'

# ============================================================================
# Prerequisites
# ============================================================================
Write-Host "=== VisMan Power BI Deployment ===" -ForegroundColor Cyan
Write-Host "Workspace: $WorkspaceId"
Write-Host "PBIP:      $PbipPath"
Write-Host ""

# Check module
if (-not (Get-Module -ListAvailable -Name MicrosoftPowerBIMgmt)) {
    Write-Host "Installing MicrosoftPowerBIMgmt module..." -ForegroundColor Yellow
    Install-Module -Name MicrosoftPowerBIMgmt -Scope CurrentUser -Force
}

Import-Module MicrosoftPowerBIMgmt

# ============================================================================
# Authenticate
# ============================================================================
if ($ServicePrincipalId -and $env:PBI_CLIENT_SECRET) {
    Write-Host "Authenticating with Service Principal..." -ForegroundColor Yellow
    $securePwd = ConvertTo-SecureString -String $env:PBI_CLIENT_SECRET -AsPlainText -Force
    $credential = New-Object System.Management.Automation.PSCredential($ServicePrincipalId, $securePwd)
    Connect-PowerBIServiceAccount -Tenant $TenantId -ServicePrincipal -Credential $credential | Out-Null
} else {
    Write-Host "Interactive login..." -ForegroundColor Yellow
    Connect-PowerBIServiceAccount | Out-Null
}

# ============================================================================
# Convert PBIP → PBIX (needed for API upload)
# ============================================================================
$pbipDir = Split-Path -Path $PbipPath -Parent
$pbixTemp = Join-Path $pbipDir "VisMan.Analytics.pbix"

Write-Host "Converting PBIP → PBIX..." -ForegroundColor Yellow
# In practice, use pbi-tools or manual: 
# pbi-tools compile-pbix -source <pbip-dir>
# For this template, assume conversion already done.

if (-not (Test-Path $pbixTemp)) {
    Write-Host "⚠ PBIX file not found. Please generate via:" -ForegroundColor Yellow
    Write-Host "  pbi-tools compile-pbix -source $pbipDir -outPath $pbixTemp" -ForegroundColor Yellow
    Write-Host "  OR open $PbipPath in Power BI Desktop and Save-As PBIX." -ForegroundColor Yellow
    exit 1
}

# ============================================================================
# Upload PBIX
# ============================================================================
Write-Host "Uploading to workspace..." -ForegroundColor Yellow

$importResult = New-PowerBIReport -Path $pbixTemp -Name "VisMan Analytics" -WorkspaceId $WorkspaceId -ConflictAction CreateOrOverwrite

Write-Host "✅ Import complete. Report ID: $($importResult.Id)" -ForegroundColor Green

# ============================================================================
# Post-deploy configuration
# ============================================================================
if ($EnableScheduledRefresh) {
    Write-Host "Setting up scheduled refresh (4x/day)..." -ForegroundColor Yellow
    $refreshBody = @{
        value = @{
            enabled = $true
            days = @("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
            times = @("06:00", "10:00", "14:00", "18:00")
            localTimeZoneId = "Singapore Standard Time"
            notifyOption = "MailOnFailure"
        }
    } | ConvertTo-Json -Depth 5
    
    $datasetId = (Get-PowerBIDataset -WorkspaceId $WorkspaceId -Name "VisMan Analytics").Id
    Invoke-PowerBIRestMethod -Url "groups/$WorkspaceId/datasets/$datasetId/refreshSchedule" -Method Patch -Body $refreshBody
    Write-Host "✅ Scheduled refresh configured." -ForegroundColor Green
}

if ($SetupRLS) {
    Write-Host "Configuring RLS roles..." -ForegroundColor Yellow
    Write-Host "  → Run .\set-rls.ps1 with role→user mappings." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Deployment Complete ===" -ForegroundColor Green
Write-Host "Report URL: https://app.powerbi.com/groups/$WorkspaceId/reports/$($importResult.Id)"
