#!/usr/bin/env bash
# Installs the agent-roles library: Herdr role templates and the /team Claude Code skill.
# Files are symlinked, so `git pull` in this repo updates them in place.
#
# Usage: ./install.sh            install
#        ./install.sh --uninstall  remove the links this script made
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="${HERDR_TEMPLATES_DIR:-$HOME/.config/herdr-core/templates}"
SKILLS_DIR="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"

say()  { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }

# link SRC DEST: symlink DEST -> SRC. Leaves our own links alone, backs up anything else.
link() {
  local src="$1" dest="$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    say "  ok       $dest"
    return
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    local backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    warn "$dest existed; moved it to $backup"
  fi
  ln -s "$src" "$dest"
  say "  linked   $dest"
}

# unlink DEST SRC: remove DEST only if it is our link to SRC.
unlink_ours() {
  local src="$1" dest="$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    rm "$dest"
    say "  removed  $dest"
  fi
}

if [ "${1:-}" = "--uninstall" ]; then
  say "Removing agent-roles links"
  for f in "$REPO_DIR"/herdr-templates/*.md; do
    unlink_ours "$f" "$TEMPLATES_DIR/$(basename "$f")"
  done
  for d in "$REPO_DIR"/claude/skills/*/; do
    d="${d%/}"
    unlink_ours "$d" "$SKILLS_DIR/$(basename "$d")"
  done
  say "Done."
  exit 0
fi

say "Checking requirements"
missing=0
for cmd in hc herdr-app claude git; do
  if command -v "$cmd" >/dev/null 2>&1; then
    say "  found    $cmd"
  else
    warn "'$cmd' is not on PATH"
    missing=1
  fi
done
if [ "$missing" -ne 0 ]; then
  warn "Install Herdr desktop (it provides hc and herdr-app) and Claude Code, then run this again."
  exit 1
fi

say "Installing Herdr templates into $TEMPLATES_DIR"
mkdir -p "$TEMPLATES_DIR"
for f in "$REPO_DIR"/herdr-templates/*.md; do
  link "$f" "$TEMPLATES_DIR/$(basename "$f")"
done

say "Installing Claude Code skills into $SKILLS_DIR"
mkdir -p "$SKILLS_DIR"
for d in "$REPO_DIR"/claude/skills/*/; do
  d="${d%/}"
  link "$d" "$SKILLS_DIR/$(basename "$d")"
done

say "Verifying"
if hc templates --json | grep -q '"team-implementer"'; then
  say "  Herdr lists the team-* templates"
else
  warn "hc templates does not list team-implementer; check $TEMPLATES_DIR"
fi

cat <<'EOF'

Done. Next steps:
  - GitHub issues: connect the GitHub MCP server in Claude Code (or check `claude mcp list`).
  - Jira tickets:  connect a Jira/Atlassian MCP server (`claude mcp add ...`; see Atlassian's docs for the URL).
  - Then, in a Herdr tab inside your repo, start `claude` and run /team
EOF
