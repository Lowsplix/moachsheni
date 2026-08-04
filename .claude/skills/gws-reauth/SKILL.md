---
name: gws-reauth
description: Diagnose and repair a broken Google connection for any mailbox wired in with /email-connect. Use when a gws command fails with an auth error, 401, "token", "credentials", or "not logged in", when gws auth status shows token_valid false or has_refresh_token false, when /daily-ops suddenly reports email as unavailable, or when the user says "google stopped working", "gmail is broken", "re-auth google", "refresh the token". Covers the headless silent refresh, the interactive browser re-login, and the passkey boundary an agent must not cross.
---

# gws Reauth

Keep the Google connection alive, and fix it fast when it dies. Setup lives in `/email-connect`; this skill is the repair half.

## Read this before touching anything

There are two completely different refresh mechanisms, and confusing them wastes an hour.

| Mechanism | Browser? | Passkey? | When it runs |
|---|---|---|---|
| **Silent refresh**: gws renews the 1-hour access token from the stored refresh token | No | No | Automatically, on every gws call |
| **Interactive re-login**: `gws auth login` | Yes | Maybe (Google step-up) | Only when the refresh token itself is dead |

**99% of the time there is nothing to do.** Silent refresh is headless. Only reach for an interactive re-login once you have confirmed a token is genuinely dead.

Refresh tokens die from exactly three things:

1. Access was explicitly revoked.
2. The account sat unused for about six months.
3. **The OAuth consent screen is still in Testing mode.** Google expires external test users' refresh tokens after **7 days**. The signature is unmistakable: everything works for a week, dies all at once, a re-login fixes it, and seven days later it happens again. This is a console setting, not a bug in the CLI. Publish the consent screen and it stops forever. See `../email-connect/references/oauth-setup.md`.

If a mailbox breaks roughly weekly, stop re-authenticating it and go fix number 3.

## Diagnose first

The engine is shared with `/email-connect`:

```bash
cd .claude/skills/email-connect/scripts

./gws-accounts.sh check all      # live ping per mailbox. Does NOT re-auth
./gws-accounts.sh status <slug>  # local token state, no network call
```

| Result | What it means | Next step |
|---|---|---|
| `OK` | The token works and belongs to the right address | Stop. The failure is somewhere else: a missing scope, a disabled API, a bad request |
| `WRONG` | The folder is authenticated, but as a different Google account than the list expects | Re-login that slug and pick the correct address |
| `FAIL` | No token, or Google rejected it | Re-login that slug |

`status` adds detail when `check` says FAIL: `has_refresh_token: false` means a full re-login is required, `token_valid: false` alone usually resolves itself on the next call.

Never start a re-login without a FAIL or WRONG in hand. `check` and `status` are read-only and cost nothing.

## Interactive re-login

The script does the mechanics. A human, or an agent driving a browser on this machine, does the approval.

```bash
./gws-accounts.sh start <slug>    # prints URL=... , keeps waiting in the background
./gws-accounts.sh wait <slug>     # blocks until approved, then verifies
./gws-accounts.sh cancel <slug>   # kills a login that was abandoned
```

Step by step:

1. `start <slug>`. Take the `URL=` line. The login process is now waiting on a random `localhost:PORT`.
2. Open that URL in a browser **on this machine**. The redirect targets this machine's own localhost, so a phone or another computer cannot complete it.
3. Pick the matching account. Watch for near-duplicate addresses (`you@gmail.com` vs `you9@gmail.com`); choosing the wrong one is what produces a `WRONG` result later.
4. If Google shows **"Verify it's you"**, a passkey prompt, Touch ID, or a phone challenge: **stop**. This is a security gate. An agent must not attempt to bypass it. Hand the keyboard to the human and continue once they confirm.
5. Click through **"Google hasn't verified this app"**: Advanced, then "Go to ... (unsafe)". Expected for an unverified personal OAuth client.
6. Approve the scopes.
7. Google redirects to `http://localhost:PORT/?code=...` and the waiting process catches it and saves the new encrypted token by itself.
8. `wait <slug>` confirms the redirect landed and re-verifies with a live ping.

Tokens are persisted by gws (encrypted `credentials.enc` and `token_cache.json` in that mailbox's config dir, key held in the OS keychain). There is no separate save step.

## Hard rules

- **Never** type a Google password, and never complete a passkey, 2FA, or CAPTCHA on the user's behalf. An agent may click a plain "Continue" that summons the OS Touch ID dialog, but the human provides the biometric.
- `start` only replaces the existing token on **successful** completion, so an aborted attempt leaves the old working token intact. Safe to retry.
- Always `check` before you `start`. Re-authenticating a healthy mailbox risks turning `OK` into `WRONG`.
- Credentials are encrypted against this machine's keychain. Copying the config folder to another computer does not work; that machine logs in for itself.
- Never print tokens, credentials, or the contents of `client_secret.json`.
