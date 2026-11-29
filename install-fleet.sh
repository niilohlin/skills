#!/bin/sh
set -e
cd "$(dirname "$0")"
repo="$PWD"
case "$(hostname -s)" in niils-m5-pro|Mac) me=mac;; niils-omarchy) me=omarchy;; dellburk) me=dellbox;; *) me=;; esac

git add -A
if ! git diff --cached --quiet; then
  git commit -q -m "${1:-Update skills from ${me:-$(hostname -s)}}"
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
