# Design critique and polish pass (Dec 20, 2026)

Method: design review only. Flutter web renders to a canvas, so Impeccable's
DOM detector has nothing to read; the review was done from the source plus
mock-mode screenshots at 390×844 (dark and light) and 1280×800 (desktop).

Mode: **Operate** (students checking what's next, what's due, what changed).
The existing system (one blue accent, 4px radius ceiling, 400/600 weights,
8px spacing scale, flat fills) is coherent and was kept as is. This was a
refinement pass, not a redesign.

## Heuristic scores (before)

| # | Heuristic | Score | Key issue |
|---|-----------|-------|-----------|
| 1 | Visibility of system status | 3 | Now card and grade deltas are strong; "68°" weather was hardcoded, so status was invented |
| 2 | Match with the real world | 3 | School language throughout; sign-in showed a developer command ("flutterfire configure") |
| 3 | User control and freedom | 3 | Pull to refresh, filters, undoable membership |
| 4 | Consistency and standards | 2 | Canvas rows drew a checkbox that can't be ticked; extended buttons were pill-shaped against the 4px rule; ✓ glyph used as an icon |
| 5 | Error prevention | 3 | Canvas done state read-only by design (good), just mis-signalled |
| 6 | Recognition over recall | 2 | Quick actions truncated to "My sc…" and "Photo …" |
| 7 | Flexibility and efficiency | 3 | Configurable modules and shortcuts; but defaults duplicated the tab bar |
| 8 | Aesthetic and minimalist design | 2 | "No school" said three times above the fold; a boxed "Canvas" tag on every row; "Overdue" twice per overdue row |
| 9 | Error recovery | 3 | Inline error and empty states on every module |
| 10 | Help and documentation | 3 | Connections screen explains itself; clubs showed how-to copy as a section subtitle |
| **Total** | | **27/40** | Acceptable, close to Good |

## What's working

- The Now card is the right hero: one glance gives class, room, minutes left, and what's next.
- Grade cards show change (+3%) without a GPA, which matches the stress-reduction goal.
- Every module has loading, empty, and error states. Light and dark both pass contrast.

## Priority issues and what changed

1. **[P1] Read-only checkboxes.** Canvas assignments showed an empty checkbox that did nothing on tap.
   Now read-only rows show a small dot (to do) or a green check (done). Tickable ManageBac rows keep the real checkbox.
2. **[P1] Truncated shortcut labels.** "My sc…" / "Photo …". Labels now wrap to two lines and never ellipsize at default sizes.
   Defaults changed to Clubs, Photo Drop, Utah View, Setlists: the places the phone tab bar hides behind "More".
   Schedule and Grades were already in the tab bar, and "Lunch" was a "coming soon" dead end. Students who already saved their own shortcuts keep them.
3. **[P1] Invented weather.** The header always said "68°" (it was a placeholder with no data source). Removed until a real weather source is wired in.
4. **[P2] Repetition on Home.** "No school" appeared in the header pill, the Now card label, and the empty schedule. The Now card's duplicate label is gone; the pill now sits next to the date instead of drifting to the far edge on desktop.
5. **[P2] Row noise in Due soon.** The boxed "Canvas" tag on every row became plain metadata ("AP Calculus BC · Canvas"). Overdue rows say *when* ("Due yesterday") instead of repeating "Overdue" under an "Overdue" heading. Group headings are sentence case.

Smaller fixes: sign-in demo note reads "Demo mode: any sign-in opens the app with sample data." (no terminal command); the clubs how-to subtitle is gone and the buttons say what they do ("Design banner in Canva", "Import banner"); the "Interested ✓" glyph is a real check icon; extended floating buttons (New setlist, Photo Drop upload) follow the 4px radius.

## Follow-up fixes (same PR)

- Setlists: the three equal number boxes (2 / 2 / 13) became one line, "2 performances so far · 13 songs in your repertoire". The upcoming count was already on the tab.
- Desktop Home is capped at 880px wide, so due times sit next to their titles.
- Club cards only show a banner once there is a picture; a missing or broken banner no longer leaves an empty grey block.
- Club meeting info and member count no longer run together ("Lower field19 members").
