---
name: new-repo
description: "Sets up a new GitHub repository with standard settings, files and rules. Use only when the user says 'set up a new repository for my recipes' or 'create a repo for this project'. Not for changing a repository that is there already."
license: MIT
---

# new-repo

Creates one new GitHub repository that has the standard settings, files and rules from the first
minute. A script holds the standard. You find out what this one repository needs, and get a yes.

`$HERE` is the folder of this file.

## Rules

- **Nothing is created before they said yes to the finished list.** A repository is on GitHub at once,
  and a public one can be read and copied by everybody. "Create a repo" is the request, not the yes.
  "Just do it" or "no need to check back" isn't one either, because they haven't seen the list yet: it saves
  them your questions, not the list. So after `list` your message ends with the question, and `create` runs
  only after their next message says yes.
- **Private, with nobody invited, unless they say otherwise themselves.** Never suggest public because
  the content looks harmless.
- **Nothing sensitive goes in:** no passwords, keys, ID numbers, contracts, home addresses or phone
  numbers, also not into the README or the description, and also not when it is private. What is in the
  history stays there.

## Steps

### 1. Find out what this one needs

The standard is decided: don't ask about it. Ask only what is still open, all in one message, each with
your suggestion and the reason in a few words:

- **What it is for**, if they didn't say. From that you write one sentence for the README.
- **The name:** short, small letters, words joined by hyphens.
- **The folder:** where their other repositories are. Look, and suggest that one. The
  script makes a folder with the new name inside it.
- **Who may merge changes.** Suggest the owner. If agents already merge for them, suggest that.
- **Who reviews changes before that.** Suggest nobody, unless a mistake there would do harm.
- **The license**, only if they want it public. Suggest MIT. It says what others may do with it.

If they already answered something, or tell you to choose, take that and go on to the list.

### 2. Show the list

```sh
bash "$HERE/scripts/new-repo.sh" list recipes --about "Recipes I cook again." \
  --folder ~/Projects --merges "the owner" --reviewer none --agent "YOUR NAME, such as Claude Code"
```

It creates nothing. If an answer is missing, a name is taken or a folder isn't empty, it stops and says
which. More options, also for what they want otherwise (issues, wiki, GitHub Actions, one more rule,
public), are in the first lines of the script.

Put the list into the chat, up to the line `Commits as`, with the README and the rules in a sentence
each. If it is private, also say once: on GitHub's free plan nothing enforces the rules there, agents are
only told to follow them. Then ask for the yes, and end your turn there. Never run `list` and `create` in the same turn.

They want something else? Make the list again with it, and show what changed. What no option covers,
such as another kind of merge, you do by hand after step 3, in the settings on GitHub and in `AGENTS.md`.
Say so before the yes.

### 3. Create it

```sh
bash "$HERE/scripts/new-repo.sh" create recipes
```

It creates what the last list showed, and reads every setting back from GitHub: `ok` or `DIFFERS`. If it
stops halfway, do what it says and run the same line again: it goes on from there. If something
`DIFFERS`, try that one setting once more with `gh`, then read all of
them again with `check recipes`. What still `DIFFERS`, you tell them, and what it means for them.

### If something is in the way

- **`gh` or `git` is missing, or `gh` isn't signed in:** the script says so. The person signs in
  themselves, with `gh auth login`. Never ask for a password or a key.
- **The folder has files in it already:** change nothing there. Suggest another folder for the new
  repository. Once it is there, offer to bring the files in through a first pull request, after you
  looked for anything sensitive in them.

## Result

Tell them, briefly, and only this:

> **recipes is ready:** THE ADDRESS
>
> - Only you can open it. I read every setting back, and all of them are as in the list.
> - Its files are in `~/Projects/recipes`: a README, the rules for agents, and a filter that keeps
>   out `.DS_Store`, passwords and the like.

For a public one the first point says: "Everybody can read it. Only you can change it." If something
`DIFFERS`, that comes first.
