---
description: List open backlog tickets, sorted by priority
---

Show the user's backlog of open tickets in the **current repository**. Optional filter: $ARGUMENTS

## Repo context

All `gh` commands below operate on the current repository (auto-detected from git remote). Do NOT add `--repo OWNER/REPO` flags — they break portability across projects. If `gh` fails with "not a git repository", print that clearly and stop.

## Filter resolution

Parse $ARGUMENTS:

- Empty → show everything with `status:todo` (default)
- `high` / `medium` / `low` → add `priority:$ARGUMENTS` filter
- `manual` → add `kind:manual-action` filter
- `inprogress` / `in-progress` → use `status:in-progress` instead of `status:todo`
- `blocked` → use `status:blocked` instead
- `review` → use `status:review` instead
- Anything matching an existing `area:*` label → add `area:$ARGUMENTS` filter
- Anything else → treat as full-text search via `gh search issues`

## Default query

```bash
gh issue list \
  --state open \
  --label "status:todo" \
  --json number,title,labels,updatedAt \
  --limit 50
```

Add additional `--label` flags as required by the filter.

## Output format

Group by priority. Within each group sort by `updatedAt` descending (most recent first).

```
HIGH (N)
  #47  Cancel in-flight request on client disconnect                 area:core    2d
  #48  Validate webhook signatures before processing                 area:core    2d
  #49  Enable WAF in the hosting dashboard               [manual]     area:infra   2d

MEDIUM (N)
  #50  ...
```

Rules:

- Truncate titles to 60 chars (add `…` if cut).
- Show `[manual]` tag if `kind:manual-action` label is present.
- Show area as `area:X` (extract from labels).
- Show age in compact form: `2d`, `5h`, `3w`.
- If a priority bucket is empty, omit it entirely.

## Empty state

If 0 tickets match:

- For default view: "Backlog is empty. `status:in-progress`: N tickets in flight."
- For filtered view: "No open tickets matching `<filter>`. Try `/backlog` without a filter."

## Footer

After the list, print one line:

```
Total open: N todo, M in-progress, K blocked. Use /take <num> or /take <search>.
```

Get those counts via:

```bash
gh issue list --state open --label status:todo --json number --jq 'length'
gh issue list --state open --label status:in-progress --json number --jq 'length'
gh issue list --state open --label status:blocked --json number --jq 'length'
```

## Anti-patterns

- Don't dump raw `gh` output. Format it.
- Don't show `done` or `closed` tickets — they're history, not backlog.
- Don't interpret "high" as a search keyword if it's a recognised filter.
- Don't add `--repo OWNER/REPO` flags. The current repo is auto-detected; hardcoding breaks portability.
