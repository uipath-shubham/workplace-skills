---
name: do-work
description: End-to-end workflow for a coding task, uncommitted and reviewed by a sub-agent. Use only when the user explicitly asks for do-work (e.g. "use do-work", "with the do-work skill"), not for ordinary coding requests.
user-invocable: true
---

The user will tell you what to work on. If not, ask the user to tell you what is in scope.

**Work only in the local working tree. Never commit and never push.**
- No `git commit`, `git push`, `git merge`, `git rebase`, `git reset`, `git stash`, `git checkout`/`git switch` to another branch, `git tag`, and no opening or updating a PR. Leave every change uncommitted in the current branch for the user to review and commit.
- Read-only git is fine: `git status`, `git diff`, `git log`, `git show`, `git fetch`.
- If a step seems to need a commit or a branch change (a hook, a script, a tool that wants a clean tree), stop and ask the user instead.
- Pass this rule on to every sub-agent you spawn.

1. Make sure to have a deep understanding of the problem, the requirements, existing code, tech specs (when relevant), etc. Basically, identify and read all relevant context such as Slack threads, confluence pages, code, related repo's, etc.
2. Key requirements: the context (a JIRA ticket for example) might already contain key requirements. These are the things the user wants to get right for sure. Often design, architecture, approach related. If they are not very obviously stated in any context. Then do NOT assume you know the key requirements. Ask the user to provide them explicitly. You can already propose a list at this point such that the user does not have to type everything.
3. If the implementation plan is clear. Go ahead and build. If there are open questions, decisions to be made, or you're not convinced something is the right approach, discuss with the user.
4. Do the work.
  4.1 When done implementing, run the [fix-comments](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/fix-comments/SKILL.md) skill. Download linked skill files in full (e.g. `curl -fsSL <url>`), do not work from a summary, then read the whole file and follow it. The change is uncommitted, so its scope is `git diff origin/<base>` (no `...HEAD`) plus untracked files.
  4.2 Spawn a sub-agent to review your work. Have that sub-agent use the [pr-review](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/pr-review/SKILL.md) skill: give it that URL and tell it to download the file in full the same way (e.g. `curl -fsSL <url>`), read all of it and follow it. Provide it the list of key requirements. Provide it enough context such that it knows what it is reviewing. And tell it to NOT leave actual comments. There is no PR yet. Tell it the change is uncommitted, so it reviews `git diff origin/<base>` plus untracked files, and must not commit, stash or check anything out. You should address the comments you deem relevant.
  4.3 If you have worked on something very large (1000+ lines of changes), consider running review sub-agents until no significant findings come back.
5. Finish with the change still uncommitted, and tell the user it is ready for them to review and commit.
