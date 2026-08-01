#Requires -Version 7.0
<#
.SYNOPSIS
    Creates VisMan Dataverse tables from tables.json schema.

.DESCRIPTION
    Reads solutions/schema/tables.json and creates all tables + columns via
    Dataverse Web API (POST /api/data/v9.2/EntityDefinitions).

    Idempotent: skips existing tables & columns. Safe to re-run.

.PARAMETER EnvironmentUrl
    Your Power Platform environment URL, e.g. https://orgxxxxxx.crm.dynamics.com

.PARAMETER SchemaFile
    Path to tables.json. Default: ../schema/tables.json (relative to this script)

.PARAMETER Verbose
    Show detailed output.

.EXAMPLE
    .\create-tables.ps1 -EnvironmentUrl "https://org12345.crm5.dynamics.com"

.EXAMPLE
    .\create-tables.ps1 -EnvironmentUrl $env:PP_ENV_URL -SchemaFile "..\schema\tables.json" -Verbose

.NOTES
    Prerequisites:
      1. PowerShell 7+ (pwsh)
      2. Power Platform CLI (pac) - https://aka.ms/PowerAppsCLI
      3. Authenticate first:  pac auth create --url https://orgxxxxx.crm.dynamics.com

    Author: Bonti Haryanto
    Version: 2.0.0
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$EnvironmentUrl,

    [Parameter(Mandatory = $false)]
    [string]$SchemaFile = (Join-Path $PSScriptRoot ".." "schema" "tables.json"),

    [Parameter(Mandatory = $false)]
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

# ============================================================================
# Helper Functions
# ============================================================================

function Write-Section {
    param([string]$Message)
    Write-Host ""
    Write-Host "===============================================================" -ForegroundColor Cyan
    Write-Host $Message -ForegroundColor Cyan
    Write-Host "===============================================================" -ForegroundColor Cyan
}

function Get-AccessToken {
    <#
    .SYNOPSIS
        Get access token via pac CLI authentication.
    #>
    Write-Verbose "Fetching access token via pac auth..."
    $tokenResult = pac auth list --json 2>&1 | ConvertFrom-Json
    if (-not $tokenResult) {
        throw "No pac auth profile found. Run: pac auth create --url $EnvironmentUrl"
    }

    # Use the current active profile's token
    $token = (& pac org who --json 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to authenticate to $EnvironmentUrl. Run: pac auth create --url $EnvironmentUrl"
    }

    # For actual token retrieval, use az CLI as fallback
    $azToken = az account get-access-token --resource $EnvironmentUrl --query accessToken -o tsv 2>&1
    if ($LASTEXITCODE -ne 0) {
        # Fallback: use pac's implicit auth
        Write-Warning "az CLI not authenticated. Falling back to pac CLI implicit auth via API calls."
        return $null   # pac will handle auth for pac api commands
    }
    return $azToken.Trim()
}

function Invoke-DataverseApi {
    param(
        [string]$Method,
        [string]$Path,
        [object]$Body,
        [string]$Token
    )

    $url = "$EnvironmentUrl/api/data/v9.2/$Path"
    $headers = @{
        "Accept"                     = "application/json"
        "OData-MaxVersion"           = "4.0"
        "OData-Version"              = "4.0"
        "MSCRM.SolutionUniqueName"   = "VisMan"
    }
    if ($Token) {
        $headers["Authorization"] = "Bearer $Token"
    }

    $params = @{
        Uri     = $url
        Method  = $Method
        Headers = $headers
    }

    if ($Body) {
        $params["Body"] = ($Body | ConvertTo-Json -Depth 20 -Compress)
        $params["ContentType"] = "application/json; charset=utf-8"
    }

    if ($DryRun) {
        Write-Host "  [DRY RUN] $Method $url" -ForegroundColor Yellow
        if ($Body) { Write-Host "    Body: $($params.Body)" -ForegroundColor Gray }
        return @{ dryRun = $true }
    }

    try {
        $response = Invoke-RestMethod @params -ErrorAction Stop
        return $response
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        if ($statusCode -eq 409 -or $statusCode -eq 412) {
            Write-Verbose "  Already exists (HTTP $statusCode): $Path"
            return @{ exists = $true }
        }
        throw
    }
}

function Convert-TypeToDataverse {
    param([hashtable]$Column, [string]$TableLogicalName, [string]$Prefix)

    $attr = @{
        "@odata.type" = "Microsoft.Dynamics.CRM.StringAttributeMetadata"
        SchemaName    = $Column.logicalName
        RequiredLevel = @{
            Value                  = if ($Column.required) { "ApplicationRequired" } else { "None" }
            CanBeChanged           = $true
            ManagedPropertyLogicalName = "canmodifyrequirementlevelsettings"
        }
        DisplayName = @{
            LocalizedLabels = @(@{
                Label        = $Column.displayName
                LanguageCode = 1033
            })
        }
    }

    switch ($Column.type) {
        "string" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.StringAttributeMetadata"
            $attr.MaxLength = if ($Column.maxLength) { $Column.maxLength } else { 100 }
            $attr.FormatName = @{ Value = "Text" }
        }
        "email" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.StringAttributeMetadata"
            $attr.MaxLength = if ($Column.maxLength) { $Column.maxLength } else { 100 }
            $attr.FormatName = @{ Value = "Email" }
        }
        "phone" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.StringAttributeMetadata"
            $attr.MaxLength = if ($Column.maxLength) { $Column.maxLength } else { 50 }
            $attr.FormatName = @{ Value = "Phone" }
        }
        "url" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.StringAttributeMetadata"
            $attr.MaxLength = if ($Column.maxLength) { $Column.maxLength } else { 500 }
            $attr.FormatName = @{ Value = "Url" }
        }
        "memo" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.MemoAttributeMetadata"
            $attr.MaxLength = if ($Column.maxLength) { $Column.maxLength } else { 2000 }
            $attr.Format = "TextArea"
        }
        "integer" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.IntegerAttributeMetadata"
            $attr.MinValue = if ($null -ne $Column.minValue) { $Column.minValue } else { -2147483648 }
            $attr.MaxValue = if ($null -ne $Column.maxValue) { $Column.maxValue } else { 2147483647 }
            $attr.Format = "None"
        }
        "decimal" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.DecimalAttributeMetadata"
            $attr.Precision = if ($Column.precision) { $Column.precision } else { 2 }
            $attr.MinValue = if ($null -ne $Column.minValue) { $Column.minValue } else { -100000000000 }
            $attr.MaxValue = if ($null -ne $Column.maxValue) { $Column.maxValue } else { 100000000000 }
        }
        "boolean" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.BooleanAttributeMetadata"
            $attr.OptionSet = @{
                "@odata.type" = "Microsoft.Dynamics.CRM.BooleanOptionSetMetadata"
                TrueOption    = @{
                    Value = 1
                    Label = @{ LocalizedLabels = @(@{ Label = "Yes"; LanguageCode = 1033 }) }
                }
                FalseOption   = @{
                    Value = 0
                    Label = @{ LocalizedLabels = @(@{ Label = "No"; LanguageCode = 1033 }) }
                }
            }
            $attr.DefaultValue = if ($null -ne $Column.defaultValue) { $Column.defaultValue } else { $false }
        }
        "datetime" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.DateTimeAttributeMetadata"
            $attr.Format = "DateAndTime"
            $attr.DateTimeBehavior = @{ Value = "UserLocal" }
        }
        "choice" {
            $attr["@odata.type"] = "Microsoft.Dynamics.CRM.PicklistAttributeMetadata"
            $options = @()
            foreach ($opt in $Column.options) {
                $options += @{
                    Value = $opt.value
                    Label = @{ LocalizedLabels = @(@{ Label = $opt.label; LanguageCode = 1033 }) }
                }
            }
            $attr.OptionSet = @{
                "@odata.type"      = "Microsoft.Dynamics.CRM.OptionSetMetadata"
                Options            = $options
                IsGlobal           = $false
                OptionSetType      = "Picklist"
            }
            if ($null -ne $Column.defaultValue) {
                $attr.DefaultFormValue = $Column.defaultValue
            }
        }
        "lookup" {
            # Lookup requires a separate relationship creation POST — see New-Lookup helper below
            return $null   # Skip; handled separately
        }
        default {
            Write-Warning "  Unknown column type: $($Column.type) for $($Column.logicalName)"
            return $null
        }
    }

    return $attr
}

function New-DataverseTable {
    param([hashtable]$TableDef, [string]$Token)

    $logicalName = $TableDef.logicalName
    $displayName = $TableDef.displayName
    $primary = $TableDef.primaryColumn

    Write-Host "  [Table] $logicalName ($displayName)" -ForegroundColor White

    $entityDef = @{
        "@odata.type"           = "Microsoft.Dynamics.CRM.EntityMetadata"
        SchemaName              = $logicalName
        DisplayName             = @{
            LocalizedLabels = @(@{ Label = $displayName; LanguageCode = 1033 })
        }
        DisplayCollectionName   = @{
            LocalizedLabels = @(@{ Label = $TableDef.displayCollectionName; LanguageCode = 1033 })
        }
        Description             = @{
            LocalizedLabels = @(@{ Label = $TableDef.description; LanguageCode = 1033 })
        }
        HasActivities           = [bool]$TableDef.hasActivities
        HasNotes                = [bool]$TableDef.hasNotes
        IsActivity              = $false
        OwnershipType           = if ($TableDef.ownership -eq "OrganizationOwned") { "OrganizationOwned" } elseif ($TableDef.ownership -eq "None") { "None" } else { "UserOwned" }
        PrimaryNameAttribute    = $primary.logicalName
        IsAuditEnabled          = @{ Value = [bool]$TableDef.audit }
        Attributes              = @(
            # Primary attribute
            @{
                "@odata.type"     = "Microsoft.Dynamics.CRM.StringAttributeMetadata"
                SchemaName        = $primary.logicalName
                RequiredLevel     = @{ Value = "ApplicationRequired" }
                MaxLength         = if ($primary.maxLength) { $primary.maxLength } else { 100 }
                FormatName        = @{ Value = "Text" }
                IsPrimaryName     = $true
                DisplayName       = @{
                    LocalizedLabels = @(@{ Label = $primary.displayName; LanguageCode = 1033 })
                }
                Description       = @{
                    LocalizedLabels = @(@{ Label = "Primary name of the record"; LanguageCode = 1033 })
                }
            }
        )
    }

    # Create the entity
    Write-Verbose "    Creating entity..."
    $result = Invoke-DataverseApi -Method "POST" -Path "EntityDefinitions" -Body $entityDef -Token $Token
    if ($result.exists) {
        Write-Host "    -> Already exists, skipping table creation" -ForegroundColor Yellow
    } else {
        Write-Host "    -> Table created" -ForegroundColor Green
    }

    # Add columns (non-primary, non-lookup)
    $lookupColumns = @()
    foreach ($col in $TableDef.columns) {
        if ($col.type -eq "lookup") {
            $lookupColumns += $col
            continue
        }
        $attrBody = Convert-TypeToDataverse -Column $col -TableLogicalName $logicalName -Prefix "visman"
        if ($null -eq $attrBody) { continue }

        Write-Verbose "    Adding column: $($col.logicalName)"
        $result = Invoke-DataverseApi -Method "POST" -Path "EntityDefinitions(LogicalName='$logicalName')/Attributes" -Body $attrBody -Token $Token
        if ($result.exists) {
            Write-Host "      -> $($col.logicalName): already exists" -ForegroundColor Gray
        } else {
            Write-Host "      -> $($col.logicalName): created" -ForegroundColor Green
        }
    }

    # Handle lookup columns (create relationship)
    foreach ($col in $lookupColumns) {
        Write-Verbose "    Adding lookup: $($col.logicalName) -> $($col.targetTable)"
        New-DataverseLookup -SourceTable $logicalName -Column $col -Token $Token
    }
}

function New-DataverseLookup {
    param(
        [string]$SourceTable,
        [hashtable]$Column,
        [string]$Token
    )

    $relationshipName = "$SourceTable" + "_" + $Column.targetTable
    # Truncate to 100 chars if too long
    if ($relationshipName.Length -gt 100) {
        $relationshipName = $relationshipName.Substring(0, 100)
    }

    $lookupBody = @{
        "@odata.type"       = "Microsoft.Dynamics.CRM.OneToManyRelationshipMetadata"
        SchemaName          = $relationshipName
        ReferencedEntity    = $Column.targetTable
        ReferencingEntity   = $SourceTable
        Lookup              = @{
            "@odata.type"   = "Microsoft.Dynamics.CRM.LookupAttributeMetadata"
            SchemaName      = $Column.logicalName
            DisplayName     = @{
                LocalizedLabels = @(@{ Label = $Column.displayName; LanguageCode = 1033 })
            }
            RequiredLevel   = @{ Value = if ($Column.required) { "ApplicationRequired" } else { "None" } }
        }
        AssociatedMenuConfiguration = @{
            Behavior = "UseCollectionName"
            Group    = "Details"
            Label    = @{
                LocalizedLabels = @(@{ Label = $Column.displayName; LanguageCode = 1033 })
            }
            Order    = 10000
        }
        CascadeConfiguration = @{
            Assign      = "NoCascade"
            Delete      = if ($Column.required) { "Restrict" } else { "RemoveLink" }
            Merge       = "NoCascade"
            Reparent    = "NoCascade"
            Share       = "NoCascade"
            Unshare     = "NoCascade"
        }
    }

    $result = Invoke-DataverseApi -Method "POST" -Path "RelationshipDefinitions" -Body $lookupBody -Token $Token
    if ($result.exists) {
        Write-Host "      -> $($Column.logicalName) (lookup): already exists" -ForegroundColor Gray
    } else {
        Write-Host "      -> $($Column.logicalName) (lookup -> $($Column.targetTable)): created" -ForegroundColor Green
    }
}

# ============================================================================
# Main
# ============================================================================

Write-Section "VisMan Dataverse Table Creator"
Write-Host "Environment: $EnvironmentUrl"
Write-Host "Schema File: $SchemaFile"
Write-Host "Dry Run    : $DryRun"

if (-not (Test-Path $SchemaFile)) {
    throw "Schema file not found: $SchemaFile"
}

$schema = Get-Content $SchemaFile -Raw | ConvertFrom-Json -AsHashtable

Write-Section "Publisher: $($schema.publisher.displayName) ($($schema.publisher.prefix))"
Write-Host "Solution: $($schema.solution.displayName) v$($schema.solution.version)"
Write-Host "Total Tables: $($schema.tables.Count)"

$token = $null
if (-not $DryRun) {
    $token = Get-AccessToken
}

Write-Section "Creating Tables..."

$successCount = 0
$failCount = 0

foreach ($table in $schema.tables) {
    try {
        New-DataverseTable -TableDef $table -Token $token
        $successCount++
    } catch {
        Write-Host "  [ERROR] $($table.logicalName): $_" -ForegroundColor Red
        $failCount++
    }
}

Write-Section "Summary"
Write-Host "Success: $successCount" -ForegroundColor Green
Write-Host "Failed : $failCount" -ForegroundColor $(if ($failCount -gt 0) { "Red" } else { "Green" })
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Verify tables at: $EnvironmentUrl/main.aspx?forceUCI=1&pagetype=entitylist&etn=visman_visitor"
Write-Host "  2. Import Cloud Flows:  ../scripts/import-flows.ps1"
Write-Host "  3. Import Canvas Apps:  ../scripts/import-canvas-apps.ps1"
Write-Host "  4. Or pack whole solution: ../scripts/pack.ps1"
Write-Host ""
