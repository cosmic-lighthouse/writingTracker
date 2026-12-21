# Writing tracker: version 1 plan

Written Dec 20, 2026. Mockups: https://claude.ai/artifact/BFi3y7okx36gdTtJn6EmNg

## What it is
A Mac app that records time and words while you write prose or scripts in the apps you already use. It is for personal use first; releasing it is optional. Claude does most of the coding.

## Decided
- Track chosen writing apps automatically, and pause after an adjustable idle time.
- Count words added and words cut separately, by comparing snapshots of the document.
- Script apps: Beat, Slugline, Final Draft, Fade In.
- Prose apps: Obsidian, iA Writer, Microsoft Word, Google Docs.
- Version control is optional, because it keeps the writing itself.
- Claude sets aside small pieces in each step for the user to write himself while learning Swift, then reviews them instead of writing them.

## Proposed by Claude (change anything)
- Mac only at first. Built with SwiftUI in Xcode. All data stays on the Mac.
- You add a writing project by choosing its file or folder. The app watches only what you add.
- The app only ever reads your writing files. It never edits them.
- A snapshot is compared each time the file saves, so words written and then deleted between saves are mostly caught.
- "Keep versions" is off by default, with a choice for each session.
- With versions off, the temporary snapshots are deleted when the session ends.
- Switching versions off later asks whether to keep or delete existing ones.
- Restoring a version makes a copy. It never overwrites the current file.
- Idle pause starts at 3 minutes, adjustable from 1 to 15.

## Build order

### Step 1: Record a session
Menu bar timer. Beat and Obsidian (iA Writer if it comes easily). Start when the app is in front, pause when idle, save time and words.

Done when: a real writing session in Beat and one in Obsidian are recorded, and the time and word counts match a check by hand.

### Step 2: Versions
Optional saving, version list, word-by-word comparison, named drafts, restore as a copy.

Done when: an older draft can be compared and restored without the original file changing.

### Step 3: Dashboard
The week as a timeline, words added and cut, prose and script filters. Scripts: pages, scenes, dialogue share, lines per character. Prose: chapter lengths, sentence length.

Done when: the numbers on screen match the recorded sessions.

### Step 4: More file types
Slugline, Final Draft, Fade In, Word.

### Step 5: Google Docs
Needs a Google sign-in and a free Google developer project.

## Pieces to set aside for learning (Claude's suggestions)
1. Step 1: words per hour, from words added and minutes.
2. Step 1: turn minutes into text such as "1 h 35 min".
3. Step 1: decide whether a session should pause, from idle time and the limit.
4. Step 2: the text for a version row, such as "24 added, 10 cut".
5. Step 3: total the sessions for one day.

## Known risks
- Word counts depend on the writing app saving the file. Unsaved work is not counted until it saves.
- The front app is easy to detect, but not always which document is open. Step 1 needs to settle how sessions are matched to projects.
- Page counts for scripts will be estimates and may differ slightly from the writing app.
- Versions sit on the same Mac as the originals, so they are not a backup.

## Not in version 1
iPhone and iPad, sync, App Store release, Bear, Agenda, grammar or style checks.

## Still open
- The app's name
- Daily or weekly goals
- Which themes to include
