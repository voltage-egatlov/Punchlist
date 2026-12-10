# Punchlist

A to-do list that lives in your Mac's menu bar and is just one Markdown file:
`~/Punchlist/tasks.md`. You can tick things off in the app, edit the file by hand, or let
Claude add and finish tasks for you while it works. All three stay in sync. The app rereads
the file every second or two.

It's built for the steps only *you* can do, like "click the button in App Store Connect" or
"rotate that API key". Tasks can wait on other tasks, so the app shows you what you can do right now.

## Quick start: let Claude set it up

If you use [Claude Code](https://claude.com/claude-code), clone the repo, open Claude in it,
and ask it to set things up:

```sh
git clone https://github.com/voltage-egatlov/Punchlist.git
cd Punchlist
claude
```

Then type: **"Set up Punchlist for me."** Claude follows `CLAUDE.md` in this repo. It builds
and installs the app, then adds the instructions below to your global Claude settings, so
every Claude session from then on keeps your list up to date. To do it by hand instead,
read on.

## Install

You need macOS 14 or later and Apple's command line tools (run `xcode-select --install` once
if you've never installed them).

```sh
git clone https://github.com/voltage-egatlov/Punchlist.git
cd Punchlist
./scripts/build-app.sh
```

That builds `Punchlist.app`, copies it to `~/Applications`, and starts it. A checklist icon
appears in the menu bar. The number next to it is how many tasks you can do right now.

To have it start when you log in, open it and tick **Open at login** at the bottom.

## Use it

- **Open it:** click the icon, or press **⌃⌥P** (Control-Option-P) from any app.
- **Add a task:** type in the box at the top and press Return. It goes into the project shown
  next to "Goes to". Start with a prefix to pick a project, like `TT: Upload the build`.
  A new prefix makes a new project.
- **Finish a task:** click its circle. Tick **Show done** to see finished tasks again.
- **Edit by hand:** click **File** to open `tasks.md` in your text editor.

Inside each project, the first task you can do right now gets a **NEXT** tag. Blocked tasks
are faded and say why they're blocked.

## The file

```markdown
## TT · Talk & Tour
- [ ] TT-1 Make the privacy page public
- [ ] TT-2 Submit for review | after: TT-1
    Notes go on indented lines under a task.
- [ ] TT-3 Answer Apple's email | waiting: Apple
- [x] TT-4 Write the description
```

- `## TT · Name` starts a project. `TT` is its prefix: letters and numbers, up to 8 characters.
- `- [ ]` is an open task and `- [x]` is a finished one. Each task gets an ID like `TT-1`.
- The order in the file is the order you should do things in.
- `| after: TT-1, TT-2` means the task waits until those tasks are done.
- `| waiting: reason` means the task waits on something outside the list. It stays
  blocked until you delete that part.
- The app keeps any other text in the file exactly as you wrote it, like comments and blank lines.

From the add box you can type tags too: `TT: Submit for review | after: TT-1`.

## Use it with Claude

Claude Code can read and write `~/Punchlist/tasks.md` like any other file. It only does that
if you tell it to, though. Paste this into your **global** Claude instructions file,
`~/.claude/CLAUDE.md` (create it if it doesn't exist). Then every Claude Code session in every
project knows about your list:

```markdown
## Punchlist (my to-do list)

My personal to-dos live in `~/Punchlist/tasks.md`, shown by the Punchlist menu bar app,
which reloads the file when it changes.

- When your work leaves a step that only I can do (a dashboard click, an approval, a
  payment, a test on my phone), add it as a task. Don't just mention it in chat.
- Put it under the project's `## PREFIX · Name` section, making the section if it's new.
  Use the next free number (`- [ ] PREFIX-N Title`), add it after that project's last task,
  and add `| after: ID` or `| waiting: reason` if it's blocked.
- Put exact steps (URLs, commands, values) on indented lines under the task.
- When you finish a task on the list yourself, change its `- [ ]` to `- [x]`.
- Don't reorder, rename, or delete my tasks unless I ask.
```

After that you can also just ask, for example:

- "Add the steps I still need to do to ship this to my punchlist."
- "What's next on my punchlist for TT?"
- "I finished TT-4 and TT-5, tick them off."
- "Make a project `WEB · Website` with the launch checklist."

A pasted snippet only affects sessions that start after you save it. A session that's already
open won't see it until you restart it.

## Change things

- **A different file:** change `PunchStore.defaultURL` in `Sources/Punchlist/PunchStore.swift`.
- **A different shortcut:** change the `HotKey(...)` line in `Sources/Punchlist/main.swift`.
- After any change, run `./scripts/build-app.sh` again. It rebuilds the app and restarts it.
- Run the tests with `swift test`.

## Uninstall

Click **Quit** in the app, untick **Open at login** first if you ticked it, then delete
`~/Applications/Punchlist.app`. Your tasks stay in `~/Punchlist/tasks.md`.
