#!/bin/bash
# Tries skills/new-repo/scripts/new-repo.sh against tests/stand-in/gh. Nothing reaches GitHub. Run: bash tests/new-repo.test.sh
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/me" XDG_CONFIG_HOME="$T/settings" STAND_IN="$T/hub" PATH="$HERE/stand-in:$PATH" GIT_CONFIG_GLOBAL="$T/gitconfig"
unset REFUSE; mkdir -p "$HOME"
git config --global user.name "Ana"; git config --global "url.file://$T/hub/git/.insteadOf" "https://github.com/"
run() { /bin/bash "$HERE/../skills/new-repo/scripts/new-repo.sh" "$@" 2>&1; }
BAD=0
has() { case "$2" in *"$3"*) echo "ok   $1" ;; *) echo "BAD  $1: no \"$3\" in:"; echo "$2"; BAD=1 ;; esac; }
no() { if [ -e "$2" ]; then echo "BAD  $1: $2 is there"; BAD=1; else echo "ok   $1"; fi; }
ASK=(--about "Recipes I cook again & again" --folder "~/My Projects" --merges "the owner" --reviewer none --agent "Claude Code")

has "no create without a list" "$(run create recipes)" "no list was shown yet"
has "an open question stops the list" "$(run list recipes --about x --folder ~/p --reviewer none --agent A)" "who may merge"
has "the list creates nothing" "$(run list recipes "${ASK[@]}")" "NOTHING IS CREATED YET"
no "  no folder" "$HOME/My Projects"; no "  no repository" "$STAND_IN/repos/recipes.json"
has "another name than the list's" "$(run create garden)" "the last list was for recipes"
has "nothing can be slipped in" "$(run create recipes --public)" "only the name goes here"
out="$(run create recipes)"; code=$?
has "private one, exit 0" "$code" 0; has "  private" "$out" "ok        who sees it: private"
has "  no difference" "$(echo "$out" | grep -c DIFFERS)" 0
F="$HOME/My Projects/recipes"
has "  README keeps an &" "$(cat "$F/README.md")" "again & again"
has "  no gap left open" "$(cat "$F"/*.md | grep -c '{{')" 0
has "  commit" "$(git -C "$F" log -1 --format='%an <%ae> %b')" "Ana <1234+ana@users.noreply.github.com> Assisted-by: Claude Code"
no "  no license" "$F/LICENSE"
mkdir -p "$F/Icons" "$F/__MACOSX" "$F/a"; touch "$F/.DS_Store" "$F/a/.DS_Store" "$F/._x" "$F/__MACOSX/x" "$F/Icon"$'\r' "$F/.env" "$F/my.key" "$F/Icons/keep.png" "$F/.env.example"
has "  .gitignore keeps out what it should, and only that" "$(git -C "$F" status --porcelain -uall | tr '\n' ' ')" "?? .env.example ?? Icons/keep.png "
has "a second create does nothing" "$(run create recipes)" "is created already"
has "a name that is taken" "$(run list recipes "${ASK[@]}")" "is there already"
mkdir -p "$HOME/My Projects/full"; echo mine > "$HOME/My Projects/full/file"
has "a folder with files in it" "$(run list full "${ASK[@]}")" "isn't empty"
run list garden "${ASK[@]}" >/dev/null; out="$(REFUSE=actions run create garden)"; code=$?
has "a refused setting: exit 2" "$code" 2; has "  is named" "$out" "DIFFERS   GitHub Actions: should be false, is true"; has "  the others follow" "$out" "ok        wiki: false"
has "public needs a license" "$(run list tool "${ASK[@]}" --public)" "which license"
out="$(run list tool "${ASK[@]}" --public --license mit --rule "Write in plain words." --wiki on)"
has "a public list says so" "$out" "PUBLIC: everybody"; has "  extra rule" "$out" "- Write in plain words."
out="$(run create tool)"; has "public one: rules" "$out" "ok        rules for main"; has "  keys" "$out" "ok        passwords stopped"; has "  wiki on" "$out" "ok        wiki: true"
has "  license" "$(cat "$HOME/My Projects/tool/LICENSE")" "$(date +%Y) Ana"
run list later "${ASK[@]}" >/dev/null; mv "$T/gitconfig" "$T/away"; printf '[user]\n name=Ana\n[url "file:///nowhere/"]\n insteadOf = https://github.com/\n' > "$T/gitconfig"
has "GitHub gone in the middle" "$(run create later)" "Run create again"; mv "$T/away" "$T/gitconfig"
has "  no new list over a half-done one" "$(run list other "${ASK[@]}")" "later is only half done"
has "  goes on where it stopped" "$(run create later)" "ok        files are on GitHub"
git -C "$HOME/My Projects/later" commit -q --allow-empty -m "Only here"
has "  check doesn't mind newer work" "$(run check later)" "ok        files are on GitHub"
run list lost "${ASK[@]}" >/dev/null; has "the answer gets lost" "$(REFUSE=answer run create lost)" "ok        files are on GitHub"
has "help" "$(run)" "Needs git"; has "  only help" "$(run | grep -c 'set -u')" 0
[ $BAD = 0 ] && echo "all good"; exit $BAD
