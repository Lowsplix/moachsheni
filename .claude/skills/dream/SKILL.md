---
name: dream
description: Nightly memory consolidator. Reads the last 2 days of raw logs in Memories/YYYY-MM-DD.md and distills what matters into the root MEMORY.md index, an evergreen ## Lessons section (failures with their causes, never ages out) plus a rolling 14-day ## Memories window, capped at ~60 lines total. Use when the nightly scheduled run fires, or when the user says "/dream", "dream now", "consolidate memory". Idempotent per day via the last-dream heartbeat.
---

# Dream

The agent that dreams. All day, sessions append raw entries to `Memories/YYYY-MM-DD.md`. At night, dream reviews the day, keeps what a future session needs, and forgets the rest. Dream is the ONLY writer of `MEMORY.md`.

## Dates

```bash
TODAY=$(date +%F)
D1=$(date -v-1d +%F 2>/dev/null || date -d "1 day ago" +%F)   # yesterday
D2=$(date -v-2d +%F 2>/dev/null || date -d "2 days ago" +%F)  # overlap, absorbs one missed run
```

## Phase 1: Orient

Read `MEMORY.md` in full. Line 1 is the heartbeat `last-dream: YYYY-MM-DD` (or `never`). If the file is missing, recreate the skeleton (heartbeat line, `# Workspace Memory`, `## Lessons`, `## Memories`) and continue.

- If `last-dream` equals `$TODAY`: report "already dreamt today", stop.
- Otherwise note existing entries: consolidation dedups against them.

## Phase 2: Gather

Read `Memories/$D1.md` and `Memories/$D2.md`.

- Both missing or empty: report "nothing to consolidate", still stamp the heartbeat, skip to Phase 5.
- One missing is normal (the 2-day window overlaps on purpose); use what exists.
- Ignore older dailies and other files in `Memories/`.

## Phase 3: Consolidate

Extract only what a future session needs to be productive.

**Keep-list (the only things that qualify):**
- **Failures and lessons, causal.** What went wrong, the assumption that caused it, the rule that prevents a repeat. In the dailies these are marked `**Failure:**`; sweep those first. Highest-value category: a failures log prunes the search space better than a success log.
- User corrections and stated preferences.
- Decisions with consequences, plus the reason.
- Reproducible commands, paths, names, numbers.
- Gotchas that cost real time, with the fix.
- Themes seen twice across the window (recurring pain = signal).

**Drop:** narrative process, one-off trivia, anything re-derivable from live vault state.

**Entry format, one line per memory:**
- `[YYYY-MM-DD]` prefix (absolute date, never "yesterday").
- Under ~150 chars after the prefix.
- Must contain a concrete noun: a path, command, name, or number.
- A lesson names the trigger and the rule: `[YYYY-MM-DD] Lesson: <situation> -> <do / don't>, because <mechanism>`.

**Dedup, newest wins:** if a new line supersedes or contradicts an existing entry, write the new line and DELETE the superseded one in the same edit. A broad lesson collapses the narrow cases that taught it.

**Two destinations:**
- Failures and lessons go to `## Lessons`, newest at top. Evergreen: exempt from the aging window.
- Everything else goes to `## Memories`, newest at top (rolling window).

## Phase 4: Prune (keep MEMORY.md short)

`MEMORY.md` is a rolling window plus pointers, never a growing log.

- **Rolling 14-day window (`## Memories` only):** entries older than 14 days move out into `Memories/topics/<topic>.md` (create as needed, group by obvious topic). Leave ONE pointer line per topic: `[YYYY-MM-DD] Older <topic> memories in Memories/topics/<topic>.md`.
- **`## Lessons` does not age.** Soft cap ~20 lines; over that, demote the oldest/narrowest to `Memories/topics/lessons.md` with one pointer line.
- **Hard cap: `wc -l < MEMORY.md` must be 60 or less.** Still over? Demote the oldest `## Memories` entries until under. Never drop a lesson to make room.
- A lesson that should become a live rule in `CLAUDE.md` is flagged in the run report as a merge candidate, NOT applied. Dream writes memory only; the human merges behavior changes.

## Phase 5: Heartbeat

1. Set line 1 of `MEMORY.md` to `last-dream: $TODAY`.
2. If the vault is a git repo, commit memory files only: `git add MEMORY.md Memories/ && git commit -m "dream: consolidate $TODAY"`. Never push, never `git add -A`.
3. Report: lessons added, entries added, superseded lines deleted, lines demoted, merge candidates flagged, final line count.

## Guardrails

- Never invent facts not present in the dailies; every line must trace to a source bullet.
- Never write any file except `MEMORY.md` and `Memories/topics/*.md`. Dailies are read-only here.
- A stale `last-dream` (2+ days old) at session start means the nightly run is not firing; run `/dream` manually and check the scheduler.
