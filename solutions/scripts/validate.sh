#!/usr/bin/env bash
# =============================================================================
# validate.sh — Pre-flight validation for VisMan solution source
# =============================================================================
# Runs sanity checks BEFORE build to catch common issues early.
#
# Usage:
#   ./validate.sh
# =============================================================================

set -uo pipefail
# Note: -e disabled — we want to complete all checks, not exit on first fail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/../src"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

check_pass() { echo -e "${GREEN}✓${NC} $1"; ((PASS_COUNT++)); }
check_fail() { echo -e "${RED}✗${NC} $1"; ((FAIL_COUNT++)); }
check_warn() { echo -e "${YELLOW}⚠${NC} $1"; ((WARN_COUNT++)); }
section() { echo -e "\n${CYAN}▶ $1${NC}"; }

echo "==========================================="
echo "VisMan Solution Source Validation"
echo "==========================================="

# ============================================================================
# 1. Prerequisite tools
# ============================================================================
section "Prerequisites"

if command -v pac &> /dev/null; then
    check_pass "pac CLI installed ($(pac --version | head -1))"
else
    check_fail "pac CLI not installed → run: dotnet tool install --global Microsoft.PowerApps.CLI.Tool"
fi

if command -v xmllint &> /dev/null; then
    check_pass "xmllint installed"
else
    check_warn "xmllint not installed (XML validation limited)"
fi

if command -v jq &> /dev/null; then
    check_pass "jq installed"
else
    check_warn "jq not installed (JSON validation limited)"
fi

# ============================================================================
# 2. Required directory structure
# ============================================================================
section "Directory Structure"

REQUIRED_DIRS=(
    "Other"
    "Entities"
    "Workflows"
    "CanvasApps"
    "EnvironmentVariables"
    "ConnectionReferences"
)

for dir in "${REQUIRED_DIRS[@]}"; do
    if [[ -d "$SRC_DIR/$dir" ]]; then
        check_pass "src/$dir/ exists"
    else
        check_fail "Missing directory: src/$dir/"
    fi
done

# ============================================================================
# 3. Required files
# ============================================================================
section "Required Files"

REQUIRED_FILES=(
    "Other/Solution.xml"
    "Other/Customizations.xml"
    "Other/Relationships.xml"
    "EnvironmentVariables/environmentvariables.json"
    "ConnectionReferences/connectionreferences.json"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [[ -f "$SRC_DIR/$file" ]]; then
        check_pass "$file exists"
    else
        check_fail "Missing: src/$file"
    fi
done

# ============================================================================
# 4. Solution.xml validation
# ============================================================================
section "Solution.xml Validation"

SOLUTION_XML="$SRC_DIR/Other/Solution.xml"
if [[ -f "$SOLUTION_XML" ]]; then
    # Check XML well-formedness
    if command -v xmllint &> /dev/null; then
        if xmllint --noout "$SOLUTION_XML" 2>/dev/null; then
            check_pass "Solution.xml is well-formed XML"
        else
            check_fail "Solution.xml has XML errors"
        fi
    fi

    # Check UniqueName
    if grep -q "<UniqueName>VisMan</UniqueName>" "$SOLUTION_XML"; then
        check_pass "UniqueName: VisMan"
    else
        check_fail "UniqueName not set correctly"
    fi

    # Check Version
    VERSION=$(grep -oE "<Version>[0-9.]+</Version>" "$SOLUTION_XML" | head -1 | sed 's/<[^>]*>//g')
    if [[ -n "$VERSION" ]]; then
        check_pass "Version: $VERSION"
    else
        check_fail "Version not found"
    fi

    # Check Publisher
    if grep -q "<CustomizationPrefix>visman</CustomizationPrefix>" "$SOLUTION_XML"; then
        check_pass "Publisher prefix: visman"
    else
        check_fail "Publisher prefix not 'visman'"
    fi
fi

# ============================================================================
# 5. Entity definitions
# ============================================================================
section "Entity Definitions"

ENTITY_COUNT=$(find "$SRC_DIR/Entities" -maxdepth 1 -type d | tail -n +2 | wc -l | tr -d ' ')
if [[ "$ENTITY_COUNT" -gt 0 ]]; then
    check_pass "Found $ENTITY_COUNT entity folder(s)"
    for entity_dir in "$SRC_DIR/Entities"/*/; do
        entity_name=$(basename "$entity_dir")
        if [[ -f "${entity_dir}Entity.xml" ]]; then
            check_pass "  → $entity_name/Entity.xml"
        else
            check_warn "  → $entity_name (missing Entity.xml, use schema/tables.json + create-tables.ps1)"
        fi
    done
else
    check_warn "No entity folders found (use schema/tables.json → create-tables.ps1)"
fi

# ============================================================================
# 6. Flow definitions
# ============================================================================
section "Cloud Flows"

FLOW_COUNT=$(find "$SRC_DIR/Workflows" -maxdepth 1 -name "*.json" -type f | wc -l | tr -d ' ')
if [[ "$FLOW_COUNT" -gt 0 ]]; then
    check_pass "Found $FLOW_COUNT flow definition(s)"
    if command -v jq &> /dev/null; then
        for flow in "$SRC_DIR/Workflows"/*.json; do
            flow_name=$(basename "$flow" .json)
            if jq empty "$flow" &> /dev/null; then
                check_pass "  → $flow_name.json (valid JSON)"
            else
                check_fail "  → $flow_name.json (invalid JSON)"
            fi
        done
    fi
else
    check_warn "No flow definitions found"
fi

# ============================================================================
# 7. Canvas Apps
# ============================================================================
section "Canvas Apps"

for app_dir in "$SRC_DIR/CanvasApps"/*/; do
    if [[ -d "$app_dir" ]]; then
        app_name=$(basename "$app_dir")
        
        if [[ -f "${app_dir}CanvasManifest.json" ]]; then
            check_pass "$app_name/CanvasManifest.json exists"
        else
            check_fail "$app_name missing CanvasManifest.json"
        fi
        
        if [[ -f "${app_dir}Src/App.pa.yaml" ]]; then
            check_pass "  → $app_name/Src/App.pa.yaml"
        else
            check_warn "  → $app_name/Src/App.pa.yaml missing"
        fi
    fi
done

# ============================================================================
# 8. Schema JSON validation
# ============================================================================
section "Schema Files"

SCHEMA_FILE="$SCRIPT_DIR/../schema/tables.json"
if [[ -f "$SCHEMA_FILE" ]]; then
    check_pass "schema/tables.json exists"
    if command -v jq &> /dev/null; then
        if jq empty "$SCHEMA_FILE" &> /dev/null; then
            check_pass "  → Valid JSON"
            TABLE_COUNT=$(jq '.tables | length' "$SCHEMA_FILE")
            check_pass "  → $TABLE_COUNT tables defined"
        else
            check_fail "  → Invalid JSON"
        fi
    fi
else
    check_warn "schema/tables.json missing"
fi

# ============================================================================
# Summary
# ============================================================================
echo ""
echo "==========================================="
echo "Validation Summary"
echo "==========================================="
echo -e "  ${GREEN}Passed:  $PASS_COUNT${NC}"
if [[ $WARN_COUNT -gt 0 ]]; then
    echo -e "  ${YELLOW}Warnings: $WARN_COUNT${NC}"
fi
if [[ $FAIL_COUNT -gt 0 ]]; then
    echo -e "  ${RED}Failed:  $FAIL_COUNT${NC}"
    echo ""
    echo "❌ Validation failed. Fix errors above before building."
    exit 1
else
    echo ""
    echo "✅ Validation passed. Ready to build."
    echo ""
    echo "Next: ./build.sh"
fi
