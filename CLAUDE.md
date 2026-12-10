# Punchlist: notes for Claude

Punchlist is a macOS menu bar to-do app (Swift Package, macOS 14+). It shows one Markdown file,
`~/Punchlist/tasks.md`, and rereads it every 1.5 seconds. The file format is described in
`README.md`. Parsing and the blocker logic are in `Sources/PunchlistCore`, which has tests.
The UI is in `Sources/Punchlist`.

## If the user asks you to set Punchlist up

Do all of these, then tell them what you did:

1. Check for the Swift toolchain with `swift --version`. If it's missing, ask the user to run
   `xcode-select --install` and wait for it to finish.
2. Run `./scripts/build-app.sh`. It builds the app, installs it to `~/Applications`, and
   starts it. The first build takes a minute or two.
3. Add the Punchlist block to the user's global `~/.claude/CLAUDE.md`. Create the file
   if it doesn't exist, add the block at the end if it does, and skip this step if a
   Punchlist section is already there. Show the user the block and say it now applies to every
   Claude Code session they start, but not to sessions that are already open.
4. Tell them how to use it: click the checklist icon or press ⌃⌥P, and tick "Open at login"
   at the bottom if they want it to start by itself.
5. Ask whether to add a first project. If yes, create `## PREFIX · Name` in
   `~/Punchlist/tasks.md` with the tasks they give you.

The block for `~/.claude/CLAUDE.md` is `claude/punchlist-rules.md`. Append it as is.

## Working on the code

- Run `swift test` after changing `PunchlistCore`.
- Run `./scripts/build-app.sh` to see a UI change. It also restarts the running app.
- `scripts/release.sh <version>` publishes a GitHub release. `install.sh` downloads the
  latest release's `Punchlist.zip`, so keep that file name.
- The popover's size is fixed in `main.swift` (`popover.contentSize`) and must match the
  `.frame` in `ContentView`. If SwiftUI sizes the popover instead, it grows upward
  after opening and the top ends up off screen.
