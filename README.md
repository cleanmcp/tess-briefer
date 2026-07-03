# tess-briefer

A **tess** add-on that folds two local tools into the `tess` command:

- `tess email` — send email from the terminal (plain, `--rich` branded HTML, templates). Wraps [quickmail](../quickmail).
- `tess meeting-briefer <cmd>` — pre-meeting briefing + lead automation (morning call-prep emails). Wraps [meeting-briefer](../Demos/meeting-briefer).

It's **wrap-don't-rewrite**: two thin bash handlers shell out to the existing Node tools. Nothing about those tools changes; their configs and credentials stay where they are.

## How it plugs into tess

tess dispatches unknown words through a generic **plugin-fallback**: any executable named `_tess-<name>` on your `PATH` becomes `tess <name>`. This add-on installs `_tess-email` and `_tess-meeting-briefer` into `~/.local/bin` and (idempotently) adds that one-line fallback to tess's dispatcher. After that, add-ons are pure drop-ins — no more core edits.

## Install

```bash
git clone <this-repo> ~/Developer/tess-briefer
cd ~/Developer/tess-briefer
./install.sh          # symlinks handlers, scaffolds config, patches tess, npm installs deps
```

Requires tess already installed (its `install.sh`, so `~/.local/bin/tess` exists) and `~/.local/bin` on `PATH`.

## Config

`~/.config/tess/briefer.config` (created on install) only records where the two tool repos live:

```sh
TESS_QUICKMAIL_DIR="$HOME/Developer/quickmail"
TESS_BRIEFER_DIR="$HOME/Developer/Demos/meeting-briefer"
# BRIEFER_HOUR=7
```

Secrets are untouched and stay in each tool: `~/.config/quickmail.json` (SMTP app password) and `meeting-briefer/config/*.json`.

## Usage

```
tess email you@x.com "Subject" "Body"                 plain
tess email --rich you@x.com "Hi" "**bold** + [Book](https://x){button}"   branded HTML
tess email --template follow-up --set name=Jordan ... you@x.com "Re"      template
tess email --preview --rich you@x.com "Hi" "..."      preview in browser, no send
tess mail ...                                          alias

tess meeting-briefer status        health view
tess meeting-briefer brief "Jordan"   brief one upcoming meeting, email it
tess meeting-briefer dry-run       full pipeline, no writes/email
tess meeting-briefer run           run the morning pipeline now (paid)
tess meeting-briefer oauth|verify|doctor|install|uninstall|logs
tess mb ...                        alias
```

## Uninstall

```bash
rm -f ~/.local/bin/_tess-email ~/.local/bin/_tess-meeting-briefer ~/.local/bin/_tess-mail ~/.local/bin/_tess-mb
```

(The plugin-fallback line in tess is harmless to leave; remove it from `~/.local/bin/tess` if you want.)
