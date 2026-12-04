# 26: Return and Tab in Notes work again

**What to build:** Bug fix, reported by Christoph on 2026-12-04: the Notes field's own keys no longer work with real key presses. Return in Notes should save the Card (ticket 14), and Tab should move on to the next control (tickets 06 and 13), in every place the Card sheet appears: New Card on an open Board, New Card after a Triage decision (Start, Discard or Keep), and Edit.

Reproduced on 2026-12-04 on a sample store with System Events keystrokes:
- New Card after Triage → Keep: Return in Notes types a new line; the sheet stays open.
- Edit: Return in Notes does nothing (no save, no new line). Return in the Title still saves.
- Christoph: Tab in Notes types a tab character instead of moving to Cancel (keyboard navigation is on).
- New Card on an open Board: not reproduced (the sample Board always ends in Triage).

Tickets 13 and 14 were checked with key events sent from inside the app straight to the window, which is not the route a real key press takes. Find the real cause first, then check with real key events (System Events / cliclick on a sample store), not in-process synthesized ones.

HIG (Buttons): "Make the most likely choice primary. When it responds to Return, people confirm quickly; in a sheet, editable view or alert, Return can also close the view." The HIG has no rule on Return in a multi-line text view, so ⇧Return / ⌥Return for a new line stays as decided in ticket 14.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] In all three sheet paths, Return and keypad Enter in Notes add or save the Card and close the sheet
- [x] With an empty Title, Return in Notes does nothing and the sheet stays open, in all three
- [x] ⇧Return, ⌥Return and ⇧⌥Return in Notes insert a new line, in all three
- [x] Tab in Notes moves to the next control and Shift-Tab back to the Title, in all three; with keyboard navigation on the order is Title → Notes → Cancel → Save (when enabled) → Title, with it off Title ↔ Notes; ⌥Tab still types a tab
- [ ] Return in the Title still saves; Return in a read-only Done or Discarded Card's sheet still closes it (Title and Done: yes; Discarded: no, an older bug, see Notes)
- [x] Every criterion above checked with real key events on a sample store; the Notes say why the earlier checks missed this
- [x] Tickets 13 and 14 have a dated note pointing here

**Notes from implementing (2026-12-04):**
- Cause, Return: a real Return press reaches the focused Notes field as a key press (`keyDown`, then `insertNewline:`); the window never offers it to the default button or to the field's `performKeyEquivalent` first. Ticket 14 hooked `performKeyEquivalent` on the opposite assumption ("the default button takes Return as a key equivalent before the text view's key bindings see it"), which was wrong for real presses. Its checks called the window's key equivalents directly, so they ran a route a real key press never takes. In Edit, Return then did nothing; after Triage it typed a new line. The Return handling now sits in the field's `keyDown`, before the key bindings, with the same rules (input-method composing, key repeat, ⇧/⌥ for a new line). Don't move it back to `performKeyEquivalent`.
- Cause, Tab: in sheets that open with the title-and-notes step (New Card on an open Board, Edit), the window's Tab order gave Notes no next view, so Tab in Notes went nowhere. After Triage it worked, because the New Card sheet recalculates the order when it swaps steps (ticket 13). The Card sheet now recalculates it when it appears. Ticket 13's checks covered Title → Notes and Shift-Tab, which were fine.
- Checked with real key events (System Events keystrokes, cliclick double-clicks) on a sample store, in New Card on an open Board, New Card after Triage → Keep, and Edit: every criterion above, including keypad Enter, ⌥Tab, the Tab order with keyboard navigation on and, after switching it off for one run, Title ↔ Notes. Return in the Title of a new sheet saves; Return in a Done Card's sheet (from the Board and from the Archive) closes it.
- ⌃Return in Notes opens the field's context menu (standard macOS); the next Return closes that menu. Unchanged by this ticket.
- Not met: Return in a Discarded Card's sheet (from the Archive) doesn't close it. Focus starts on the selectable title text, which takes the Return. A build of the previous commit without this change does the same, so it's older than this ticket and not caused by it.
- Code review: comment in `viewDidAppear` made precise. Skipped: the title is focused and the order recalculated both by the Card sheet and by the New Card sheet's step swap after Triage (harmless, as already accepted in ticket 14); the Return/Enter key codes repeated in three files (older, outside this ticket).
