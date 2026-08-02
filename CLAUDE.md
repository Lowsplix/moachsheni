# Second Brain (מוח שני)

Personal AI-operated knowledge base. All state lives in markdown files that Claude reads, writes, and maintains. The vault is both the knowledge base AND the operating system.

## Session startup

On first response:
1. Silently read `MEMORY.md` (curated memory) and the latest note in `Daily/`.
2. Work. Route every meaningful output to the right folder (table below).

## Knowledge routing

Every piece of info has a home. No catch-all.

| Type of info                                  | Route to                    |
| --------------------------------------------- | --------------------------- |
| Who you are, preferences, working style       | `Context/operator.md`       |
| Company, products, clients                    | `Context/organization.md`   |
| Project state, specs, progress                | `Projects/{name}/`          |
| Meeting notes and call transcripts            | `Intelligence/meetings/`    |
| Decisions and their reasoning                 | `Intelligence/decisions/`   |
| Market and competitor research                | `Intelligence/market/`      |
| Reusable frameworks, prompts, templates       | `Resources/`                |
| Tasks and action items                        | `Tasks/Tasks.md`            |
| Daily working notes                           | `Daily/YYYY-MM-DD.md`       |
| Raw implementation log (what happened today)  | `Memories/YYYY-MM-DD.md`    |

## Rules

1. Every file lives in an existing folder. Never create loose files in the vault root.
2. Use `[[wikilinks]]` for every entity (people, companies, projects) in vault files.
3. Log meaningful work to `Memories/YYYY-MM-DD.md` during the session, raw and append-only. Log failures too, in causal form: `**Failure:** <what went wrong> -> <why> -> **Fix:** <rule for next time>`.
4. NEVER append to `MEMORY.md` directly. The nightly `/dream` skill is its only writer.
5. Every note gets frontmatter: `type`, `date`, `status`, `tags`.
6. Notes are standalone and composable. One concept per note.
7. User corrections become permanent rules in this file. Don't ask, just add.

## Memory system (three layers)

- `Memories/YYYY-MM-DD.md`: raw daily log. Sessions append to it all day.
- `MEMORY.md`: curated index. Read at session start. Written ONLY by `/dream`.
- The skills close the loop: `/daily-ops` (morning), `/optimize` (weekly), `/dream` (nightly).

## Frontmatter template

```yaml
---
type: meeting | decision | research | project | memory-log
date: YYYY-MM-DD
status: active
tags: [tag1, tag2]
---
```
