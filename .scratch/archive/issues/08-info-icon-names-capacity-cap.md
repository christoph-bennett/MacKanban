# 08: Info icon text names Capacity's cap

**What to build:** The ⓘ beside "Counts" in the Archive's Done section explains how Done Cards give room, but not that the room has a ceiling. Its hover text gets one more sentence at the end: "The Board never has room for more than 20 Open Cards, however many you finish." The 20 is Capacity's cap (ADR 0001): it limits Capacity as a whole, not Throughput, so the sentence speaks of the Board's room, not of Cards that stop counting. Requested 2026-12-04; follow-up to ticket 07 (Info icon beside "Counts").

**Blocked by:** None (can start immediately)

**Status:** done

- [x] Hovering the ⓘ shows ticket 07's three sentences unchanged, then "The Board never has room for more than 20 Open Cards, however many you finish." word for word
- [x] The "20" comes from the same cap the Capacity rules use, not a copy, just as "14 days" comes from the Throughput window
- [x] VoiceOver's "About Counts" value includes the new sentence
- [x] Hover checked on a sample store; Christoph checks by hand

**Notes from implementing:**
- The explanation moved from the app's header cell into KanbanCore as `Capacity.countsExplanation`, next to the other user-facing texts built from Capacity (as `usageLine` in the menu texts), so a test pins the whole text word for word. The tooltip and the VoiceOver element both read it, so they can't drift apart.
- Checked on a sample store: a real mouse hover (cliclick) over the Counts header shows the new last sentence; System Events reads the full new text as the value of "About Counts". 149 tests pass, `scripts/check.sh` clean.
- Review (medium) fixes: the test got its own file like the menu texts; doc comments point to where the text now lives. Kept: the text as a static on `Capacity`, as the repo already does for `usageLine`.
- Checked by hand by Christoph on 2026-12-04 (after installing the new build; the first try ran the old one).
