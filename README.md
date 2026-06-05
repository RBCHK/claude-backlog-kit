# claude-backlog-kit

A backlog system for Claude Code projects, built on GitHub Issues.

Three slash commands — `/ticket`, `/backlog`, `/take` — plus a recommended label taxonomy, plus a documentation block for your `CLAUDE.md`. One install command. Works on any GitHub repo you have `gh` access to.

## What you get

- **`/ticket "title"`** — create a GitHub issue from a template the agent fills in from session context. Includes acceptance criteria and related files.
- **`/backlog [filter]`** — list open tickets grouped by priority. Filters: `high`, `medium`, `low`, `manual`, `area:*`, or free text.
- **`/take [num|search]`** — pull a ticket into work. Reads it, marks `status:in-progress`, creates a branch via `gh issue develop`, investigates the blast radius, briefs you with a plan.
- **21 labels** in a minimal taxonomy: `priority:*`, `type:*`, `area:*`, `status:*`, `kind:manual-action`.
- **`CLAUDE.md` block** explaining the workflow to the agent.

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/RBCHK/claude-backlog-kit/main/install.sh)
```

Run this inside any git repo that has a GitHub remote. The script:

1. Drops `/ticket`, `/backlog`, `/take` into `.claude/commands/`.
2. Creates the 21 labels via `gh label create --force` (idempotent).
3. Appends a `## Backlog Management` block to `CLAUDE.md` (creates the file if missing, skips if the block is already there).
4. Adds `.claude/backlog-notes.md` to `.gitignore`.

Safe to re-run.

### Prerequisites

- `git`
- `gh` (the GitHub CLI), authenticated via `gh auth login`
- `curl`
- A git repo with a GitHub remote (`gh repo view` must work in the current directory)

### Pinning a version

```bash
CLAUDE_BACKLOG_KIT_BRANCH=v1.0.0 bash <(curl -fsSL https://raw.githubusercontent.com/RBCHK/claude-backlog-kit/v1.0.0/install.sh)
```

### Using your own fork

```bash
CLAUDE_BACKLOG_KIT_REPO=you/your-fork bash <(curl -fsSL https://raw.githubusercontent.com/you/your-fork/main/install.sh)
```

## Try it

```
> /ticket "investigate flaky e2e on PR #123"
```

Claude drafts an issue body with context, acceptance criteria, and related files, then asks for confirmation before calling `gh issue create`.

```
> /backlog
```

```
HIGH (3)
  #47  Pass request.signal to streamText for client-disconnect       area:ai      2d
  #48  Replace ALLOW_TEST_SEED with VERCEL_ENV check                 area:auth    2d
  #49  Set hard monthly spend cap on Anthropic API key  [manual]     area:ai      2d

MEDIUM (2)
  #50  Calibrate AI quota estimates                                  area:billing 5d
  #51  Audit CRON_SECRET hygiene                                     area:cron    5d

Total open: 5 todo, 2 in-progress, 0 blocked. Use /take <num> or /take <search>.
```

```
> /take 47
```

Claude reads the issue with comments, refuses if it's marked `kind:manual-action`, switches to a fresh branch via `gh issue develop`, **investigates the blast radius** (grep for every symbol mentioned in the ticket, read CI workflows / Playwright setup / ADRs / gotchas that touch the same code), and only then briefs you with a plan that flags surprises before you start coding.

## Label taxonomy

- **`priority:*`** — `high`, `medium`, `low`
- **`type:*`** — `bug`, `feat`, `refactor`, `infra`, `docs`, `research`
- **`area:*`** — `auth`, `ai`, `cron`, `billing`, `ui`, `content`, `infra` (project-specific; edit `labels.tsv` to taste before installing)
- **`status:*`** — `todo`, `in-progress`, `blocked`, `review` (exactly one at a time)
- **`kind:manual-action`** — dashboard/UI work with no code change. `/take` refuses to touch these.

To customize the taxonomy, fork the repo and edit `labels.tsv`, then install from your fork via `CLAUDE_BACKLOG_KIT_REPO`.

## Optional: auto-log hook

`.claude/backlog-notes.md` is a gitignored journal where `/ticket` and `/take` are supposed to append a one-liner each time. In practice, agents forget. The optional `hooks/post-tool-use.sh` hook automates it — any time Claude runs `gh issue create` or `gh issue close`, the hook appends an `(auto-logged)` line.

Install:

```bash
curl -fsSL https://raw.githubusercontent.com/RBCHK/claude-backlog-kit/main/hooks/post-tool-use.sh \
  -o .claude/hooks/post-tool-use-backlog-kit.sh
chmod +x .claude/hooks/post-tool-use-backlog-kit.sh
```

Then register in `.claude/settings.json`:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "$CLAUDE_PROJECT_DIR/.claude/hooks/post-tool-use-backlog-kit.sh" }
        ]
      }
    ]
  }
}
```

Requires `jq` for parsing the hook payload.

## Uninstall

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/RBCHK/claude-backlog-kit/main/uninstall.sh)
```

Removes the command files and deletes the 21 labels (`gh` refuses to delete labels currently applied to issues — those survive). Leaves `CLAUDE.md` and `.gitignore` untouched; edit them by hand if you want them clean.

## Design notes

### Why GitHub Issues, not a Markdown backlog?

- Outlives the worktree, the machine, and `/clear`.
- Cross-references (`#123`) are clickable from anywhere — PRs, commit messages, other issues.
- `gh search issues "abort signal"` works without indexing a local file.
- Cross-device sync is GitHub's problem, not yours.

### Why `kind:manual-action`?

Some tickets are "set the spend cap in the Anthropic console" or "enable WAF in the Vercel dashboard". They don't need code. Tagging them with `kind:manual-action` lets `/take` refuse them — saving the agent from trying to grep a codebase for something that lives in a SaaS console.

### Why `gh issue develop` instead of `git checkout -b`?

It creates a branch that GitHub links to the issue, so the PR auto-closes the issue on merge (when you write `Closes #N` in the PR body). No script-side bookkeeping.

### Why mandatory investigation in `/take`?

Tickets are sketches written under time pressure. "Replace X with Y" sounds simple until you grep and find X is also used in CI workflows, Playwright setup, and a gotcha file. The investigation step catches that before any code lands.

## Provenance

Extracted from a working Postimi backlog system after 27 days and 25 tickets of real-world use. See [the parent ticket](https://github.com/RBCHK/Postimi/issues/144) for the extraction history.

## License

MIT — see [LICENSE](LICENSE).
