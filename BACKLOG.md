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
7. The requests window and materials notes from the screenshot review (2026-11-29): done in PRs #27-#31 (tabs, badges, icon rows, drag feedback, bare `/sop`, manual edits, vendor materials per scope, bars or ore). Still open from them:
   - 7.1 Send the gold for vendor items with the Fill letter / Fill trade buttons (today it's shown, and you add it yourself).
   - 7.2 More alternates (leather from scraps, cloth bolts) once their ratios are checked on Forever.
