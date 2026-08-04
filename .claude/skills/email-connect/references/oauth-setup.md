# Google OAuth setup for gws

Read this once during first-time setup, or when logins keep breaking.

## What you are creating

One **OAuth desktop client**, in one Google Cloud project. Every mailbox the owner adds reuses that same client. Only the login is per mailbox.

Steps in Google Cloud Console:

1. Create a project (any name).
2. **APIs and Services, Library**: enable the APIs you actually want. Gmail API at minimum, plus Drive, Calendar, Sheets, Docs, Tasks if the workspace will use them.
3. **OAuth consent screen**: User type External. Fill the app name and support email. Add the scopes for the APIs above.
4. **Credentials, Create credentials, OAuth client ID, Desktop app**. Download the JSON.
5. Save it as `~/.config/gws/client_secret.json`. The `client_secret` value inside starts with `GOCSPX-`. Treat that file like a password.

Because all mailboxes share one client, any consent screen change (publishing status, scopes) applies to all of them at once.

## The 7-day trap, read this one

A fresh consent screen sits in **Testing** mode. In Testing mode, Google expires the refresh tokens of external test users after **7 days**.

The symptom is unmistakable: everything works for a week, then every Google command fails at once, a re-login fixes it, and seven days later it happens again.

The fix is one click. On the OAuth consent screen (Audience), **publish the app** so its status is "In production". Leaving it unverified is fine for someone using their own accounts: the only costs are the "Google hasn't verified this app" warning during the rare interactive login, and a 100-user cap that personal use never reaches. **Verification is not required.**

One caveat: a refresh token minted while the project was still in Testing can keep the old 7-day behavior. If an account still dies weekly after publishing, do one interactive login per account while in production to mint a durable token.

## How the credentials are stored

- The long-lived **refresh token** plus client id and secret are encrypted at `<config dir>/credentials.enc`, with the encryption key held in the operating system keychain.
- The short-lived **access token** and its expiry live in `<config dir>/token_cache.json`, also encrypted.
- gws renews the access token from the refresh token by itself, with no browser, on any call that needs it.

Consequence worth knowing: the encryption key lives in that machine's keychain, so credentials do not travel. Copying the config folder to a second computer will not work. Log in again on the other machine.

## What the login actually does

1. `gws auth login` prints a consent URL.
2. The URL's redirect target is `http://localhost:PORT`, on a random port chosen per run. gws runs a tiny one-shot web server on that port to catch the answer.
3. The browser approves, Google redirects to `http://localhost:PORT/?code=...`.
4. gws exchanges that code for tokens, writes them encrypted, and exits.

The browser must be running **on the same machine** as gws, because the redirect goes to that machine's own localhost. A browser on a phone or another computer cannot complete it.

## The identity gate

Google may interrupt a login with "Verify it's you", asking for a passkey, Touch ID, or a phone prompt. This is a security control and it is doing its job.

The human completes it. An assistant may click a plain "Continue" that summons the owner's own Touch ID dialog, but the owner provides the biometric, and nobody but the owner types the password. Best avoided entirely: publish the consent screen, mint durable refresh tokens, and interactive logins become a once-a-year event.

## Scopes worth granting

`gmail.modify`, `drive`, `calendar`, `spreadsheets`, `documents`, `tasks`, plus `userinfo.email`, `userinfo.profile`, and `openid`. Grant only what the workspace will actually use. Adding a scope later means one more interactive login per mailbox.
