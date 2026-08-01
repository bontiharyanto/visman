#!/usr/bin/env bash
# =============================================================================
# init-env.sh — First-time environment setup for VisMan development
# =============================================================================
# One-shot setup script yang:
#   1. Verify prerequisites (dotnet, pac)
#   2. Prompt for target environment URL
#   3. Create pac auth profile
#   4. Create publisher (if not exists)
#   5. Create empty solution shell (if not exists)
#   6. Optionally run create-tables.ps1
#
# Usage:
#   ./init-env.sh
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}==========================================${NC}"
echo -e "${CYAN}VisMan Development Environment Setup${NC}"
echo -e "${CYAN}==========================================${NC}"
echo ""

# ============================================================================
# 1. Prerequisites
# ============================================================================
echo -e "${CYAN}[1/6] Checking prerequisites...${NC}"

if ! command -v dotnet &> /dev/null; then
    echo -e "${RED}✗ .NET SDK not installed.${NC}"
    echo "   Install from: https://dotnet.microsoft.com/download"
    exit 1
fi
DOTNET_VERSION=$(dotnet --version)
echo -e "${GREEN}✓ .NET SDK $DOTNET_VERSION${NC}"

if ! command -v pac &> /dev/null; then
    echo -e "${YELLOW}⚠ pac CLI not installed. Installing...${NC}"
    dotnet tool install --global Microsoft.PowerApps.CLI.Tool
    echo -e "${GREEN}✓ pac CLI installed${NC}"
else
    echo -e "${GREEN}✓ pac CLI installed ($(pac --version | head -1))${NC}"
fi

# ============================================================================
# 2. Environment URL
# ============================================================================
echo ""
echo -e "${CYAN}[2/6] Target Environment${NC}"
echo "Enter your Power Platform environment URL"
echo "  Example: https://orgXXXXXX.crm5.dynamics.com"
read -rp "Environment URL: " ENV_URL

if [[ -z "$ENV_URL" || ! "$ENV_URL" =~ ^https:// ]]; then
    echo -e "${RED}✗ Invalid URL${NC}"
    exit 1
fi

# ============================================================================
# 3. Authenticate
# ============================================================================
echo ""
echo -e "${CYAN}[3/6] Authenticating pac CLI...${NC}"
pac auth create --url "$ENV_URL" --name "visman-dev"
echo -e "${GREEN}✓ Authenticated to $ENV_URL${NC}"

# ============================================================================
# 4. Publisher
# ============================================================================
echo ""
echo -e "${CYAN}[4/6] Publisher setup${NC}"
echo "Creating publisher 'bontiharyanto' with prefix 'visman'..."
echo ""

# Publisher is created as part of solution import, or manually via portal
echo -e "${YELLOW}Note: Publisher will be created automatically when the solution is imported.${NC}"
echo "  Manual verification: https://make.powerapps.com → Solutions → Publisher"

# ============================================================================
# 5. Create tables (optional)
# ============================================================================
echo ""
echo -e "${CYAN}[5/6] Create Dataverse tables${NC}"
read -rp "Create tables from schema/tables.json now? (y/N) " CREATE_TABLES

if [[ "$CREATE_TABLES" =~ ^[Yy]$ ]]; then
    if command -v pwsh &> /dev/null; then
        pwsh -File "$SCRIPT_DIR/create-tables.ps1" -EnvironmentUrl "$ENV_URL"
    else
        echo -e "${YELLOW}⚠ pwsh (PowerShell 7+) not installed. Install to run create-tables.ps1${NC}"
        echo "   Install: https://learn.microsoft.com/powershell/scripting/install/installing-powershell"
        echo "   Or create tables manually at: $ENV_URL"
    fi
else
    echo -e "${YELLOW}Skipped table creation.${NC}"
    echo "   Run manually later: pwsh scripts/create-tables.ps1 -EnvironmentUrl $ENV_URL"
fi

# ============================================================================
# 6. Next steps
# ============================================================================
echo ""
echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}Setup complete!${NC}"
echo -e "${GREEN}==========================================${NC}"
echo ""
echo "Next steps:"
echo ""
echo "  1. Validate source:"
echo "     ./validate.sh"
echo ""
echo "  2. Build solution:"
echo "     ./build.sh"
echo ""
echo "  3. Import to environment:"
echo "     pac solution import --path ../dist/VisMan_2_0_0_0.zip"
echo ""
echo "  4. Or auto-import build+deploy:"
echo "     ./build.sh && pac solution import --path ../dist/VisMan_2_0_0_0.zip"
echo ""
