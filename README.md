<h1 align="center">/new-repo</h1>

<h3 align="center">Sets up a new repository with standard settings, files and rules.</h3>

<p align="center">
<img src="readme-picture.svg" width="960" alt="A chat with an agent: Set up a repository for my recipes. The agent answers with a list, private, named recipes, and asks: Shall I create it? The person says yes. SKILL.md has two rules: 1, private unless they say otherwise, and 2, changes only through pull requests. The result is the new repository on GitHub: recipes, marked Private, with README.md, AGENTS.md, which holds rule 2, and .gitignore.">
</p>

Every new repository begins with the same small chores: make it private, turn off what you don't use,
protect the main branch, write the rules for your agents. Each time a bit is forgotten, and no two turn out alike.

**new-repo** is an [agent skill](https://agentskills.io) that does all of it from one list, after your yes, and then
reads every setting back from GitHub.

## Install

```sh
npx skills add acthelen/new-repo -g
```

Then ask your agent:

```text
/new-repo set up a repository for my recipes
```

Or install nothing and paste this:

```text
Use https://github.com/acthelen/new-repo to set up a repository for my recipes
```

## What you get

- **A new repository, ready to use** - your agent creates it on GitHub with settings, a README, rules for agents and a filter for unwanted files.
- **Private unless you say public** - nobody is invited, and nobody else can read what is in it.
- **The same standard every time** - changes come in through pull requests, history stays, and merged branches are cleaned up.
- **Your say on what differs** - the name, the folder, who may merge, who reviews, and whatever else you want otherwise.
- **No explaining** - every new agent gets these instructions.

## How it works

It works through [gh](https://cli.github.com), GitHub's own free program, signed in with your account:

1. **Say what the new repository is for.** Your agent suggests a name, a folder for the files, and who reviews and merges changes.
2. **Read the finished list and say yes.** Nothing is created before that, and a public repository can be read by everybody.
3. **Get the address.** Your agent has read every setting back from GitHub, and names what didn't work.
4. **Know what only instructions protect.** In a private repository GitHub's free plan enforces nothing, so agents are only told to follow the rules.
