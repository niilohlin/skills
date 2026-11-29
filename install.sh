#!/bin/sh
# Symlink this repo's skills, hooks and CLAUDE.md into the folders agents read from.
set -e
cd "$(dirname "$0")"
repo="$PWD"

if [ "$1" = "--fleet" ]; then
  case "$(hostname -s)" in niils-m5-pro|Mac) me=mac;; niils-omarchy) me=omarchy;; dellburk) me=dellbox;; *) me=;; esac
  git add -A
  if ! git diff --cached --quiet; then
    git commit -q -m "${2:-Update skills from ${me:-$(hostname -s)}}"
  fi
  git pull -q --rebase
  git push -q
  git log --oneline -1
  "$repo/install.sh"
  status=0
  tmp=$(mktemp -d)
  for h in mac omarchy dellbox; do
    [ "$h" = "$me" ] && continue
    ssh -o BatchMode=yes -o ConnectTimeout=5 "$h" \
      'git -C "$HOME/skills" pull -q --ff-only && "$HOME/skills/install.sh"' \
      >"$tmp/$h" 2>&1 &
    echo "$! $h" >>"$tmp/pids"
  done
  while read -r pid h; do
    if wait "$pid"; then echo "== $h: ok"; else echo "== $h: FAILED"; status=1; fi
    sed 's/^/   /' "$tmp/$h"
  done <"$tmp/pids"
  rm -rf "$tmp"
  exit $status
fi

link() {
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] && [ ! -L "$2" ]; then mv "$2" "$2.bak"; fi
  ln -sfn "$1" "$2"
}

for dir in "$HOME/.agents/skills" "$HOME/.claude/skills" "$HOME/.gemini/config/skills"; do
  mkdir -p "$dir"
  for l in "$dir"/*; do
    [ -L "$l" ] || continue
    case "$(readlink "$l")" in "$repo"/*) [ -e "$l" ] || rm "$l";; esac
  done
  for skill in */; do
    skill=${skill%/}
    [ -f "$skill/SKILL.md" ] || continue
    if [ -e "$dir/$skill" ] && [ ! -L "$dir/$skill" ]; then
      echo "warning: $dir/$skill is not a symlink, skipping"
      continue
    fi
    ln -sfn "$repo/$skill" "$dir/$skill"
  done
done

link "$repo/hooks" "$HOME/.claude/hooks"
link "$repo/AGENTS.md" "$HOME/.claude/CLAUDE.md"
link "$repo/AGENTS.md" "${CODEX_HOME:-$HOME/.codex}/AGENTS.md"
link "$repo/AGENTS.md" "$HOME/.gemini/AGENTS.md"
if [ "$(readlink "$HOME/.gemini/GEMINI.md")" = "$repo/CLAUDE.md" ]; then rm "$HOME/.gemini/GEMINI.md"; fi

python3 - "$HOME/.claude/settings.json" <<'EOF'
import json, os, sys
path = sys.argv[1]
settings = json.load(open(path)) if os.path.exists(path) else {}
pre = settings.setdefault("hooks", {}).setdefault("PreToolUse", [])
changed = False
for name in ("block-pkill-f.py", "require-kube-context.py"):
    cmd = "$HOME/.claude/hooks/" + name
    if not any(h.get("command") == cmd for e in pre for h in e.get("hooks", [])):
        pre.append({"matcher": "Bash", "hooks": [{"type": "command", "command": cmd, "timeout": 10}]})
        changed = True
stop = settings["hooks"].setdefault("Stop", [])
strip = "$HOME/.claude/hooks/run-stripper.sh"
for e in stop:
    for h in e.get("hooks", []):
        if "strip-added-comments.py" in h.get("command", ""):
            h["command"] = strip
            changed = True
if not any(h.get("command") == strip for e in stop for h in e.get("hooks", [])):
    stop.append({"hooks": [{"type": "command", "command": strip}]})
    changed = True
agents_md = settings.setdefault("pluginConfigs", {}).setdefault("cc-plugin-agents-md@builtin", {}).setdefault("options", {})
if agents_md.get("instructionFiles") != "claude-md-and-agents-md":
    agents_md["instructionFiles"] = "claude-md-and-agents-md"
    changed = True
if changed:
    json.dump(settings, open(path, "w"), indent=2)
    print("Updated", path)
EOF
echo "Installed: $(ls -d */ 2>/dev/null | tr -d / | tr '\n' ' ')"
