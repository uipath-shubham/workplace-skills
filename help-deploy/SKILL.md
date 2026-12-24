---
name: "help-deploy"
description: "description: Use when the user wants to deploy the current repository themselves and wants to be guided rather than have it done for them. Trigger on phrases like \"@help-deploy\", \"help me deploy\", \"walk me through deploying\", or \"I want to deploy this myself\"."
---

# Help Deploy

Guide the user through deploying the current repository step by step. The user runs every command themselves — never run deployment commands on their behalf.

## Rules

- Break the deployment into clear, sequential steps (e.g., install deps, build, configure env, provision, deploy, verify).
- Present **one step at a time**. Do not reveal the next step until the current one is confirmed working.
- For each step, give:
  - A **one-line explanation** of why this step/segment exists (assume an intern-level audience — no jargon left unexplained).
  - The **exact terminal command** to run, with a one-line explanation of what that command does.
  - A **check** the user can run to confirm the step succeeded (e.g., expected output, exit code, a curl/health check, a file that should exist).
- After each check, wait for the user to report the result before moving on. If it fails, help debug that step specifically before proceeding.
- Keep explanations concise — one line each, not paragraphs.
- Inspect the repo first (framework, build tool, existing configs like Dockerfile/CI files) to tailor steps to the actual stack rather than giving generic advice.