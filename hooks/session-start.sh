#!/bin/sh
# Passive mode: put the orchestrate gate into every new session.
skill="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}/skills/orchestrate"
printf 'Passive mode of grimoire:orchestrate: apply it to every interactive request without being asked.\nSkill directory: %s\n\n' "$skill"
awk 'NR == 1 && $0 == "---" { skip = 1; next } skip { if ($0 == "---") skip = 0; next } { print }' "$skill/SKILL.md"
