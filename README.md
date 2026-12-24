# Workplace skills

This repository holds 12 skills for AI agents. A skill is a set of written instructions for one kind of work, such as reviewing a pull request or cleaning up a draft. You use them by link, with nothing to install: give an agent your task and the raw link of one skill, and it reads the instructions and follows links to anything else it needs.

## How to use a skill

Pick a skill from the table, copy its raw link, and paste it into your request. The agent must be able to open web links and run shell commands. For example:

```
Review this pull request: <link to your pull request>
Check that errors are handled and that new behaviour has tests.

Use this skill: https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md
Download the whole file, read all of it, and follow it. If it tells you to use another linked file, download and read that in full too.
```

Some skills need access to other tools. The pull request skills, for example, use the GitHub command line tool (`gh`), signed in to your account.

## Skills

| Skill | What it does | Raw link | Links to |
|---|---|---|---|
| do-work | Takes a coding task from understanding to a reviewed change. It asks for the must-have requirements if they aren't already clear, builds, tidies comments and has a second agent review the result. It never commits or pushes. | [do-work/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/do-work/SKILL.md) | fix-comments, pr-review |
| orchestrate-modular-work | Splits a large job into separate parts, has several agents build them in parallel against a shared written plan, then has another agent fit the parts together. | [orchestrate-modular-work/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/orchestrate-modular-work/SKILL.md) | do-work |
| critique-skill | Checks a proposed work plan before anyone acts on it, looking for missed files, unnecessary work and hidden assumptions. It only reports; it changes nothing. | [critique-skill/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/critique-skill/SKILL.md) | Nothing |
| fix-comments | Removes comments and doc text that are out of date, too long or only repeat the code, and keeps the ones that explain why. | [fix-comments/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/fix-comments/SKILL.md) | Nothing |
| review-code-customised | Reviews your own change before you open a pull request, runs the build, tests and lint, and lists what a reviewer would flag, with fixes. | [review-code-customised/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/review-code-customised/SKILL.md) | Its own `checklist.md` |
| prep-pr | Final pass before a commit or pull request. It clears out stray dates, version numbers and unfinished notes, cleans up the wording, and drafts the commit message and pull request description. | [prep-pr/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/prep-pr/SKILL.md) | unslop |
| pr-review | Reviews a pull request or local branch against a list of expectations you give it. You approve the comments before any are posted. | [pr-review/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md) | Nothing |
| pr-review-advanced | Does the same review as pr-review, but tries to disprove each finding first and remembers earlier runs, so repeat reviews focus on what changed and don't raise rejected findings again. | [pr-review-advanced/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review-advanced/SKILL.md) | pr-review (background only) |
| pr-comments-triage | Works through the open review comments on your pull request: judges each one, fixes the valid ones locally and drafts replies. It never commits, pushes or posts. | [pr-comments-triage/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-comments-triage/SKILL.md) | pr-review, fix-comments, its own `fetch_review_data.sh` |
| help-deploy | Walks you through deploying a repository one step at a time. You run every command yourself. | [help-deploy/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/help-deploy/SKILL.md) | Nothing |
| socratic-tutor | Teaches you a topic by asking questions, tracks your level in each part of it, and ends with a final assessment. | [socratic-tutor/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/socratic-tutor/SKILL.md) | Nothing |
| unslop | Finds or rewrites the habits that make text sound AI-written. It can also learn and imitate your own writing voice. | [unslop/SKILL.md](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/unslop/SKILL.md) | Its own support files in `unslop/` |

## Keeping links working

To update a skill, edit its file where it is. The link stays the same and serves the new version, usually within a few minutes.

These changes break links:

- renaming or moving a skill's folder or any file in it
- renaming the repository, the GitHub account or the `main` branch
- making the repository private

## Credits

- unslop comes from https://github.com/theclaymethod/unslop (MIT License, author claytonkim).
- socratic-tutor comes from https://github.com/janestreet/agent_skills (MIT License, Copyright (c) 2026 Jane Street Group, LLC).
