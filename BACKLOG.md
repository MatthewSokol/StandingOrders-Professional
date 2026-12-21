# Backlog

1. Standing Orders: Mail shows the crafting-materials mail buttons: done in Mail's "Send PO" stack (#34-#37), which calls `HandOffMail`.
2. P3 Slot marks in bag addons (ArkInventory first, as the user plays with it; then AdiBags, Baganator, Bagnon, ElvUI), reusing Custodian's adapters. Today only Blizzard's bags get marks; the tooltip line works everywhere.
3. P3 Pick the crafter when adding (a dropdown on the button) instead of `/sop for`.
4. P4 Deeper sub-crafts (more than one level) and reagents with several options.
5. P3 Bulk requests for levelling a profession.
   - 5.1 P3 Request every material needed to take a profession from its current skill to a target: the landmarks 50/75, 125/150, 200/225 and 300, or any number up to 300 typed in.
   - 5.2 P4 Read the steps from levelling guides; support several guides and let the player pick (or query each guide for the range and compare), the way the user's other addons take guides. Check with the user which guides and how they're queried: no addon in `C:\Users\Matt\code` takes guides yet.
   - 5.3 P3 Each step becomes a request on the crafting list (own priority, so materials fill them in order), shareable with guild and friends like any other.
   - 5.4 P3 Fits Standing Orders: Mail's levelling routes (`needs[prof]`, `Route.MASTER`): decide which addon owns levelling so they don't both ask for the same materials.
6. P4 Earmarking edge cases: a sub-craft made for a direct request (Mooncloth from its earmarked Felcloth) frees the Mooncloth for other entries; a take that fails (bags full) still earmarks.
7. P4 The requests window and materials notes from the screenshot review (2026-11-29): done in PRs #27-#31 (tabs, badges, icon rows, drag feedback, bare `/sop`, manual edits, vendor materials per scope, bars or ore). Still open from them:
   - 7.1 P4 Send the gold for vendor items with the Fill letter / Fill trade buttons (today it's shown, and you add it yourself).
   - 7.2 P4 More alternates (leather from scraps, cloth bolts) once their ratios are checked on Forever.
8. P3 Crafting window addons (asked for 2026-12-02; next version, Skillet first since the user plays with it). Today the **Crafting list** button and its count box sit on Blizzard's `ProfessionsFrame`, so a window that replaces it hides them; `/sop add [count] <recipe name>` and the keybinding still work.
   - 8.1 P2 **Skillet** (5.70 supports interface 16001): it turns off Blizzard's frame and shows its own. Add the button and count box to Skillet's detail pane for `Skillet.selectedSkill`, and Shift-click for a direct request, as on Blizzard's. Skillet has a plugin API (`SkilletPlugin.lua`), and a plugin line in its recipe detail could also show "On your crafting list: n".
   - 8.2 P4 **TradeSkillMaster** crafting UI (4.15 supports 16001): TSM's own crafting window (`App/CraftingUI`) when it replaces the profession window. It has no public API for the selected craft, so anchor to its frame and read the selection carefully, or skip if it's brittle. TSM's queue could also feed the list.
   - 8.3 P5 Others worth a look on Forever: Ackis Recipe List (not a crafting window: an "Add to crafting list" on its recipe rows would cover recipes you haven't learned), and any profession window the user's guild uses. Retail-only ones (CraftSim) don't apply.
11. P4 Tooltip lines only on tooltips a player sees (from Perf Tuning, 2026-12-21): the item post-call also runs inside other addons' hidden scan tooltips (about 100 installed), rebuilding needs there after a bag update. Answer only GameTooltip, ItemRefTooltip, GameTooltipTooltip and a short list of known item tooltips (cached per tooltip, IsForbidden checked, issecretvalue before testing the id), and count the rest as tooltip_skipped. Trade-off: the lines vanish from any visible item tooltip not on the list. Optional: index ore stand-ins by ore id when the needs are built. No recursion problem (audited).
