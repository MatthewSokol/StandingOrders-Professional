# Backlog

1. Standing Orders: Mail shows the crafting-materials mail buttons: done in Mail's "Send PO" stack (#34-#37), which calls `HandOffMail`.
2. Slot marks in bag addons (ArkInventory first, as the user plays with it; then AdiBags, Baganator, Bagnon, ElvUI), reusing Custodian's adapters. Today only Blizzard's bags get marks; the tooltip line works everywhere.
3. Pick the crafter when adding (a dropdown on the button) instead of `/sop for`.
4. Deeper sub-crafts (more than one level) and reagents with several options.
5. Bulk requests for levelling a profession.
   - 5.1 Request every material needed to take a profession from its current skill to a target: the landmarks 50/75, 125/150, 200/225 and 300, or any number up to 300 typed in.
   - 5.2 Read the steps from levelling guides; support several guides and let the player pick (or query each guide for the range and compare), the way the user's other addons take guides. Check with the user which guides and how they're queried: no addon in `C:\Users\Matt\code` takes guides yet.
   - 5.3 Each step becomes a request on the crafting list (own priority, so materials fill them in order), shareable with guild and friends like any other.
   - 5.4 Fits Standing Orders: Mail's levelling routes (`needs[prof]`, `Route.MASTER`): decide which addon owns levelling so they don't both ask for the same materials.
6. Earmarking edge cases: a sub-craft made for a direct request (Mooncloth from its earmarked Felcloth) frees the Mooncloth for other entries; a take that fails (bags full) still earmarks.
7. The requests window, from the user's screenshot review (2026-11-29):
   - 7.1 Real tabs, with the selected one clearly selected (today the selected button is greyed and the other one red).
   - 7.2 Three tabs: Your requests, Alts (your other characters), Others (guild members and friends); an advanced option splits Others into Guild and Friends.
   - 7.3 On Alts and Others rows, simple indicators: direct to you, friend, guild, alt, and several at once when more than one applies.
   - 7.4 Pretty formatting: the recipe's icon and name, who it's for, each material as its icon with have/need counts, the status in colour, instead of one long line of text.
   - 7.5 Dragging that shows what's happening (a grip, an insert line); the arrows stay.
   - 7.6 Bare `/sop` opens the window; the chat list moves to `/sop list`.
   - 7.7 Manual edits per row: Done (count down by one, or remove, without a craft), Mark paid (count your own materials toward a direct request paid another way), a count box and a "for" field.
8. Materials:
   - 8.1 Alternates: a request accepts either form of a material (bars or the ore to smelt them, and similar pairs), and says so.
   - 8.2 Vendor materials: know which reagents are sold by vendors (a built-in list, plus what's seen at merchants), and include or leave them out per scope: your own alts, direct requests, open requests (guild and friends). For a direct request, offer gold instead of the vendor items.
