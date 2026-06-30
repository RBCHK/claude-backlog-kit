## Backlog Management

Long-lived backlog lives in the project's **GitHub Issues** (`gh` auto-detects the repo from the git remote). Within-session todos go in your harness's task tool. Ephemeral parallel work happens via worktree chips. Issues are for anything that must outlive the session.

**Decision tree**:

- "Doing right now, this session, within the hour" → harness task tool
- "Spinning off in parallel in a worktree right now" → worktree chip
- "Need to do another day / another machine / can't remember when" → `/ticket`

**Slash commands** (in `.claude/commands/`):

- `/ticket "title"` — create an issue from a template (context / problem / acceptance / related files)
- `/backlog [filter]` — list open tickets, sorted by priority. Filters: `high`, `medium`, `low`, `manual`, any `area:*`, or free text for search
- `/take [num|search|empty]` — pull a ticket into work: reads the body, sets `status:in-progress`, branches via `gh issue develop`

**Labels** (minimal taxonomy — do not invent new ones lightly):

- `priority:high|medium|low` — urgency
- `type:bug|feat|refactor|infra|docs|research` — kind of work
- `area:*` — where in the code. **Project-specific**: ships with generic `ui`, `core`, `infra` — rename/extend to your real subsystems (e.g. `auth`, `api`, `payments`). `/ticket` adds a new `area:*` when none fits.
- `status:todo|in-progress|blocked|review` — state (exactly one at any time)
- `kind:manual-action` — for dashboard/UI tasks with no code change (Vercel, Stripe, console toggles, etc.)

**Rules**:

- **Don't ask for the ticket number.** If you don't remember, run `/backlog` or `/take <text>` first. Only ask if both turn up nothing.
- Always put `Closes #N` in PR descriptions so the issue auto-closes on merge.
- Acceptance criteria are mandatory in every ticket. Without them, a week later you'll argue about whether it's done.
- `kind:manual-action` tickets must NOT be taken via `/take` — they're for the human, not the agent. `/take` should refuse if it sees this label.

**Logging observations** (for retros and improvements to the system itself): `.claude/backlog-notes.md` (gitignored) — a log of "what worked, what didn't, what I'd change". `/ticket` and `/take` append one line per action.
