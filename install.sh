#!/usr/bin/env bash
#
# claude-backlog-kit installer
# https://github.com/RBCHK/claude-backlog-kit
#
# Installs three Claude Code slash-commands (/ticket, /backlog, /take),
# a recommended label taxonomy, and a CLAUDE.md doc block into the
# current git repository. Idempotent — safe to re-run.
#
# Usage:
#   bash <(curl -fsSL https://raw.githubusercontent.com/RBCHK/claude-backlog-kit/main/install.sh)
#
# Override the source (for forks / pinned versions):
#   CLAUDE_BACKLOG_KIT_REPO=you/your-fork CLAUDE_BACKLOG_KIT_BRANCH=v1 bash <(curl ...)

set -euo pipefail

KIT_REPO="${CLAUDE_BACKLOG_KIT_REPO:-RBCHK/claude-backlog-kit}"
KIT_BRANCH="${CLAUDE_BACKLOG_KIT_BRANCH:-main}"
KIT_RAW="https://raw.githubusercontent.com/${KIT_REPO}/${KIT_BRANCH}"

# --- Preflight ---------------------------------------------------------------

for bin in git gh curl; do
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

if ! gh repo view >/dev/null 2>&1; then
    echo "ERROR: no GitHub remote detected for this repository" >&2
    echo "       Run 'gh repo create' or 'git remote add origin ...' first." >&2
    exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
REPO_NAME="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
cd "$REPO_ROOT"

echo "==> Installing claude-backlog-kit into ${REPO_NAME}"
echo "    Source: ${KIT_REPO}@${KIT_BRANCH}"
echo ""

# --- 1. Slash commands -------------------------------------------------------

echo "==> Installing slash commands"
mkdir -p .claude/commands
for cmd in ticket backlog take; do
    target=".claude/commands/${cmd}.md"
    if [ -f "$target" ] && ! diff -q "$target" <(curl -fsSL "${KIT_RAW}/commands/${cmd}.md") >/dev/null 2>&1; then
        echo "  - ${target} (overwriting modified file — backup at ${target}.bak)"
        cp "$target" "${target}.bak"
    else
        echo "  - ${target}"
    fi
    curl -fsSL "${KIT_RAW}/commands/${cmd}.md" -o "$target"
done

# --- 2. Labels (idempotent via --force) --------------------------------------

echo ""
echo "==> Creating labels"
tmp_labels="$(mktemp)"
trap 'rm -f "$tmp_labels"' EXIT

curl -fsSL "${KIT_RAW}/labels.tsv" -o "$tmp_labels"

# labels.tsv format: name<TAB>color<TAB>description, lines starting with # ignored
while IFS=$'\t' read -r label color description; do
    case "$label" in
        ''|'#'*) continue ;;
    esac
    if gh label create "$label" --color "$color" --description "$description" --force >/dev/null 2>&1; then
        echo "  - ${label}"
    else
        echo "  ! failed to create ${label} (continuing)" >&2
    fi
done < "$tmp_labels"

# --- 3. CLAUDE.md doc block --------------------------------------------------

echo ""
block_marker="## Backlog Management"
block_file="$(mktemp)"
trap 'rm -f "$tmp_labels" "$block_file"' EXIT
curl -fsSL "${KIT_RAW}/claude-md-block.md" -o "$block_file"

if [ ! -f CLAUDE.md ]; then
    echo "==> Creating CLAUDE.md with Backlog Management block"
    cp "$block_file" CLAUDE.md
elif ! grep -qF "$block_marker" CLAUDE.md; then
    echo "==> Appending Backlog Management block to CLAUDE.md"
    printf "\n" >> CLAUDE.md
    cat "$block_file" >> CLAUDE.md
else
    echo "==> CLAUDE.md already has '${block_marker}' — skipping"
fi

# --- 4. .gitignore -----------------------------------------------------------

gitignore_line=".claude/backlog-notes.md"
if [ ! -f .gitignore ]; then
    echo "==> Creating .gitignore with ${gitignore_line}"
    echo "$gitignore_line" > .gitignore
elif ! grep -qxF "$gitignore_line" .gitignore; then
    echo "==> Adding ${gitignore_line} to .gitignore"
    printf "\n%s\n" "$gitignore_line" >> .gitignore
else
    echo "==> .gitignore already has ${gitignore_line} — skipping"
fi

# --- Done --------------------------------------------------------------------

echo ""
echo "✓ Installed claude-backlog-kit into ${REPO_NAME}"
echo ""
echo "  Try it in Claude Code:"
echo "    /ticket \"my first ticket\""
echo "    /backlog"
echo "    /take <num-or-search>"
echo ""
echo "  ⚠  Tailor your area:* labels — they ship as generic placeholders (ui/core/infra)."
echo "     Rename/extend to match this project's subsystems. Inspect with:"
echo "       gh label list | grep area:"
echo ""
echo "  Optional add-ons (see README):"
echo "    - hooks/post-tool-use.sh   auto-log backlog actions to .claude/backlog-notes.md"
