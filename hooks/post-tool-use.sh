#!/usr/bin/env bash
#
# Optional PostToolUse hook for claude-backlog-kit
# Appends a line to .claude/backlog-notes.md whenever Claude runs `gh issue create`
# or `gh issue close`. Eliminates the discipline problem of forgetting to log.
#
# Install:
#   1. Copy this file to .claude/hooks/post-tool-use-backlog-kit.sh in your project
#   2. chmod +x .claude/hooks/post-tool-use-backlog-kit.sh
#   3. Register in .claude/settings.json under hooks.PostToolUse:
#
#      {
#        "hooks": {
#          "PostToolUse": [
#            {
#              "matcher": "Bash",
#              "hooks": [
#                { "type": "command", "command": "$CLAUDE_PROJECT_DIR/.claude/hooks/post-tool-use-backlog-kit.sh" }
#              ]
#            }
#          ]
#        }
#      }
#
# Requires: jq (for parsing the hook JSON payload).

set -euo pipefail

# Read hook JSON from stdin
input="$(cat)"

# Only act on Bash tool calls
tool_name=$(printf '%s' "$input" | jq -r '.tool_name // empty')
[ "$tool_name" = "Bash" ] || exit 0

command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')

# Detect gh issue create/close
case "$command" in
    *"gh issue create"*) action="created" ;;
    *"gh issue close "*) action="closed"  ;;
    *) exit 0 ;;
esac

# Try to extract issue number from tool_response (best effort)
response=$(printf '%s' "$input" | jq -r '.tool_response // empty')
num=$(printf '%s' "$response" | grep -oE 'issues/[0-9]+' | head -1 | tr -dc '0-9' || true)

if [ -z "$num" ]; then
    num=$(printf '%s' "$response" | grep -oE '#[0-9]+' | head -1 | tr -dc '0-9' || true)
fi

[ -n "$num" ] || exit 0

# Resolve project root
project_root="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || echo .)}"
notes_file="${project_root}/.claude/backlog-notes.md"

mkdir -p "$(dirname "$notes_file")"
timestamp=$(date '+%Y-%m-%d %H:%M')
printf '%s | %s #%s | (auto-logged) | \n' "$timestamp" "$action" "$num" >> "$notes_file"
