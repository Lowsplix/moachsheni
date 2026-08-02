# Memories

Raw layer of the memory system. One note per day, `YYYY-MM-DD.md`, append-only. Sessions log what happened here; the nightly `/dream` skill distills it into the root `MEMORY.md`. Sessions read `MEMORY.md`, not this folder.

## Daily note format

- Frontmatter: `type: memory-log`, `date`, `status: active`, `tags: [memory]`.
- Body: flat bullets, appended in order. `[[wikilinks]]` for entities.

## Logging a failure (causal, not symptom)

```
- **Failure:** <what outcome went wrong> -> <the assumption that caused it> -> **Fix:** <the rule for next time>.
```

Dream lifts these into the evergreen `## Lessons` section of `MEMORY.md`. Failures are the highest-value thing you can log.
