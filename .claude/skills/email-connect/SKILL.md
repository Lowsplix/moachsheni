---
name: email-connect
description: Connect one or more Google accounts (Gmail, Drive, Calendar) to this vault through the gws CLI, and keep them connected. Registers each mailbox with its own config dir so one machine can run several inboxes side by side, runs any gws command as a chosen account, checks whether each token is still alive, and drives the rare interactive re-login when one dies. Use when the user says "/email-connect", "connect my email", "add another mailbox", or when a Google command fails with an auth, 401, token, or "not logged in" error.
---

# Email Connect

Give the vault access to your mailboxes, and keep that access alive. This is what `/daily-ops` reads from: without it, email shows up as an unavailable channel.

Most people do not have one inbox. There is a personal address, a work address, often a third for purchases and subscriptions. This skill wires all of them into one machine so the agent can read from whichever one the job needs.

## How it works

[`gws`](https://github.com/google/google-workspace-cli) is the Google Workspace CLI. It handles one account at a time, and picks which one by reading the `GOOGLE_WORKSPACE_CLI_CONFIG_DIR` environment variable. So the whole trick is one folder per mailbox, and a script that points gws at the right folder.

The engine is `scripts/gws-accounts.sh`. It keeps the mailbox list in one file, `~/.config/gws/accounts.conf`:

```
main=you@gmail.com
work=you@company.com
```

Each account gets `~/.config/gws/<slug>/` for its own encrypted credentials. Routing, health checks, and re-login all follow from that file.

## Commands

Run from `.claude/skills/email-connect/scripts/`.

| Command | What it does |
| --- | --- |
| `./gws-accounts.sh add <slug> <email>` | Register a mailbox: creates its folder, copies the OAuth client in, adds it to the list |
| `./gws-accounts.sh list` | Every mailbox and where its credentials live |
| `./gws-accounts.sh run <slug> <gws args>` | Run any gws command as that mailbox. The one you use daily |
| `./gws-accounts.sh check all` | Live ping per mailbox: OK, WRONG (token belongs to another address), FAIL (needs login) |
| `./gws-accounts.sh status <slug>` | Local token state, no network call |
| `./gws-accounts.sh start <slug>` | Begin an interactive login. Prints `URL=...`, waits in the background |
| `./gws-accounts.sh wait <slug>` | Block until that login is approved, then verify it |
| `./gws-accounts.sh cancel <slug>` | Kill an abandoned login |
| `./gws-accounts.sh selftest` | Check the script itself. No accounts touched, no network |

Reading a mailbox is then:

```bash
./gws-accounts.sh run work gmail +triage
./gws-accounts.sh run main gmail users messages list --params '{"userId":"me","q":"is:unread"}'
```

## First-time setup

Prerequisite: one OAuth desktop client, created once in Google Cloud Console, saved as `~/.config/gws/client_secret.json`. Every mailbox shares it. `references/oauth-setup.md` has the steps and the traps.

1. Check gws is installed: `gws --help`.
2. Register: `./gws-accounts.sh add main you@gmail.com`.
3. Log in: `./gws-accounts.sh start main`. Open the `URL=` line in a browser **on this machine** (the login completes over localhost). Sign in, click through the "Google hasn't verified this app" warning with Advanced, then "Go to ... (unsafe)", and approve.
4. Confirm: `./gws-accounts.sh wait main`, which ends with a live check.
5. Repeat for each extra mailbox. Same OAuth client, different slug.

If Google asks to verify your identity with a passkey, Touch ID, or a phone prompt, the human does that part.

## When email suddenly stops working

Run `./gws-accounts.sh check all` first.

| Result | Meaning | Do this |
| --- | --- | --- |
| `OK` | Working | Nothing. The problem is elsewhere |
| `WRONG` | That folder is logged into a different address than the list expects, usually the wrong account was picked during login | `start` that slug again, pick the right address |
| `FAIL` | No token, or Google rejected it | `start` that slug again |

Almost always there is nothing to do. gws renews its short-lived access token from a stored refresh token automatically, headless, no prompt. An interactive login is only needed when the refresh token itself dies.

Refresh tokens die from three things: access was revoked, the account sat unused for about six months, or the OAuth consent screen is still in **Testing** mode. That last one catches everybody: in Testing mode Google expires refresh tokens after **7 days**, so the automation breaks every week and you blame the tool. Publish the consent screen once and it stops. `references/oauth-setup.md` explains it.

## Hard rules

- Never type a Google password, and never complete a passkey, 2FA, or CAPTCHA on the user's behalf. Drive everything up to that line, then hand it over.
- `start` only replaces the old token when a login actually succeeds, so an abandoned attempt leaves the working setup intact. Safe to retry.
- Prefer `check` and `status` (read-only) before reaching for `start`.
- Never print credentials, tokens, or the contents of `client_secret.json`.
- Credentials are encrypted against the machine's keychain. Copying the folder to a second computer does not work; log in again there.
