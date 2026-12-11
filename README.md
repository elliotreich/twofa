# TwoFA

A native macOS daemon that watches for incoming SMS 2FA codes and automatically copies them to your clipboard with a subtle notification. Built as an Apple Silicon replacement for [2FHey](https://github.com/structure/2FHey), which stopped working after Rosetta 2 was deprecated.

## What It Does

- Monitors `~/Library/Messages/chat.db` for incoming SMS messages
- Detects 2FA/verification codes using keyword + pattern matching
- Copies the code to your clipboard automatically
- Shows a bottom-left popup notification with the code and sender
- Restores your previous clipboard content after 15 seconds (if unchanged)
- Ignores messages older than 3 minutes to avoid replaying stale codes on wake/reboot

## Requirements

- macOS 13+ (Ventura or later)
- Apple Silicon (ARM64) — no Rosetta needed
- Xcode 16+ or Swift 6+ (for `swift build`)
- Full Disk Access permission for `~/Library/Messages/chat.db`

## Download

Download **TwoFA-…-macOS.zip** from [Releases](https://github.com/elliotreich/twofa/releases). This build supports Apple silicon and macOS 13 or later.

1. Unzip the archive and drag **TwoFA.app** into **Applications**.
2. Open TwoFA. In the warning, click **Done**, then go to System Settings → Privacy & Security and click **Open Anyway**.
3. Grant TwoFA Full Disk Access as described below, then reopen the app.

The release is signed with an Apple Development certificate. macOS may block its first launch, and updates require approval again through **Open Anyway**.

## Build & Run

```bash
# Clone
git clone https://github.com/elliotreich/twofa.git
cd twofa

# Build (SwiftPM — preferred)
swift build -c release
.build/release/twofa

# Or run directly (requires Full Disk Access)
swift run twofa

# Single-file alternative (no Package.swift needed)
swiftc -O -framework AppKit -framework SQLite3 -o twofa main.swift
./twofa
```

## App icon

The macOS app icon is tracked at `Resources/AppIcon.icns`. SwiftPM builds the
daemon executable; app packaging should copy this asset to
`TwoFA.app/Contents/Resources/AppIcon.icns` and set `CFBundleIconFile` to
`AppIcon`.

### Full Disk Access

The app needs Full Disk Access to read `~/Library/Messages/chat.db`:

1. Open System Settings → Privacy & Security → Full Disk Access.
2. Click **+**, select `/Applications/TwoFA.app`, and enable it.
3. Quit and reopen TwoFA.

macOS grants this permission to the app's signed identity and path. After installing a rebuilt or re-signed TwoFA.app, remove the old app from Full Disk Access and add the new build again if it can no longer read Messages.

### Launch at login

After moving the app into Applications, run this bundled installer in Terminal:

```bash
/Applications/TwoFA.app/Contents/Resources/install-launch-agent.sh
```

This installs a per-user LaunchAgent. The script prints the command to disable it.

## How It Works

### Message Database Polling

The daemon polls the Messages SQLite database every 2 seconds, tracking the last seen `ROWID` to avoid reprocessing. On first run with no saved state, it starts from the newest message (no history replay).

### Attributed Body Decoding

Modern macOS stores SMS bodies in a binary `attributedBody` column (NSKeyedArchiver "streamtyped" format) rather than the plain `text` column. TwoFA decodes this format to extract the message text.

### 2FA Detection

Two-stage detection:
1. **Keyword match** — looks for terms like "code", "verification", "OTP", "passcode", "2FA", "login", "sign in", "authenticate" (multilingual)
2. **Code pattern** — extracts 4-8 digit codes or `XXX-XXX` patterns
3. **Exclusion filter** — ignores codes preceded by "ending in", "account", "card", "invoice", "order", "$", "#" (these are account numbers, not 2FA codes)

### Clipboard Management

- Saves your current clipboard before overwriting
- Restores it after 15 seconds *only if* the clipboard still contains the 2FA code
- Prevents clobbering something you intentionally copied after the code arrived

## Configuration (Environment Variables)

| Variable | Default | Description |
|----------|---------|-------------|
| `TWOFA_DB` | `~/Library/Messages/chat.db` | Override database path (useful for testing) |

## Command Line Flags

| Flag | Description |
|------|-------------|
| `--parse-hex <file>` | Validate a hex-dumped `attributedBody` blob and report whether an OTP was detected (without printing sensitive contents) |
| `--test-popup` | Show the popup once with a test code and exit after 6s |

## Tests

The `--self-test` command runs nine permission-free SMS/OTP parser regression cases (successful extraction and false-positive rejection). GitHub Actions runs these tests and a release build on every push and pull request. For additional manual checks, use synthetic `chat.db` files:

```bash
# Automated parser regression checks
swift run twofa --self-test

# Test attributedBody decoding from a hex dump
swift run twofa --parse-hex /path/to/blob.hex

# Test popup without needing an SMS
swift run twofa --test-popup

# Point at a synthetic DB (no FDA needed)
TWOFA_DB=/tmp/test.db swift run twofa
```

The parser regression suite is currently implemented as a self-test rather than an XCTest target. Broader database integration, clipboard timing, and popup behavior still require manual validation.

## Maintenance

- **State file:** `~/.cache/twofa-state.json` stores last-seen `ROWID`. Delete it to re-process from newest.
- **Launch at login:** run `scripts/install-launch-agent.sh` after placing TwoFA.app in Applications.
- **Updates:** `git pull && swift build -c release` — no migrations.
- **Debugging:** logs go to stdout with ISO timestamps; DB errors are rate-limited to once per 5 min. OTP values, sender identifiers, and message contents are never printed to logs or `--parse-hex` output. The user-facing popup and clipboard still deliberately show or hold the OTP briefly; clipboard history managers may retain it.

## Design Decisions

- **Accessory app** — runs as `NSApplicationActivationPolicy.accessory` (no Dock icon, no menubar)
- **No dependencies** — pure Swift + SQLite3, ~350 lines
- **Stateless polling** — opens DB fresh each poll (avoids "database disk image is malformed" errors from long-held connections)
- **Rate-limited error logging** — identical DB errors logged at most once per 5 minutes

## License

MIT License — see [LICENSE](LICENSE).

## Acknowledgments

Inspired by [2FHey](https://github.com/structure/2FHey) by Structure. TwoFA is a clean-room rewrite for Apple Silicon with modern macOS API support.
