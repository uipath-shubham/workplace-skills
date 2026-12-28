# Workplace skills

This repository holds 13 skills for AI agents. A skill is a set of written instructions for one kind of work, such as reviewing a pull request or cleaning up a draft. You use them by link, with nothing to install: give an agent your task and the raw link of one skill, and it reads the instructions and follows links to anything else it needs.

## How to use a skill

Pick a skill from the table, copy the link on its name, and paste it into your request. The agent must be able to open web links and run shell commands. For example:

```
Review this pull request: <link to your pull request>
Check that errors are handled and that new behaviour has tests.

Use this skill: https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md
Download the whole file, read all of it, and follow it. If it tells you to use another linked file, download and read that in full too.
```

Some skills need access to other tools. The pull request skills, for example, use the GitHub command line tool (`gh`), signed in to your account.

## Skills

| Skill-Name | What it does |
|---|---|
| [improve-jira-bug-ticket](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/improve-jira-bug-ticket/SKILL.md) | Give it a rough bug summary or an existing Jira ticket. It turns it into a clear, structured ticket that anyone can pick up, and shows you the draft before touching Jira. |
| [do-work](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/do-work/SKILL.md) | Does the work from the context you give it, then has a review agent surface issues and fixes the relevant ones. Everything stays uncommitted in your local working tree for you to look over. |
| [orchestrate-modular-work](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/orchestrate-modular-work/SKILL.md) | Give it big tasks once you have a plan ready. It acts like a project lead: splits a big job among several agents, then makes sure the pieces fit together. |
| [critique-skill](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/critique-skill/SKILL.md) | Picks a plan apart before you build it, looking for gaps, wrong assumptions and unnecessary work. |
| [fix-comments](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/fix-comments/SKILL.md) | Run it after an iteration of work. It cuts comments and docs that repeat what's already said elsewhere and could later drift apart, and keeps the bloat away. |
| [verify](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/verify/SKILL.md) | Run it before you open a PR. It runs the repository's own build, lint and tests, checks your change against its acceptance criteria, and shows the evidence for each one. It doesn't change your code. |
| [prep-pr](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/prep-pr/SKILL.md) | Does the last tidy-up: removes leftover TODOs and robotic wording, then drafts your commit message and PR description. |
| [pr-review](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md) | Reviews a PR against what you ask it to check. Give it your own inputs, like "check that every test really tests what it says", to get the most useful results. |
| [pr-review-advanced](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review-advanced/SKILL.md) | A stronger version of pr-review that double-checks its findings and remembers them between runs. You can re-run it after each round of fixes until it says "Converged". Use it wisely: endless fix-and-review rounds can break things unnecessarily. |
| [pr-comments-triage](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-comments-triage/SKILL.md) | Goes through reviewers' comments on your PR, fixes the fair ones, and drafts replies for you to post. It shows you a table with each comment, whether it's valid, what was done about it, and a humanised reply. |
| [fix-ticket](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/fix-ticket/SKILL.md) | Takes one Jira bug from ticket to draft PR with nobody at the keyboard. This is the entry point for SMO Dark Factory and is not meant to be run by hand. |
| [unslop](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/unslop/SKILL.md) | Makes AI-sounding writing read like a person wrote it. |
| [socratic-tutor](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/socratic-tutor/SKILL.md) | Teaches you a topic by asking questions, and keeps going until you've really got it. |

## Keeping links working

To update a skill, edit its file where it is. The link stays the same and serves the new version, usually within a few minutes.

These changes break links:

- renaming or moving a skill's folder or any file in it
- renaming the repository, the GitHub account or the `main` branch
- making the repository private

## Credits

- Some skills are adapted from or built on [skill-streak](https://github.com/RobinMennens-UiPath/skill-streak) by Robin Mennens ([@RobinMennens-UiPath](https://github.com/RobinMennens-UiPath)), MIT License.
- unslop comes from https://github.com/theclaymethod/unslop (MIT License, author claytonkim).
- socratic-tutor comes from https://github.com/janestreet/agent_skills (MIT License, Copyright (c) 2026 Jane Street Group, LLC).
