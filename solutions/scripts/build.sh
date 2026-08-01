#!/usr/bin/env bash
# =============================================================================
# build.sh — Build VisMan Solution Package (.zip)
# =============================================================================
# Runs on macOS/Linux. For Windows, use build.ps1.
#
# Prerequisites:
#   - Power Platform CLI: https://aka.ms/PowerAppsCLI
#     Install via: dotnet tool install --global Microsoft.PowerApps.CLI.Tool
#
# Usage:
#   ./build.sh                  # Build unmanaged solution (default: dev)
#   ./build.sh --managed        # Build managed solution
#   ./build.sh --version 2.1.0.0   # Override version
#   ./build.sh --output ../dist    # Custom output directory
# =============================================================================

set -euo pipefail

# ============================================================================
# Config
# ============================================================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SRC_DIR="$SCRIPT_DIR/../src"
OUTPUT_DIR="$SCRIPT_DIR/../dist"

SOLUTION_NAME="VisMan"
VERSION_DEFAULT="2.0.0.0"
PACKAGE_TYPE="Unmanaged"

# ============================================================================
# Colors
# ============================================================================
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }

# ============================================================================
# Parse arguments
# ============================================================================
VERSION="$VERSION_DEFAULT"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --managed) PACKAGE_TYPE="Managed"; shift ;;
        --version) VERSION="$2"; shift 2 ;;
        --output) OUTPUT_DIR="$2"; shift 2 ;;
        -h|--help)
            head -25 "$0" | tail -20
            exit 0 ;;
        *) log_error "Unknown arg: $1"; exit 1 ;;
    esac
done

ZIP_NAME="${SOLUTION_NAME}_${VERSION//./_}.zip"
OUTPUT_PATH="$OUTPUT_DIR/$ZIP_NAME"

# ============================================================================
# Preflight checks
# ============================================================================
log_info "=================================="
log_info "VisMan Solution Build"
log_info "=================================="
log_info "Solution:    $SOLUTION_NAME"
log_info "Version:     $VERSION"
log_info "Type:        $PACKAGE_TYPE"
log_info "Source:      $SRC_DIR"
log_info "Output:      $OUTPUT_PATH"
log_info "=================================="

# 1. Check pac CLI
if ! command -v pac &> /dev/null; then
    log_error "Power Platform CLI (pac) not installed."
    log_error "Install: dotnet tool install --global Microsoft.PowerApps.CLI.Tool"
    log_error "Or download: https://aka.ms/PowerAppsCLI"
    exit 1
fi
log_success "pac CLI found: $(pac --version | head -1)"

# 2. Check source directory
if [[ ! -d "$SRC_DIR/Other" ]]; then
    log_error "Solution source not found: $SRC_DIR/Other"
    log_error "Expected structure: src/Other/Solution.xml, src/Entities/..."
    exit 1
fi

# 3. Validate Solution.xml
SOLUTION_XML="$SRC_DIR/Other/Solution.xml"
if [[ ! -f "$SOLUTION_XML" ]]; then
    log_error "Missing: $SOLUTION_XML"
    exit 1
fi

# 4. Update version in Solution.xml (optional)
if [[ "$VERSION" != "$VERSION_DEFAULT" ]]; then
    log_info "Updating Version in Solution.xml to $VERSION..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|<Version>[^<]*</Version>|<Version>$VERSION</Version>|" "$SOLUTION_XML"
    else
        sed -i "s|<Version>[^<]*</Version>|<Version>$VERSION</Version>|" "$SOLUTION_XML"
    fi
fi

# ============================================================================
# Pack Canvas Apps
# ============================================================================
log_info ""
log_info "→ Packing Canvas Apps..."
CANVAS_APPS_DIR="$SRC_DIR/CanvasApps"

if [[ -d "$CANVAS_APPS_DIR" ]]; then
    for app_dir in "$CANVAS_APPS_DIR"/*/; do
        app_name=$(basename "$app_dir")
        if [[ -d "${app_dir}Src" ]]; then
            log_info "  Packing $app_name..."
            pac canvas pack \
                --sources "${app_dir}Src" \
                --msapp "${app_dir}${app_name}.msapp" \
                2>&1 | grep -v "^$" || true
            log_success "  → ${app_name}.msapp"
        else
            log_warn "  Skipping $app_name (no Src/ folder)"
        fi
    done
else
    log_warn "  No Canvas Apps folder found — skipping"
fi

# ============================================================================
# Prepare output directory
# ============================================================================
log_info ""
log_info "→ Preparing output..."
mkdir -p "$OUTPUT_DIR"
rm -f "$OUTPUT_PATH"

# ============================================================================
# Pack Solution
# ============================================================================
log_info ""
log_info "→ Running pac solution pack..."
pac solution pack \
    --zipfile "$OUTPUT_PATH" \
    --folder "$SRC_DIR" \
    --packagetype "$PACKAGE_TYPE" \
    2>&1

if [[ -f "$OUTPUT_PATH" ]]; then
    SIZE=$(du -h "$OUTPUT_PATH" | cut -f1)
    log_success ""
    log_success "=================================="
    log_success "Solution built successfully!"
    log_success "=================================="
    log_success "File:  $OUTPUT_PATH"
    log_success "Size:  $SIZE"
    log_success ""
    log_success "Next steps:"
    log_success "  1. Import to environment: pac solution import --path $OUTPUT_PATH"
    log_success "  2. Or upload manually: https://make.powerapps.com/ → Solutions → Import"
    log_success ""
else
    log_error "Build failed. Output file not created."
    exit 1
fi
