#!/usr/bin/env bash
# ============================================================================
# setup-macos.sh — One-shot macOS setup for VisMan development
# ============================================================================
# Installs all required tools via Homebrew:
#   • .NET SDK (for pac CLI)
#   • PowerShell 7 (optional)
#   • Node.js 20+
#   • jq (JSON processor)
#   • GitHub CLI
#   • pac CLI (via dotnet tool)
#
# Usage:
#   bash solutions/scripts/setup-macos.sh
#
# Idempotent — safe to re-run.
# ============================================================================

set -uo pipefail

# Colors
G='\033[0;32m'; R='\033[0;31m'; Y='\033[1;33m'; B='\033[0;34m'; N='\033[0m'

echo -e "${B}═══════════════════════════════════════════════════════════${N}"
echo -e "${B}   🍎  VisMan macOS Setup${N}"
echo -e "${B}═══════════════════════════════════════════════════════════${N}"
echo ""

# ─── Verify macOS ────────────────────────────────────────────────────────
if [[ "$(uname)" != "Darwin" ]]; then
    echo -e "${R}❌ This script is for macOS only. Detected: $(uname)${N}"
    exit 1
fi

MACOS_VERSION=$(sw_vers -productVersion)
ARCH=$(uname -m)
echo -e "${G}✅ macOS $MACOS_VERSION ($ARCH)${N}"
echo ""

# ─── 1. Homebrew ─────────────────────────────────────────────────────────
echo -e "${B}1/6 — Homebrew${N}"
if ! command -v brew &>/dev/null; then
    echo -e "${Y}Installing Homebrew...${N}"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    
    # Setup PATH for Apple Silicon
    if [[ "$ARCH" == "arm64" ]]; then
        echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
        eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
else
    echo -e "${G}✅ Homebrew already installed: $(brew --version | head -1)${N}"
fi
echo ""

# ─── 2. Node.js ──────────────────────────────────────────────────────────
echo -e "${B}2/6 — Node.js${N}"
if ! command -v node &>/dev/null; then
    echo -e "${Y}Installing Node.js...${N}"
    brew install node
else
    NODE_VER=$(node --version)
    NODE_MAJOR=$(echo "$NODE_VER" | cut -d. -f1 | tr -d 'v')
    if (( NODE_MAJOR < 20 )); then
        echo -e "${Y}⚠  Node.js $NODE_VER is old. Upgrading...${N}"
        brew upgrade node
    else
        echo -e "${G}✅ Node.js $NODE_VER${N}"
    fi
fi
echo ""

# ─── 3. .NET SDK ─────────────────────────────────────────────────────────
echo -e "${B}3/6 — .NET SDK (for pac CLI)${N}"
if ! command -v dotnet &>/dev/null; then
    echo -e "${Y}Installing .NET SDK...${N}"
    brew install --cask dotnet-sdk
else
    echo -e "${G}✅ .NET $(dotnet --version)${N}"
fi
echo ""

# ─── 4. PowerShell 7 (optional but recommended) ──────────────────────────
echo -e "${B}4/6 — PowerShell 7 (optional)${N}"
if ! command -v pwsh &>/dev/null; then
    echo -e "${Y}Installing PowerShell 7...${N}"
    brew install --cask powershell || echo -e "${Y}⚠  PowerShell install failed (optional, continuing)${N}"
else
    echo -e "${G}✅ PowerShell $(pwsh --version)${N}"
fi
echo ""

# ─── 5. GitHub CLI + jq ──────────────────────────────────────────────────
echo -e "${B}5/6 — GitHub CLI + jq${N}"
for tool in gh jq; do
    if ! command -v $tool &>/dev/null; then
        echo -e "${Y}Installing $tool...${N}"
        brew install $tool
    else
        echo -e "${G}✅ $tool already installed${N}"
    fi
done
echo ""

# ─── 6. pac CLI (Power Platform) ─────────────────────────────────────────
echo -e "${B}6/6 — pac CLI (Power Platform)${N}"
if ! command -v pac &>/dev/null; then
    echo -e "${Y}Installing pac CLI...${N}"
    dotnet tool install --global Microsoft.PowerApps.CLI.Tool
    
    # Add to PATH if not already there
    if [[ ":$PATH:" != *":$HOME/.dotnet/tools:"* ]]; then
        echo 'export PATH="$PATH:$HOME/.dotnet/tools"' >> ~/.zshrc
        export PATH="$PATH:$HOME/.dotnet/tools"
    fi
else
    echo -e "${G}✅ pac CLI $(pac --version 2>&1 | head -1)${N}"
fi
echo ""

# ─── Verify all tools ────────────────────────────────────────────────────
echo -e "${B}═══════════════════════════════════════════════════════════${N}"
echo -e "${B}   Verification${N}"
echo -e "${B}═══════════════════════════════════════════════════════════${N}"

ALL_GOOD=true
check() {
    local name="$1"
    local cmd="$2"
    if command -v "$cmd" &>/dev/null; then
        echo -e "  ${G}✅ $name — $($cmd --version 2>&1 | head -1)${N}"
    else
        echo -e "  ${R}❌ $name — NOT FOUND${N}"
        ALL_GOOD=false
    fi
}

check "Node.js" "node"
check ".NET" "dotnet"
check "PowerShell 7" "pwsh"
check "GitHub CLI" "gh"
check "jq" "jq"
check "pac CLI" "pac"

echo ""
if $ALL_GOOD; then
    echo -e "${G}═══════════════════════════════════════════════════════════${N}"
    echo -e "${G}   🎉 Setup Complete!${N}"
    echo -e "${G}═══════════════════════════════════════════════════════════${N}"
    echo ""
    echo -e "${B}Next steps:${N}"
    echo -e "  1. Authenticate to Power Platform:"
    echo -e "     ${Y}pac auth create --url https://YOUR-ENV.crm.dynamics.com${N}"
    echo ""
    echo -e "  2. Login to GitHub CLI:"
    echo -e "     ${Y}gh auth login${N}"
    echo ""
    echo -e "  3. Test the tools:"
    echo -e "     ${Y}node solutions/scripts/generators/generate-entities.js --help${N}"
    echo -e "     ${Y}cd solutions/tests/powerfx && npm test${N}"
    echo ""
    echo -e "  4. Full guide: ${Y}docs/MACOS_GUIDE.md${N}"
    echo ""
    echo -e "${Y}⚠  Restart your terminal (or run 'source ~/.zshrc') to activate PATH changes.${N}"
else
    echo -e "${R}═══════════════════════════════════════════════════════════${N}"
    echo -e "${R}   ⚠  Setup incomplete — some tools missing${N}"
    echo -e "${R}═══════════════════════════════════════════════════════════${N}"
    echo -e "See ${Y}docs/MACOS_GUIDE.md${N} for manual installation."
    exit 1
fi
