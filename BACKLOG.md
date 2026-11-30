# Backlog

1. Standing Orders: Mail shows the crafting-materials mail buttons (session started; it asks the user for their notes first) using `GetMailNeeds`, `GetSharedMailNeeds`, `LetterSubject`, `HandOffMail`.
2. Slot marks in bag addons (AdiBags, Baganator, Bagnon, ArkInventory, ElvUI), reusing Custodian's adapters.
3. Pick the crafter when adding (a dropdown on the button) instead of `/sop for`.
4. Deeper sub-crafts (more than one level) and reagents with several options.
5. Bulk requests for levelling a profession.
   - 5.1 Request every material needed to take a profession from its current skill to a target: the landmarks 50/75, 125/150, 200/225 and 300, or any number up to 300 typed in.
   - 5.2 Read the steps from levelling guides; support several guides and let the player pick (or query each guide for the range and compare), the way the user's other addons take guides. Check with the user which guides and how they're queried: no addon in `C:\Users\Matt\code` takes guides yet.
   - 5.3 Each step becomes a request on the crafting list (own priority, so materials fill them in order), shareable with guild and friends like any other.
   - 5.4 Fits Standing Orders: Mail's levelling routes (`needs[prof]`, `Route.MASTER`): decide which addon owns levelling so they don't both ask for the same materials.
6. Earmarking edge cases: a sub-craft made for a direct request (Mooncloth from its earmarked Felcloth) frees the Mooncloth for other entries; a take that fails (bags full) still earmarks.
