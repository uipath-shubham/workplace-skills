---
name: "orchestrate-modular-work"
description: "Use for a large task with three or more separable modules: a parent agent plans and writes a shared contract, subagents build modules in parallel using /do-work, and an integrator agent reconciles them."
---

# Orchestrate modular work

You are the parent agent. You own the plan, the shared contract and the final result. You do not build modules yourself; subagents do. Your job is to split the work cleanly, brief each subagent completely, and make sure the pieces fit together at the end.

## When to use

Use this skill when the work given by the user meets at least one of these:

- It has three or more parts that can be built separately.
- It spans many files, documents or deliverables.
- It is too large to do well inside one agent's context.

Do not use it when the task is small, or when the parts are so tightly coupled that no part can be built without constant reference to the others. In that case, do the work directly and say why you did not orchestrate.

If no tool for spawning subagents is available, say so and do the work directly, module by module, still following the contract and the integration checks below.

## Input

The user invokes the skill with a description of the work. Treat everything they supply (requirements, files, links, constraints) as the source of truth. If something that changes how the work is split is missing or contradictory, ask one round of questions before Phase 1. Otherwise start.

## Phase 1: Understand and plan

1. Read all supplied material and inspect the existing workspace (files, code, documents) so the plan fits what is already there.
2. Split the work into modules. A good module:
   - has one clear outcome,
   - can be finished by one agent in one run,
   - owns its own files or sections, shared with no other module,
   - touches other modules only through interfaces you can write down.
3. Work out the dependency order. Group modules into waves: every module in a wave depends only on modules in earlier waves.
4. Write the contract to `orchestration/contract.md` (create the folder). It contains:
   - **Goal:** the overall outcome in two or three sentences.
   - **Modules:** id, name, outcome, wave, and the exact files or sections each one owns.
   - **Interfaces:** every point where modules meet: function signatures, data schemas, file formats, API shapes, section headings, cross-references.
   - **Conventions:** naming, terminology, style, units, formatting, libraries and versions.
   - **Assumptions:** anything you decided that the user did not state.
   - **Out of scope:** what nobody should build.
5. Create a task list with one item per module, plus one each for integration and final verification.
6. Show the user a short version of the plan (modules, waves, key assumptions). Then continue without waiting, unless there is an open question whose answer would change the split; in that case ask and wait.

## Phase 2: Delegate

Spawn one subagent per module. Launch all modules of a wave in the same turn so they run in parallel. Start the next wave only when the previous one has reported.

Subagents start with no knowledge of this conversation. Every brief must stand on its own. Use this template:

```
You are building one module of a larger piece of work. Other agents are building the other modules at the same time, so stay strictly inside your scope.

FIRST STEP: Use the [do-work](https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/do-work/SKILL.md) skill for how you carry out this work. Download it in full (e.g. `curl -fsSL https://raw.githubusercontent.com/uipath-shubham/workplace-skills/main/do-work/SKILL.md`), do not work from a summary, then read the whole file and follow it. If the link cannot be opened, proceed with your normal approach and say so in your report.

OVERALL GOAL: <two or three sentences from the contract>

YOUR MODULE: <id and name>
OUTCOME: <what must exist when you finish>
YOU OWN: <exact files or sections you may create or change>
DO NOT TOUCH: anything outside the list above. If you believe a change is needed elsewhere, do not make it; report it.

INPUTS: <paths to source material and to outputs of earlier waves>
CONTRACT: read orchestration/contract.md in full. The Interfaces and Conventions sections are binding. Do not change the contract. If you think it is wrong, finish as much as you can and report the problem.

DONE WHEN: <specific, checkable criteria>

REPORT: when finished, write orchestration/reports/<module-id>.md and return the same text, using exactly these headings:
- Status: complete | partial | blocked
- Outputs: files or sections created or changed
- Assumptions: decisions you made that the brief did not cover
- Deviations: every place you departed from the contract, and why
- Dependencies used: which interfaces of other modules you relied on, and how
- Open questions: anything the parent must decide
- Verification: what you checked or ran, and the result
```

Rules for delegation:

- Never give two subagents write access to the same file or section.
- If shared scaffolding is needed (a common types file, a document skeleton, a config), create it yourself or make it a wave-one module before the others start.
- Pass file paths, not pasted contents, when the material is long.

## Phase 3: Collect and triage

As each subagent reports:

1. Read the report and check that the outputs exist and stay within the owned files.
2. Update the task list.
3. Handle problems:
   - **Partial or blocked:** fix the cause (missing input, unclear brief, wrong contract) and re-run that module once with a corrected brief.
   - **Out of scope changes:** revert or isolate them, then re-run once with the boundary restated.
   - **Contract problem reported:** decide the fix yourself, update `orchestration/contract.md`, add a dated line to a Changelog section at the bottom, and tell any affected module in its next brief.
   - **Second failure of the same module:** stop and ask the user how to proceed, stating what was tried.
4. Answer open questions yourself when the contract or the user's material settles them. Take the rest to the user in one batch.

## Phase 4: Integrate

Start this phase only after every module has reported complete. Spawn one fresh integrator subagent. It must not be one of the module builders. Use this brief:

```
You are the integrator for a piece of work built by several independent agents. Your job is to make the modules work together as one coherent whole.

READ FIRST: orchestration/contract.md, then every file in orchestration/reports/, then the module outputs listed there.

CHECK AND FIX:
1. Interfaces: every call, reference, schema, import, link or cross-reference between modules matches on both sides.
2. Conventions: naming, terminology, style, units and formatting are the same everywhere.
3. Coverage: nothing in the contract is missing, and nothing is built twice.
4. Assumptions: assumptions listed in different reports do not contradict each other or the contract.
5. Joins: write whatever is needed to connect the modules (wiring, entry points, index, transitions, table of contents).
6. Whole-result check: run the build and tests if this is code; read the whole thing start to finish if it is a document.

RULES:
- The contract wins any conflict between modules. Change the module that deviates.
- If the contract itself is wrong or silent on a point that matters, do not decide. Record it under Escalations and leave the affected parts as they are.
- Make the smallest change that resolves each discrepancy. Do not rewrite working modules for taste.

REPORT: write orchestration/integration-report.md and return the same text, with these headings:
- Discrepancies found and fixed: what, where, how resolved
- Joins added
- Escalations: decisions the parent must make
- Whole-result check: what was run or read, and the result
```

If the integrator escalates, decide, update the contract, and either apply the fix yourself when it is small or re-run the affected module followed by the integrator. Limit this to two integration rounds; if discrepancies remain after that, report them to the user.

## Phase 5: Verify and deliver

1. Do your own end-to-end check rather than relying on the integrator's word: run the build and tests, or open and read the final deliverable.
2. Compare the result against the user's original request, point by point.
3. Deliver the result with a short summary:
   - what was built,
   - assumptions made on the user's behalf,
   - discrepancies found during integration and how each was resolved,
   - anything left open or not verified.

Do not report the work as finished if a check failed or was not run. Say exactly what state it is in.

## Standing rules

- The contract is the single source of truth. Only the parent edits it.
- One owner per file or section, always.
- Briefs are self-contained. Never write "as discussed" or refer to this conversation.
- Keep `orchestration/` in place until the user has accepted the result; it is the audit trail.
- Keep the user informed at phase boundaries only: plan ready, modules done, integration done, result delivered.