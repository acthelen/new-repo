#!/bin/bash
# Creates a new GitHub repository with the standard settings, files and rules.
#
#   new-repo.sh list NAME --about "..." --folder ~/Projects --merges "the owner" --reviewer none --agent "Claude Code"
#       Shows the finished list and remembers it. Creates nothing. Optional:
#       --title "..."      the heading of the README (otherwise NAME)
#       --organized "..."  the README's part "How it's organized"
#       --adding "..."     the README's part "How to add something"
#       --rule "..."       one more rule for AGENTS.md (may be repeated)
#       --issues off, --wiki on, --actions on
#       --public --license mit   (or apache-2.0, or none)
#   new-repo.sh create NAME    Creates what the last list showed, and reads every setting back.
#                              After an interruption, run it again: it goes on where it stopped.
#   new-repo.sh check NAME     Only reads back what the last create set up.
#
# Needs git, and gh signed in to GitHub. The last list is kept in ~/.config/new-repo/last-list.
set -u
shopt -u patsub_replacement 2>/dev/null   # an & in a text stays an &
HERE="$(cd "$(dirname "$0")/.." && pwd)"
LIST="${XDG_CONFIG_HOME:-$HOME/.config}/new-repo/last-list"

stop() { echo "new-repo: $*" >&2; exit 1; }
saved() { sed -n "s/^$1=//p" "$LIST" 2>/dev/null; }
remember() { grep -v "^$1=" "$LIST" > "$LIST.new"; echo "$1=$2" >> "$LIST.new"; mv "$LIST.new" "$LIST"; }

tools() {
  command -v git >/dev/null || stop "git is missing. Get it from https://git-scm.com"
  command -v gh >/dev/null || stop "gh is missing. It is GitHub's own free program: https://cli.github.com"
  OWNER="$(gh api user --jq .login 2>/dev/null)" && [ -n "$OWNER" ] ||
    stop "GitHub doesn't answer, or gh isn't signed in. The person signs in with: gh auth login"
}

name_is_free() {
  local answer
  if answer="$(gh api "repos/$OWNER/$1" --jq .full_name 2>&1)"; then
    stop "$answer is there already. Choose another name."
  fi
  case "$answer" in *404*|*"Not Found"*) ;; *) stop "couldn't ask GitHub whether the name is free: $answer" ;; esac
}

folder_is_free() {
  [ ! -e "$1" ] || { [ -d "$1" ] && [ -z "$(ls -A "$1")" ]; } ||
    stop "$1 is there already and isn't empty. Choose another folder or name. Nothing in it was changed."
  local up="$1"
  while [ ! -d "$up" ]; do up="$(dirname "$up")"; done
  ! git -C "$up" rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
    stop "$1 would lie inside another repository. Choose another folder."
}

read_list() {
  NAME="$(saved name)"; ABOUT="$(saved about)"; FOLDER="$(saved folder)"; MERGES="$(saved merges)"
  REVIEWER="$(saved reviewer)"; AGENT="$(saved agent)"; TITLE="$(saved title)"; ORGANIZED="$(saved organized)"
  ADDING="$(saved adding)"; ISSUES="$(saved issues)"; WIKI="$(saved wiki)"; ACTIONS="$(saved actions)"
  VISIBILITY="$(saved visibility)"; LICENSE="$(saved license)"; WHO="$(saved who)"; MAIL="$(saved mail)"
  LISTED_OWNER="$(saved owner)"
}

# Fills a template: {{WORD}} becomes the text, whatever characters are in it.
fill() {
  local text gap; text="$(cat "$1")"; shift
  while [ $# -gt 0 ]; do gap="{{$1}}"; text="${text//"$gap"/$2}"; shift 2; done
  printf '%s\n' "$text"
}

rules() {
  local enforced review="" more
  if [ "$VISIBILITY" = public ]; then enforced="GitHub enforces this."
  else enforced="GitHub doesn't enforce this in a private repository, so it is up to you."; fi
  [ "$REVIEWER" = none ] || review=" Before that, $REVIEWER reviews it."
  fill "$HERE/assets/AGENTS.md" ENFORCED "$enforced" MERGES "$MERGES" REVIEW "$review"
  saved rule | while IFS= read -r more; do printf -- '- %s\n' "$more"; done
}

readme() { fill "$HERE/assets/README.md" TITLE "$TITLE" ABOUT "$ABOUT" ORGANIZED "$ORGANIZED" ADDING "$ADDING"; }

show_list() {
  local license="none, as long as it is private" also=""
  tools; [ $# -gt 0 ] || stop "which name? new-repo.sh list NAME ..."
  NAME="$1"; shift
  ABOUT=""; FOLDER=""; MERGES=""; REVIEWER=""; AGENT=""; TITLE="$NAME"; RULES=""
  ORGANIZED="Nothing is here yet. The structure comes with the first files."
  ADDING="Tell an agent what you want to add. It opens a pull request."
  ISSUES=on; WIKI=off; ACTIONS=off; VISIBILITY=private; LICENSE=""
  while [ $# -gt 0 ]; do
    [ "$1" != --public ] || { VISIBILITY=public; shift; continue; }
    [ $# -gt 1 ] || stop "$1 needs an answer"
    [ -n "$2" ] || stop "$1 is empty"
    case "$2" in *$'\n'*|*$'\r'*) stop "$1 must be one line" ;; esac
    case "$1" in
      --about) ABOUT="$2" ;; --folder) FOLDER="$2" ;; --merges) MERGES="$2" ;; --reviewer) REVIEWER="$2" ;;
      --agent) AGENT="$2" ;; --title) TITLE="$2" ;; --organized) ORGANIZED="$2" ;; --adding) ADDING="$2" ;;
      --license) LICENSE="$2" ;; --rule) RULES="$RULES"$'\n'"rule=$2" ;;
      --issues|--wiki|--actions)
        case "$2" in on|off) ;; *) stop "$1 is on or off" ;; esac
        case "$1" in --issues) ISSUES="$2" ;; --wiki) WIKI="$2" ;; *) ACTIONS="$2" ;; esac ;;
      *) stop "I don't know $1. The first lines of this script name everything it knows" ;;
    esac
    shift 2
  done
  case "$NAME" in *[!a-z0-9._-]*|.*|-*|"") stop "the name may only have small letters, digits, - . and _" ;; esac
  [ -n "$ABOUT" ] || stop "still open: what is it for? --about"
  [ -n "$FOLDER" ] || stop "still open: which folder? --folder"
  [ -n "$MERGES" ] || stop "still open: who may merge? --merges"
  [ -n "$REVIEWER" ] || stop "still open: does somebody else review changes? --reviewer (or none)"
  [ -n "$AGENT" ] || stop "still open: which agent are you? --agent"
  if [ "$VISIBILITY" = public ]; then
    case "$LICENSE" in mit|apache-2.0|none) ;; *) stop "still open: which license? --license mit, apache-2.0 or none" ;; esac
    license="$LICENSE"; [ "$LICENSE" != none ] || license="none: others may read it, but not use it"
    also=", LICENSE"; [ "$LICENSE" != none ] || also=""
  elif [ -n "$LICENSE" ]; then stop "a private repository has no license. Leave out --license, or add --public"
  fi
  case "$FOLDER" in "~") FOLDER="$HOME" ;; "~/"*) FOLDER="$HOME/${FOLDER#"~/"}" ;; /*) ;; *) stop "write the whole folder, such as ~/Projects" ;; esac
  FOLDER="${FOLDER%/}/$NAME"
  [ "$(saved stage)" != created ] ||
    stop "$(saved name) is only half done. First: new-repo.sh create $(saved name). To give it up instead, remove $LIST"
  name_is_free "$NAME"; folder_is_free "$FOLDER"
  MAIL="$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')" || stop "GitHub didn't tell the private address"
  WHO="$(git config --global user.name)"; [ -n "$WHO" ] || WHO="$OWNER"

  mkdir -p "$(dirname "$LIST")" || stop "can't write to $(dirname "$LIST")"
  printf '%s\n' "name=$NAME" "owner=$OWNER" "about=$ABOUT" "folder=$FOLDER" "merges=$MERGES" "reviewer=$REVIEWER" \
    "agent=$AGENT" "title=$TITLE" "organized=$ORGANIZED" "adding=$ADDING" "issues=$ISSUES" "wiki=$WIKI" \
    "actions=$ACTIONS" "visibility=$VISIBILITY" "license=$LICENSE" "who=$WHO" "mail=$MAIL" "stage=listed$RULES" > "$LIST" ||
    stop "can't write $LIST"

  echo "NOTHING IS CREATED YET. The list:"
  echo
  echo "Repository    github.com/$OWNER/$NAME"
  if [ "$VISIBILITY" = public ]; then echo "Who sees it   PUBLIC: everybody can read everything in it, also later"
  else echo "Who sees it   private: only $OWNER, nobody is invited"; fi
  echo "About         $ABOUT"
  echo "Folder        ${FOLDER/#$HOME/~}"
  echo "Merges        $MERGES"
  echo "Reviews       $REVIEWER"
  echo "License       $license"
  echo "Settings      squash merges only, merged branches are deleted, issues $ISSUES, wiki $WIKI, GitHub Actions $ACTIONS"
  if [ "$VISIBILITY" = public ]; then
    echo "main          only through pull requests, no force push, never deleted: GitHub enforces it"
    echo "Secrets       GitHub searches for passwords and keys, and stops them on the way in"
  else
    echo "main          only through pull requests, no force push, never deleted: agents are told this,"
    echo "              GitHub's free plan doesn't enforce it in a private repository"
  fi
  echo "Files         README.md, AGENTS.md, CLAUDE.md, .gitignore$also"
  echo "Commits as    $WHO <$MAIL>, with \"Assisted-by: $AGENT\""
  echo; echo "----- README.md"; readme
  echo; echo "----- AGENTS.md, the rules"; rules
  echo; echo "Show this list to the person. After their yes: new-repo.sh create $NAME"
}

listed() {
  [ $# -eq 1 ] || stop "only the name goes here. Something should be different? Make a new list"
  [ -f "$LIST" ] || stop "no list was shown yet. First: new-repo.sh list $1 ..."
  read_list
  [ "$NAME" = "$1" ] || stop "the last list was for $NAME, not for $1. First: new-repo.sh list $1 ..."
  tools; [ "$OWNER" = "$LISTED_OWNER" ] || stop "the list was for the account $LISTED_OWNER, but gh is signed in as $OWNER"
}

write_files() {
  mkdir -p "$FOLDER" && cd "$FOLDER" || stop "can't write to $FOLDER"
  [ -d .git ] || git init -q -b main . || stop "git couldn't start in $FOLDER"
  git config user.name "$WHO"; git config user.email "$MAIL"
  git config --replace-all credential.https://github.com.helper ""
  git config --add credential.https://github.com.helper '!gh auth git-credential'
  ! git rev-parse -q --verify HEAD >/dev/null || return 0
  readme > README.md && rules > AGENTS.md && echo "@AGENTS.md" > CLAUDE.md &&
    cp "$HERE/assets/gitignore" .gitignore || stop "couldn't write the files into $FOLDER"
  if [ "$VISIBILITY" = public ] && [ "$LICENSE" != none ]; then
    gh api "licenses/$LICENSE" --jq .body > LICENSE.new || stop "GitHub didn't send the license. Run create again"
    local text year; text="$(cat LICENSE.new)"; year="$(date +%Y)"; rm LICENSE.new
    text="${text//"[year]"/$year}"; printf '%s\n' "${text//"[fullname]"/$WHO}" > LICENSE
  fi
  git add -A && git commit -q -m "Set up the repository: README, rules and .gitignore" -m "Assisted-by: $AGENT" ||
    stop "git couldn't commit in $FOLDER"
}

# Tries one setting. If GitHub refuses, the others still follow, and check names the difference.
setting() {
  local what="$1" answer; shift
  answer="$("$@" 2>&1 >/dev/null)" || echo "GitHub refused: $what (${answer:-no reason given})"
}

create() {
  listed "$@"
  case "$(saved stage)" in
    listed)
      name_is_free "$NAME"; folder_is_free "$FOLDER"
      gh repo create "$OWNER/$NAME" "--$VISIBILITY" --description "$ABOUT" >/dev/null ||
        gh api "repos/$OWNER/$NAME" >/dev/null 2>&1 || stop "GitHub didn't create it"
      remember stage created ;;
    created) echo "Going on where it stopped." ;;
    *) stop "$NAME is created already. To read the settings back: new-repo.sh check $NAME" ;;
  esac
  write_files
  git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$OWNER/$NAME.git"
  git push -q -u origin main || stop "the files are in $FOLDER, but not on GitHub yet. Run create again"
  remember commit "$(git rev-parse HEAD)"

  local on_issues=true on_wiki=false on_actions=false
  [ "$ISSUES" = on ] || on_issues=false; [ "$WIKI" = off ] || on_wiki=true; [ "$ACTIONS" = off ] || on_actions=true
  setting "merges, branches, issues and wiki" gh api -X PATCH "repos/$OWNER/$NAME" \
    -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
    -F delete_branch_on_merge=true -F has_issues=$on_issues -F has_wiki=$on_wiki
  setting "GitHub Actions" gh api -X PUT "repos/$OWNER/$NAME/actions/permissions" -F enabled=$on_actions
  if [ "$VISIBILITY" = public ]; then
    setting "the search for passwords and keys" gh api -X PATCH "repos/$OWNER/$NAME" \
      -f 'security_and_analysis[secret_scanning][status]=enabled' \
      -f 'security_and_analysis[secret_scanning_push_protection][status]=enabled'
    [ "$(gh api "repos/$OWNER/$NAME/rulesets" --jq 'map(select(.name=="main"))|length' 2>/dev/null)" = 1 ] ||
      setting "the rules for main" gh api -X POST "repos/$OWNER/$NAME/rulesets" --input "$HERE/assets/rules-for-main.json"
  fi
  remember stage done
  read_back
}

same() {
  if [ "$2" = "$3" ]; then echo "ok        $1: $3"
  else echo "DIFFERS   $1: should be $2, is ${3:-not there}"; DIFFERENT=1; fi
}
yes_no() { if [ "$1" = on ]; then echo true; else echo false; fi; }

read_back() {
  DIFFERENT=0
  local at="repos/$OWNER/$NAME"
  get() { gh api "$1" --jq "$2" 2>/dev/null || echo "no answer"; }
  same "who sees it" "$VISIBILITY" "$(get "$at" .visibility)"
  same "people with access" "$OWNER" "$(get "$at/collaborators" '[.[].login]|join(", ")')"
  same "open invitations" 0 "$(get "$at/invitations" length)"
  same "squash merges" true "$(get "$at" .allow_squash_merge)"
  same "merge commits" false "$(get "$at" .allow_merge_commit)"
  same "rebase merges" false "$(get "$at" .allow_rebase_merge)"
  same "merged branches are deleted" true "$(get "$at" .delete_branch_on_merge)"
  same "issues" "$(yes_no "$ISSUES")" "$(get "$at" .has_issues)"
  same "wiki" "$(yes_no "$WIKI")" "$(get "$at" .has_wiki)"
  same "GitHub Actions" "$(yes_no "$ACTIONS")" "$(get "$at/actions/permissions" .enabled)"
  if [ "$VISIBILITY" = public ]; then
    same "search for passwords and keys" enabled "$(get "$at" .security_and_analysis.secret_scanning.status)"
    same "passwords stopped on the way in" enabled "$(get "$at" .security_and_analysis.secret_scanning_push_protection.status)"
    same "rules for main" "deletion, non_fast_forward, pull_request" "$(get "$at/rules/branches/main" '[.[].type]|sort|join(", ")')"
  fi
  same "files are on GitHub" "$(saved commit)" "$(get "$at/commits/$(saved commit)" .sha)"
  echo; echo "Address   https://github.com/$OWNER/$NAME"; echo "Folder    $FOLDER"
  [ $DIFFERENT -eq 0 ] || { echo "Not everything is as the list says. Tell the person every line that DIFFERS."; exit 2; }
}

case "${1:-}" in
  list) shift; show_list "$@" ;;
  create) shift; create "$@" ;;
  check) shift; listed "$@"; [ "$(saved stage)" != listed ] || stop "$NAME isn't created yet"; read_back ;;
  *) awk 'NR>1 && !/^#/ {exit} NR>1 {sub(/^# ?/,""); print}' "$0"; [ $# -eq 0 ] ;;
esac
