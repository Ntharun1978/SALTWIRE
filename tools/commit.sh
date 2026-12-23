#!/bin/sh
# Usage: tools/commit.sh "T-0xx: message"
git add -A && git commit -qm "$1

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_015APi71AnJNUXVcBkyQFRye" && git push -q origin HEAD:claude/focused-meitner-n6jqor 2>&1 | grep -v "^remote" ; git log --oneline | head -1
