---
name: daily-ops
description: Morning ops sweep. Goes over every connected communication channel (email, WhatsApp, calendar, meeting transcripts), extracts what needs action (documents to send, proposals, invoices, follow-ups), and turns each one into a task in Tasks/Tasks.md. Use when the user says "/daily-ops", "morning sweep", "what needs my attention today", or a scheduled morning run fires.
---

# Daily Ops

One pass over all communication, out comes a task list. Read-and-propose only: this skill NEVER sends, replies, archives, or deletes anything.

## Phase 1: Inventory channels

Detect what this environment can actually read. Typical sources:

- **Email**: a Gmail/Outlook MCP connector, or a CLI like `gws` / `gam`.
- **WhatsApp**: a CLI like `wacli`, or an MCP connector.
- **Calendar**: calendar MCP or CLI. Today + next 3 days.
- **Meeting transcripts**: a transcripts folder or meeting-notes tool (Fireflies, Timeless, Granola...), or `Intelligence/meetings/`.

For each source: if access exists, use it. If not, note it as unavailable and move on. Never fake data for a channel you could not read.

## Phase 2: Sweep

Window: since yesterday morning (48h on Mondays).

Per channel, collect items that imply work owed:

- Someone waiting on a reply from the operator.
- A promise the operator made ("I'll send the proposal", "invoice coming").
- A document/proposal/invoice that needs to go out.
- A lead or new inquiry that nobody answered yet.
- A meeting that happened but has no follow-up recorded.
- A meeting coming up that needs prep.

Skip: newsletters, notifications, group noise, anything already handled.

## Phase 3: Turn into tasks

For each item, write one task line to `Tasks/Tasks.md` under today's date heading:

```markdown
## YYYY-MM-DD

- [ ] Send proposal to [[Client Name]] (promised in WhatsApp, Tue) #followup
- [ ] Reply to [[Lead Name]] about pricing (email, waiting 2 days) #lead
- [ ] Invoice [[Company]] for July retainer #money
```

Rules:
- One line per task, verb first, source channel + age in parentheses.
- `[[wikilinks]]` for every person and company.
- Tags: `#lead` `#money` `#followup` `#prep`.
- Dedup against existing open tasks: if the task already exists, do not add it again.

## Phase 4: Report

End with a short digest, most urgent first:

1. **Hot** (money or a waiting lead)
2. **Waiting on you** (people expecting a reply)
3. **Coming up** (meetings needing prep)
4. Channels checked, channels unavailable.

Log the run to `Memories/YYYY-MM-DD.md` (one bullet: channels swept, tasks created).

## Guardrails

- Never send, reply, label, archive, or delete. Propose only.
- Never invent an item you did not actually read from a source.
- A channel that errors gets reported as unavailable, not silently skipped.
