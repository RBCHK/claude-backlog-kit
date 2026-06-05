---
description: Take a backlog ticket into work — read it, mark in-progress, create a branch
---

The user wants to start work on a backlog ticket. Argument: $ARGUMENTS

## Repo context

All `gh` commands below operate on the **current repository** (auto-detected from git remote). Do NOT add `--repo OWNER/REPO` flags — they break portability across projects. If `gh` fails with "not a git repository", print that clearly and stop.

## Resolution rules

1. **If $ARGUMENTS is a number** (e.g. `47`):
   - Use that issue number directly.

2. **If $ARGUMENTS is text** (e.g. `abort signal`):

   ```bash
   gh search issues "$ARGUMENTS" --state open --json number,title,labels --limit 10
   ```

   - 1 match → use it.
   - Multiple matches → list them as a numbered menu, ask user which one. Wait.
   - 0 matches → report "No match for `$ARGUMENTS`. Try `/backlog` or other keywords."

3. **If $ARGUMENTS is empty**:

   ```bash
   gh issue list --state open \
     --label "status:todo,priority:high" \
     --json number,title,createdAt \
     --jq 'sort_by(.createdAt) | .[0]'
   ```

   - Print: "Taking #N as the oldest high-priority ticket. Objections? (y to proceed, or name a number)"
   - Wait for confirmation.

## Execution sequence

Once issue number is determined (call it `N`):

1. **Read the full issue** including comments:

   ```bash
   gh issue view N --comments
   ```

2. **Verify the ticket is actionable**:
   - If `status:in-progress` → ask: "Ticket already in progress. Continue or pick another?"
   - If `status:blocked` → ask: "Ticket is blocked. Take anyway?"
   - If `kind:manual-action` → STOP. Print: "This is a `kind:manual-action` ticket — not for Claude Code. Open in browser and do it by hand: <URL>"

3. **Check current branch state**:

   ```bash
   git status --short && git branch --show-current
   ```

   - If working tree dirty: refuse. Ask user to commit/stash first.
   - If on `main`: proceed (gh issue develop will create branch from main).
   - If on another feature branch: warn user, ask whether to switch.

4. **Move to in-progress + create branch**:

   ```bash
   gh issue edit N \
     --add-label "status:in-progress" \
     --remove-label "status:todo"

   gh issue develop N --checkout --base main
   ```

   This auto-names the branch like `47-pass-request-signal-to-streamtext` and links it to the issue (PR will auto-close issue on merge if PR body has "Closes #N").

5. **Investigate blast radius — MANDATORY before brief**.

   Tickets are written quickly and often miss places where the proposed approach could break things. Before drafting any plan, behave like a senior engineer reviewing a junior's PR description: don't trust the ticket, verify against the actual code.

   For each key symbol mentioned in the ticket (env var, function name, table name, API route, prompt name, library), run:

   ```bash
   grep -rn "<symbol>" --include='*.ts' --include='*.tsx' --include='*.yml' --include='*.yaml' --include='*.json' . 2>/dev/null | grep -v node_modules | grep -v ".next" | grep -v "src/generated"
   ```

   Then read the relevant supporting files surfaced by grep:
   - `.github/workflows/ci.yml` — what env vars are set in CI? does e2e depend on the symbol?
   - `tests/global-setup.ts` and any `tests/**/*.spec.ts` referencing the symbol — Playwright assumptions
   - Any framework config file (e.g. `vercel.json`, `next.config.js`) — runtime config, cron schedules, build flags
   - `.claude/skills/gotchas/**/*.md` — known footguns near this code (`grep -rl "<symbol>" .claude/skills/gotchas/`)
   - `docs/adr/*.md` — architectural decisions that constrain the approach
   - Any imported helper that the ticket's "affected files" doesn't list

   The investigation answers three questions:
   1. **Where else is this used?** (callers, tests, env, configs)
   2. **What flows would break if I implement the ticket literally?** (CI e2e, cron jobs, webhooks, scheduled tasks)
   3. **Does the ticket's proposed approach actually fit the code, or is there a safer/simpler one?**

   If the ticket says "replace X with Y" but grep shows X is also used in CI workflow / Playwright setup / a gotcha file — surface that immediately. The right move is often **defense in depth** (keep both) rather than a literal replace that would silently break a flow nobody listed in the ticket.

6. **Brief the user** with a structured plan that includes investigation findings:

   ```
   Taking #N: <title>

   ## From the ticket
   - <Context: 1-2 lines>
   - <Acceptance criteria as checklist>

   ## Investigation (what I checked)
   - Touched by grep: <list of files beyond ticket's "Related files">
   - CI/test setup: <how it uses the symbol; will my change break e2e?>
   - Related gotchas: <list with relative paths, if any>
   - ADRs: <if any constrain this>

   ## Did not check (if any)
   - <X>: <reason — usually "out of scope" or "no signal in grep">

   ## Proposed approach
   - <Approach summary in one sentence>
   - <If different from what ticket described — explain why>
   - <Trade-offs if any>

   ## Plan
   1. <Concrete step>
   2. <Concrete step>
   3. Tests in <__tests__/...>
   4. Local smoke / verification
   5. Commit + PR with "Closes #N"

   Go?
   ```

7. **After user confirms**, append to `.claude/backlog-notes.md`:
   ```
   YYYY-MM-DD HH:MM | took #N | <title> | <observation>
   ```

## Anti-patterns

- **Don't follow the ticket literally if grep contradicts it.** Tickets are sketches, not specs. If investigation reveals the proposed approach would break a flow the ticket didn't mention (CI env, Playwright setup, cron, webhook), surface this in the brief and propose an adjusted approach with reasoning. The user wrote the ticket fast; they'd rather rethink than ship a regression.
- **Don't propose a design based only on the ticket's "Related files" list.** That list is what the ticket author remembered. Investigation often surfaces 2-5 additional touchpoints. Read them before brief.
- **Don't skip Investigation even on "obvious" tickets.** A two-file ticket can have a five-file blast radius. If the symbol is genuinely used in only one place, the grep takes 5 seconds and confirms the assumption — cost is trivial.
- Don't start coding without showing the plan and getting user confirmation.
- Don't take a ticket if working tree is dirty — too easy to mix unrelated changes.
- Don't ignore `kind:manual-action` — open them only in browser, never in Claude Code.
- Don't skip the `gh issue develop` step — branch-issue linking is what makes PR auto-close work.
- Don't take a ticket without reading the comments — there might be context the body doesn't have.
- Don't add `--repo OWNER/REPO` flags. The current repo is auto-detected; hardcoding breaks portability.
