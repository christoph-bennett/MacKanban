# 04: Option to keep the menu bar icon uncolored

**What to build:** Spec 0004, stories 27–31. Settings > General gets a row after Dock: "Menu bar:" with a checkbox "Color the menu bar icon by Urgency" and the note "When off, the icon keeps the menu bar's color. It still fills when Capacity is used up." On by default, so the icon behaves as today until it's switched off. Switched off, the menu bar icon is always the plain template icon in the menu bar's own color (light and dark), whatever the Urgency of the Open Cards; the filled variant still shows when Capacity is used up. The icon changes at once in both directions, without waiting for the minute timer. The choice survives relaunching; a sample store has its own, as with the Dock choice.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] General shows Cards, Startup, Dock, then "Menu bar:" with the checkbox and its note, in MacKanban's Settings spacing
- [x] Off: with Cards of every age (SampleBoard), the icon shows no tint, and it changes at once when the checkbox is switched
- [x] Off: the filled variant still shows when Capacity is used up (SampleBoard `--blocked`)
- [x] On again: the Urgency tint is back at once
- [x] The choice survives relaunching; a sample store's setting doesn't change the real one
- [x] Screenshots of General in light and dark; checked on a sample store; Christoph checks by hand

**Notes from implementing:**
- No unit test: the tests cover KanbanCore, and this change is AppKit only (the Board, its rules and the store are untouched). Checked on sample stores instead, with the checkbox clicked through System Events and the status item captured within half a second of each click, so the minute timer can't be what changed it. Pixel counts of the 24 × 24 pt capture (saturated vs. dark pixels, light menu bar): on 268 / 0, off 0 / 208, on again 268 / 0; after relaunching with it off 0 / 208; `--blocked` off 0 / 538 (the filled symbol, untinted), on 542 / 0. The sample defaults got the key; the real defaults have none, so they use the registered default (on).
- Screenshots of General in light and dark taken on a sample store; the new row sits after Dock with the same 16 pt and 4 pt spacing. The system appearance was switched for them and set back afterwards.
- The status item gets the setting through its initializer, so the first icon at launch already has the right color.
- Review (medium): spec 0004's Implementation and Testing Decisions now cover the setting; the off-guard moved out of the Urgency switch into an `if` expression; the unused `capacity` constant in the icon code removed. Kept: the property name `colorsByUrgency` on the status item (it says what it does there; the defaults key names the setting), and the one-key-per-Boolean settings wiring, as for the Dock and age settings.
- Checked by hand by Christoph on 2026-12-04.
