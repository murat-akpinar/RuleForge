---
name: tui-snapshot
description: Run the terminal UI in a detached tmux pane at a fixed size, send keys and capture the screen as text. Use to prove a screen works before reporting a box done.
---

# TUI snapshot

A TUI needs a real terminal; a plain Bash command has none. Run it inside tmux and read the pane.

```bash
<build command>
s=<binary name>-snap
tmux kill-session -t $s 2>/dev/null   # left over from a failed run
tmux new-session -d -s $s -x ${W:-120} -y ${H:-36} "<binary> $ARGS"
sleep 2                                 # let it start and draw
tmux send-keys -t $s '?'                # optional: keys to reach the screen
sleep 1
tmux capture-pane -p -t $s              # add -e to keep colours as escape codes
tmux kill-session -t $s
```

- Capture the default size and the smallest supported one (`W=80 H=24`).
- Always kill the session, also when a step failed.
- Paste the captured text into the summary under **Verification**.
