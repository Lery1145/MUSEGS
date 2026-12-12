<p align="center">
  <img src="docs/logo.svg" alt="MUSEGS logo" width="180">
</p>

<h1 align="center">MUSEGS</h1>

**A multi-account Muse client for Android — several Muse accounts in one APK, working together in groups, wrapped in an animated sakura-night theme.**

MUSEGS lets you sign in with multiple Muse accounts (Gmail only, inside the app), broadcast a prompt to all of them, and let them collaborate sequentially: one account drafts, the next reviews and continues, and a final stage summarizes. It also includes a gramophone music player for your local files, a usage monitor, and a built-in OpenVPN client with country detection.

Bottom navigation: **Accounts | Muse Talk | Musik | Monitor | VPN** — with the gramophone player in the center.

## Preview

| Accounts | Muse Talk | Musik | Monitor | VPN |
| :---: | :---: | :---: | :---: | :---: |
| ![Accounts screen](docs/preview/akun.svg) | ![Muse Talk screen](docs/preview/muse-talk.svg) | ![Musik screen](docs/preview/musik.svg) | ![Monitor screen](docs/preview/monitor.svg) | ![VPN screen](docs/preview/vpn.svg) |
| Accounts & Broadcast | Groups & sequential review | Local gramophone player | Sessions, tokens, RAM | OpenVPN & countries |

*Screen previews in the dark sakura-night theme: translucent dark cards and navigation over an animated night background (stars, crescent moon, meteors, snow-capped Mount Fuji, a lake, a dense sakura hill, and falling petals).*

## Download

**[Download the latest APK (debug-latest, ARM64)](https://github.com/Lery1145/MUSEGS/releases/download/debug-latest/musegs-android-arm64-debug.apk)**

- Package ID: `id.lery1145.musegs`
- Architecture: Android ARM64
- The app starts empty: 0 connected accounts and no example chat, until you add your own account.

### Install

1. Download the APK from the link above on your Android phone.
2. Open the downloaded file and allow installation from this source if Android asks.
3. Open MUSEGS, go to **Accounts**, and add your own Muse account.
4. Sign in with Gmail in the in-app WebView (see below). Repeat for each account you want to connect.

## Features

### Accounts

- **Gmail-only login inside the APK.** Each account signs in through a native WebView inside the app — you are never thrown out to Chrome, and there are no typed-name invitations or fake/local-only accounts. Every account keeps its own isolated session.
- **Multiple accounts side by side.** Add as many Muse accounts as you need; each one is a real, separately signed-in account.
- **Broadcast.** Send one message/prompt to all connected accounts at once, instead of typing it into every account manually.
- **Message templates.** Save reusable prompts and send them quickly.
- **Settings.** Language, font size, auto-approve, direct protocol, proxy pool, notifications/sound, and sync interval all stay adjustable.
- **Prompt Shortcuts** (Settings → Prompt Shortcuts): add, edit, and delete prompt templates, then insert one in chat by typing `/`.

### Muse Talk (groups & collaboration)

- **Group channel** where your connected Muse accounts act like members of one group.
- **Sequential review mode ("Tinjauan")** for real hand-off work, not just chatting back and forth:
  1. Muse A produces the first draft.
  2. Muse B receives the **full forwarded draft** and checks, fixes, or continues it.
  3. A final stage summarizes the result.
- **Estafet A2A relay.** When a reply mentions `@MuseB`, a snippet is forwarded to that account, up to a maximum of 3 hops. Use this for quick relays; use sequential review when the next account needs the complete work.
- **Content stock, activity statistics, polling, and a skill list** with skill transfer between accounts.
- **Per-account usage limits.** Group work consumes each participating account's own limit: while Muse A works, A's limit is used; when Muse B continues, B's limit is used. Group members do not share a workspace or files — an account only sees the text the app forwards to it.

### Musik (gramophone player)

- **Gramophone in the center of the bottom navigation**, with a spinning vinyl disc while playing, play/pause, next/previous, and a progress bar.
- **Local phone files only.** Pick songs from your own device storage; there is no streaming, no YouTube/Audius/radio, and no unofficial full-song sources.
- **Animated sakura-night background**: dense sakura tree on a hill with petals falling in the wind, a lake and Mount Fuji behind it, falling meteors, and a star-filled night sky. Music plays while you use the app.

### Monitor

- **Session summary** and a **7-day activity chart**.
- **Auto Approve** rules per category, so routine approvals can be handled automatically.
- Separate views for **Sessions & Memory**, **Tokens**, and **Responses** — usage is shown per view, not merged into one panel.

### VPN (OpenVPN + country detection)

- **Built-in OpenVPN client.** Import an `.ovpn` file from **any server or provider** — it is not locked to Japan or VPNGate. The app reads the server, port, protocol, cipher, and auth settings from the file itself.
- **Username/password fields** appear when a config requests authentication. Imported VPNGate configs are filled in automatically with the standard shared VPNGate login inside the app, so the fields may stay empty for VPNGate; other providers use the manual fields.
- **Specific error messages** that distinguish a dead/unresponsive server, rejected authentication, and a rejected config — plus a **"Try built-in example 1"** button that selects and connects a fresh built-in example profile.
- **Country detection.** The VPN page shows your current public IP, the **country of your current IP**, and the **country of the selected server** (flag + name + code). After connecting, the IP and country update so you can see where you moved to; after disconnecting, they return. If a lookup fails, it says the country is unknown rather than guessing. IP and country are checked automatically when the VPN page opens and after connect/disconnect.
- **Manual proxy per account** is also available for accounts that need one.

## What's proven, and what needs your accounts

Emulator-tested and proven before release:

- The app opens without crashing; all main screens (Accounts, Muse Talk, Musik, Monitor, VPN, Settings/Prompt Shortcuts) render in the dark sakura-night theme with a clearly readable bottom navigation.
- OpenVPN actually connects: the public IP changed to the VPN server's IP after connecting and returned to the original IP after disconnecting, with IP country and server country displayed.
- Importing an `.ovpn` config from another server parses its server/port/protocol/cipher, shows username/password fields when required, and an imported VPNGate config with empty fields is not rejected (automatic login), while a dead server reports a specific "server not responding" error.
- Musik plays local files only, with the gramophone controls and sakura background.

Needs your own real accounts on your phone (cannot be proven in an emulator):

- Real Gmail login for each Muse account.
- Broadcast between real accounts.
- Group and sequential-review work between real Gmail accounts.

## Notes & privacy

- The built-in example VPN server is a public VPNGate server: it may fill up or die at any time. If it fails, tap **"Try built-in example 1"** or import an `.ovpn` file from another server/provider.
- Your accounts are your own: MUSEGS does not create accounts for you, and group work uses each account's own usage limit.
- Music is local-only: songs come from files on your phone, nothing is streamed.
- Country lookup uses a public IP-geolocation service for your public IP and the selected server's IP; if it fails, the country is shown as unknown.

## Troubleshooting (VPN)

| Symptom | Likely cause | What to do |
| --- | --- | --- |
| "Server not responding / dead or full" | The selected server is offline or full (common for old VPNGate configs) | Tap **"Try built-in example 1"**, or import a fresh `.ovpn` from another server |
| "Authentication rejected" | Wrong username/password for that provider | Fill in the username/password fields for that config (VPNGate configs are filled automatically) |
| "Config rejected" | The `.ovpn` file is invalid or uses unsupported options | Re-download the `.ovpn` from your provider and import it again |
| Country shows "unknown" | The geolocation lookup failed | Check your connection and tap the IP check again; the VPN itself may still work |
| IP did not change after connecting | The tunnel did not come up | Read the specific error, then try another profile/server |

## Tech stack

- **Tauri 2 + Rust + TypeScript**, built for Android ARM64 (`id.lery1145.musegs`).
- Based on the MAAM / multi-agent account manager codebase (see Credits).
- Releases are built and emulator-tested in GitHub Actions; the `debug-latest` APK is published from the tested commit.

## Build from source

```bash
npm install
npm run tauri android build   # requires the Android SDK/NDK and Rust Android targets
```

See `.github/workflows/` for the exact CI build and emulator-test setup used for releases.

## Credits & license

MUSEGS is a maintained fork of [`ldjx7/multi-agent-account-manager`](https://github.com/ldjx7/multi-agent-account-manager) (Apache-2.0), via the [MAAM](https://github.com/aryarifki/MAAM) project. The interface layout (Accounts / Muse Talk / Musik / Monitor / VPN) was inspired by the Musenatix app's appearance; no Musenatix source code was used.

Licensed under the Apache License 2.0 — see [LICENSE](LICENSE).
