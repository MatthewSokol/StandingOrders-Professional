# In-game test checklist

Every row has an outline id. **Auto validated** rows are proven by the test journal or `/sop test`.

## 1. Unit 0.1.0: crafting list, needs, marks, one-click mail

- 1.1 Install: full game restart (new addon folder); Standing Orders: Professional is enabled in the AddOn List.
- 1.2 `/sop test` on any character: 5/5 passed (auto validated: `smoke-selftest`).
- 1.3 Crafter: open Tailoring on a recipe with a craftable reagent (Mooncloth Robe), set the count box to 2, click **Crafting list**: chat says "Added 2 x ..." (auto validated: `acc-add`).
- 1.4 Crafter: `/sop` lists the entry with Felcloth (not Mooncloth) and Runecloth, minus what the crafter holds.
- 1.5 Crafter: hover Runecloth: "Crafting list: ... (n still to come)".
- 1.6 Alt (same realm and faction): hover Felcloth in the bags: "Needed by <crafter> for Mooncloth Robe: n of n"; its Blizzard bag slot has a small mailbox mark.
- 1.7 Alt with a bag addon: the tooltip line still shows.
- 1.8 Alt at a mailbox: a **Mail n to <crafter>** button beside the mail window; its tooltip lists the exact counts.
- 1.9 Alt: one click sends one letter with exactly those counts (a stack split if needed); chat says "Mailed ..." (auto validated: `acc-mail-sent`).
- 1.10 Alt: the tooltip line and mark are gone for what was covered; `/sop` shows the needs counted down.
- 1.11 Crafter: open the mailbox: the letter is in the inbox, and `/sop` doesn't count it twice.
- 1.12 Crafter: craft one robe: chat says "crafted one, 1 to go" (chat logging basic) (auto validated: `acc-crafted`).
- 1.13 With Standing Orders: Custodian: a Locked stack of a needed material isn't attached.
- 1.14 Without Mechanic, Custodian and Mail: no Lua errors anywhere above.

## 2. Unit 0.1.0, wow-mod-dev standards

- 2.1 Chat logging: `/sop log` prints the level (basic on this dev build); `/sop log off` hides "crafted one, n to go" and the mailbox's "Crafting materials ready" line, while "Added", "Mailed" and errors still show; `/sop log verbose` adds grey debug lines; `/sop debug` switches verbose on and off; `/sop log nonsense` is refused. `/sop test` includes Chat logging (auto validated: `selftest-chatlog`).
- 2.2 `/sop settings` and `/sop options` both open the settings window; Esc closes it.
- 2.3 Its Chat logging dropdown: the current level is ticked, hovering each choice says what it does, picking one applies at once (`/sop log` agrees); Verbose is offered on this dev build.
- 2.4 Unticking Tooltip lines removes the "Needed by" line; unticking Mark bag slots removes the slot marks; ticking brings them back.
- 2.5 `/sop test` includes Settings window (auto validated: `selftest-settings`).
