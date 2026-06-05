#!/usr/bin/env bash
#
# claude-backlog-kit uninstaller
# Removes slash commands and labels installed by install.sh.
#
# Does NOT touch CLAUDE.md or .gitignore — those edits are reversible by hand
# and removing them programmatically risks data loss.
#
# Usage:
#   bash <(curl -fsSL https://raw.githubusercontent.com/RBCHK/claude-backlog-kit/main/uninstall.sh)

set -euo pipefail

for bin in git gh; do
    if ! command -v "$bin" >/dev/null 2>&1; then
        echo "ERROR: $bin not installed" >&2
        exit 1
    fi
done

if ! gh auth status >/dev/null 2>&1; then
    echo "ERROR: gh CLI not authenticated. Run: gh auth login" >&2
    exit 1
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "ERROR: not inside a git repository" >&2
    exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
REPO_NAME="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || echo unknown)"
cd "$REPO_ROOT"

echo "==> Uninstalling claude-backlog-kit from ${REPO_NAME}"
echo ""

# --- 1. Slash commands -------------------------------------------------------

echo "==> Removing slash commands"
for cmd in ticket backlog take; do
    target=".claude/commands/${cmd}.md"
    if [ -f "$target" ]; then
        rm -f "$target"
        echo "  - removed ${target}"
    fi
done

# --- 2. Labels (best-effort) -------------------------------------------------

echo ""
echo "==> Removing labels (will preserve labels in use; gh emits a notice)"
LABELS=(
    "priority:high" "priority:medium" "priority:low"
    "type:bug" "type:feat" "type:refactor" "type:infra" "type:docs" "type:research"
    "area:auth" "area:ai" "area:cron" "area:billing" "area:ui" "area:content" "area:infra"
    "status:todo" "status:in-progress" "status:blocked" "status:review"
    "kind:manual-action"
)
for label in "${LABELS[@]}"; do
    if gh label delete "$label" --yes >/dev/null 2>&1; then
        echo "  - deleted ${label}"
    fi
done

# --- Done --------------------------------------------------------------------

echo ""
echo "✓ Uninstalled commands and labels."
echo "  CLAUDE.md and .gitignore left untouched — edit by hand if you want them clean."
