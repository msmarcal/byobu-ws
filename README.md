# Byobu Workspace

A self-contained script that provisions a reproducible byobu/tmux workspace
on any Ubuntu host. Copy it over SSH and run — it handles terminal
setup, keybindings, prompt cleanup, and a fixed window/pane layout.

## Quick start

```bash
scp byobu-ws.sh user@remote:~
ssh user@remote

./byobu-ws.sh            # uses default session name "msmarcal"
./byobu-ws.sh mysession  # custom session name
```

## What it does

1. **[Kitty](https://sw.kovidgoyal.net/kitty/) ❤️ terminal support** — detects `TERM=xterm-kitty` and installs
   `kitty-terminfo` automatically; falls back to `xterm-256color` otherwise.
2. **Keybindings** — sets Ctrl-a as the escape key (screen-style) and
   selects tmux as the byobu backend.
3. **Prompt cleanup** — disables the runtime timer and return-code status
   elements from the byobu prompt.
4. **Session layout** — builds a named session with five windows:

   | Window | Name    | Layout                |
   |--------|---------|-----------------------|
   | 0      | deploy  | single pane           |
   | 1      | editing | single pane           |
   | 2      | debug   | single pane           |
   | 3      | infras  | 3 even-vertical panes |
   | 4      | scratch | single pane           |

## Prerequisites

- Ubuntu (uses `apt` and `dpkg-query`)
- `byobu` installed on the remote host
- `sudo` access (only needed for `kitty-terminfo` install)

## Configuration

Pass a session name as the first argument, or omit it to use the default (`msmarcal`):

```bash
./byobu-ws.sh           # session: msmarcal
./byobu-ws.sh mysession # session: mysession
```

The script is idempotent — it tears down any existing session with the
same name before rebuilding.
