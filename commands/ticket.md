---
description: Create a GitHub issue for the backlog from current session context
---

You are creating a GitHub issue for the user's long-lived backlog. The user invoked `/ticket` with arguments: $ARGUMENTS

## Repo context

All `gh` commands below operate on the **current repository** (auto-detected from git remote). Do NOT add `--repo OWNER/REPO` flags — they break portability across projects. If `gh` fails with "not a git repository", the user is outside a git directory; print that clearly and stop.

## Workflow

1. **Parse the title** from $ARGUMENTS.
   - If empty or fewer than 8 chars: ask the user for a clear title and wait. Do not proceed.
   - If non-empty: use as the issue title (you may polish wording slightly, but preserve user's intent).

2. **Infer labels from current session context**:
   - `status:todo` — always.
   - `priority:high|medium|low` — pick based on what the user said in this session. If genuinely unclear, ask.
   - `type:bug|feat|refactor|infra|docs|research` — pick based on the nature of the work.
   - `area:*` — pick based on which subsystem (check `gh label list` for this project's areas). The shipped `ui`/`core`/`infra` are generic starters; if none fits, create a new `area:*` label rather than forcing a bad fit.
   - `kind:manual-action` — add ONLY if the ticket is configuration/dashboard work with no code change (e.g. "set Anthropic budget cap in Console").

3. **Draft the body** using this exact template (file paths in code style):

   ```markdown
   ## Context

   <Where this idea came from in the current session. Reference the discussion, the audit, the file you were reading, etc. 2-4 lines.>

   ## Problem / task

   <What needs to be done. Concrete, actionable. 2-5 lines.>

   ## Acceptance criteria

   - [ ] <Concrete check that proves it's done>
   - [ ] <Another check>
   - [ ] <Tests, if applicable>

   ## Related files

   - `src/path/to/file.ts:LINE` — <why relevant>
   - `src/other.ts` — <why relevant>

   ## Related links (optional)

   - <External docs, ADRs, gotchas>
   ```

   You may write the body in the user's preferred language (e.g. Russian section headings) if that's the project convention. Match what's already in existing tickets.

4. **Show the user the draft** before creating:
   - Title
   - Labels (comma-separated)
   - Body (full markdown)
   - Ask: "Create? (y/n/edit)"

5. **On confirmation**, write body to `/tmp/ticket-body-$(date +%s).md` (avoids shell escaping hell), then:

   ```bash
   gh issue create \
     --title "<title>" \
     --body-file /tmp/ticket-body-XXX.md \
     --label "status:todo,priority:X,type:X,area:X"
   ```

6. **Verify the issue was indexed** — `gh` has ~1-2s eventual consistency lag after `gh issue create`. Immediately after creation, run:

   ```bash
   gh issue view <num>
   ```

   If it errors with "not found", wait 2 seconds and retry once. If the second attempt still fails, surface that explicitly — the issue may exist but the next `/backlog` could miss it.

7. **Report back** to the user: issue number, URL, and a one-line summary. Append a one-line entry to `.claude/backlog-notes.md` in the format:
   ```
   YYYY-MM-DD HH:MM | created #N | <title> | <observation if any, else empty>
   ```

## Anti-patterns to avoid

- Don't create an issue with a vague title like "fix bug". Ask for specifics.
- Don't create an issue without acceptance criteria. If you can't write them, the ticket isn't ready.
- Don't create an issue for something that should be done in the current session right now (use the harness task tool instead).
- Don't auto-add `priority:high` to everything. Most tickets are `medium`.
- Don't invent file paths — only reference files actually mentioned in the session or grep the repo first.
- Don't add `--repo OWNER/REPO` flags to `gh` commands. The current repo is auto-detected; hardcoding the repo name breaks the skill on other projects.

## When user uses this for batch

If $ARGUMENTS contains "batch" or the user says "create N tickets", iterate through the list, drafting all of them, and ask for one confirmation for the whole batch (not N confirmations).
