# writingTracker

A personal Mac app that records time and words while Josh writes in apps he already uses. Read PLAN.md before starting any work: it has the decisions, build order and open questions.

## How we work
- Claude writes most of the code. Josh is learning Swift and wants to understand it.
- Work on one step of PLAN.md at a time, in small pieces that build and run.
- Before a piece, say in plain words what it will do. After it, say what changed and how to try it.
- PLAN.md lists pieces set aside for Josh to write. Do not write those. Leave a clearly marked stub that compiles, explain what it should do, and review his version when he asks.
- Josh does his own git commits and pushes. Do not commit or push. Say when it is a good point to commit and suggest a message.
- If something in PLAN.md turns out to be wrong or hard, say so and offer options.

## Rules for the app
- Never edit, move or delete the user's writing files. Only read them.
- All data stays on this Mac. No analytics and no network access before Step 5 (Google Docs).
- Keeping versions of the text is optional and off by default. With it off, delete temporary snapshots when a session ends.
- Keep the App Sandbox on. Ask before adding any permission, and explain why it is needed.
- Test only with copies, never with original scripts or notes. Keep test files out of this repository.

## Technical notes
- Swift and SwiftUI, Mac only. The Xcode template also lists iPhone, iPad and Vision; remove those platforms in Step 1.
- The template already limits user-chosen files to read-only. Keep it that way as long as possible.
- Prefer Apple's own frameworks. Ask before adding a package.
- Put calculations (word counts, comparisons, idle rules) in plain functions separate from the views, with tests.
- Build after every change and fix errors before calling a piece done.

## Look
Dark blue background (#1C2938), light text (#EEF2F6), prose in blue (#4F9FD6), scripts in amber (#C98A2B), gold accent (#F0C987). System font for the interface; a typewriter face for project titles and the main time.
