# shortsblock

`shortsblock` is a private macOS tool for blocking YouTube Shorts.

It uses:

- a local `mitmdump` proxy to detect Shorts requests
- a root `launchd` daemon to keep the proxy and system settings in place
- a dedicated PF anchor to prevent simple proxy bypasses

## Project layout

- `Sources/ShortsBlockCLI`: user-facing CLI
- `Sources/ShortsBlockDaemon`: root daemon
- `Sources/ShortsBlockCore`: shared install, PF, proxy, and state logic
- `Support/shortsblock_addon.py`: mitmproxy request filter
- `Scripts/install.sh`: build and install locally

## Install

```bash
./Scripts/install.sh
```

## Usage

```bash
sudo /usr/local/bin/shortsblock start --minutes 90
sudo /usr/local/bin/shortsblock start --hours 6
sudo /usr/local/bin/shortsblock start --days 30
sudo /usr/local/bin/shortsblock start --until 2026-09-16
/usr/local/bin/shortsblock status
```
