#!/usr/bin/env bash
# Copies build/web into the GitHub Pages test repo (~/games/last-attendance-test) and pushes it.
# Publishing to this public repo was approved by the owner (web build only). Usage: tools/deploy_web.sh "message"
set -euo pipefail
cd "$(dirname "$0")/.."
DEST=~/games/last-attendance-test
msg="${1:-Web test build}"
for f in build/web/index.*; do
  case "$f" in *.import) continue ;; esac
  cp "$f" "$DEST/"
done
cd "$DEST"
git add -A
git commit -qm "$msg" || echo "nothing to commit"
git -c credential.helper= -c credential.helper='!gh auth git-credential' push -q origin HEAD   # works even without a global git credential helper
git log --oneline -1
