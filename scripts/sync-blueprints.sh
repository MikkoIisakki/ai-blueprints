#!/usr/bin/env bash
# sync-blueprints.sh — pull updated generic agents and skills from ai-blueprints
#
# Run from the root of a project that was created from the ai-blueprints template:
#   bash scripts/sync-blueprints.sh
#
# What gets synced (generic, no project-specific content):
#   - All skills in .github/skills/
#   - Generic agents: orchestrator, product-manager, architect, engineer, devops, reviewer
#   - CI workflow template, Makefile, .gitignore, .env.example
#
# What does NOT get synced (project-specific, you own these):
#   - Domain agent files (analyst.md, coach.md, etc.)
#   - docs/risks/risk-register.md
#   - docs/requirements/
#   - decisions/
#   - Any project-specific skills

set -euo pipefail

BLUEPRINT_REPO="${BLUEPRINT_REPO:-https://github.com/MikkoIisakki/ai-blueprints.git}"
TMPDIR=$(mktemp -d)
GENERIC_AGENTS=(orchestrator product-manager architect engineer devops reviewer)

echo "Cloning ai-blueprints..."
git clone --depth=1 "$BLUEPRINT_REPO" "$TMPDIR" 2>/dev/null

echo "Syncing skills..."
rsync -av --delete \
  "$TMPDIR/.github/skills/" \
  ".github/skills/" \
  2>/dev/null

echo "Syncing generic agents..."
for agent in "${GENERIC_AGENTS[@]}"; do
  src="$TMPDIR/.github/agents/${agent}.md"
  dst=".github/agents/${agent}.md"
  if [ -f "$src" ]; then
    cp "$src" "$dst"
    echo "  updated: $dst"
  fi
done

echo "Syncing workflow template..."
cp "$TMPDIR/.github/workflows/ci.yml" ".github/workflows/ci.yml.blueprint" 2>/dev/null || true

echo "Syncing Makefile..."
cp "$TMPDIR/Makefile" "Makefile.blueprint" 2>/dev/null || true

rm -rf "$TMPDIR"

echo ""
echo "Sync complete."
echo ""
echo "Review changes before committing:"
echo "  git diff .github/skills/ .github/agents/"
echo ""
echo "Note: ci.yml.blueprint and Makefile.blueprint are reference copies."
echo "Merge changes manually into your project-specific versions."
