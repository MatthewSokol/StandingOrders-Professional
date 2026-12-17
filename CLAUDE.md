# Standing Orders: Professional

WoW **Forever** addon (interface 16001: the modern `ProfessionsFrame`/`C_TradeSkillUI`, `C_Container`, `TooltipDataProcessor`). The addon lives in `StandingOrders_Professional/`; `README.md` documents its features. Global `StandingOrdersProfessional`, SavedVariables `StandingOrdersProfessionalDB`, command `/sop`. Optional siblings, never required: Standing Orders: Custodian (`StandingOrdersCustodian`, `C:\Users\Matt\code\StandingOrders-Quartermaster`) and Standing Orders: Mail (`StandingOrdersMail`, `C:\Users\Matt\code\StandingOrders-Mail`), whose tooling this repo copies.

## Workflow after every edit (always, without being asked)

Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop`: check, test, install, verify). wow-mod-dev and dev-routine cover the rest: small commits and PRs (about 100 lines), `CHANGELOG.md` lines under `[Unreleased]`, a candidate version per merged unit of work. Fast-forward merges only (see the global instructions).

1. **Check:** `node tools/run.js` must end with **GREEN** (Lua balance, the specs in `StandingOrders_Professional/Tests`, and the smoke scenarios in `tools/smoke.lua` with the stubbed API in `tools/wowstub.lua`; `cd tools && npm install` once). Only register events listed in `KNOWN_EVENTS`, after checking they exist on Forever.
2. **Install:** `powershell -ExecutionPolicy Bypass -File ./install.ps1`, then `node tools/verify-install.js`.
3. **Commit** on a feature/fix branch, push, PR. **Don't merge** until the user has tested in game.
4. **End with "How to test"** (`/reload`; a new file or TOC change needs a full restart). Mention `/sop status`, `/sop test`, `/sop debug`. `TESTING.md` is the in-game checklist.

## Layout

- `Core/Needs.lua` (pure): entry rows with one level of sub-crafts, needs per crafter from a shared pool, the mail plan (stack splits, 12 attachments), mail in transit. `Core/Names.lua`: Forever full names (copied from Mail).
- `Professional.lua`: saved data, characters, counts (bags; bank once `BANKFRAME_OPENED`), the list, `ns.AllNeeds()` (cached; `ns.Invalidate()`), the public API, slash commands, events. Other files add login steps to `ns.LOGIN`.
- `Recipes.lua`: the profession window button (next to Create All) and `/sop add`; reads `C_TradeSkillUI.GetRecipeSchematic` (basic reagents only).
- `Marks.lua`: tooltip line (`TooltipDataProcessor`) and Blizzard bag-slot marks (kept in a weak table, no fields on Blizzard frames).
- `Mail.lua`: the one-click letter and the crafter's inbox scan. `SelfTest.lua` and `Mechanic.lua` follow the siblings.

## Demo

`/sop demo` (`Demo.lua`): made-up lists in the real frames, an in-memory copy of the saved data (`ns.UseDB`), and `ns.DemoBlocked()` as the first line of every action (mail, fill letter, fill trade, Craft, sharing). Opening a mailbox or a trade ends it. `DemoShots.lua` (`/sop demo shots`) is dev-only: a `#@do-not-package@` TOC block, left out by `release.ps1` and `.pkgmeta`, refused by `check-zip.js`. Welcome / What's new: `WhatsNew.lua` (add a version's highlights when its candidate is made).

| Step | What it shows | Screenshot |
| --- | --- | --- |
| `list` | Your requests: three recipes, Runecloth Bag asking for Runecloth (sub-craft) | requests-tour.png (tour panel kept, markers painted out) |
| `direct` | Mooncloth for Sample Customer, Ready to craft | |
| `ore` | Transmute: Arcanite with "or Thorium Ore", Rune Thread (vendor) | |
| `alts` | Alts tab: Demo Tailor (part covered), Sample Smith (covered) | window-alts.png |
| `tooltip` | Felcloth tooltip, built line by line (never `SetItemByID`: other addons would add real data): crafting list line, Demo Tailor, Sample Crafter (shared) | tooltip.png |
| `mail` | explained only (a mailbox ends the demo) | |
| `others` | Others tab: Direct, Guild and Friend badges | |
| `options` | the Options page (demo copy) | options.png |
| `start` | how to start for real | |
| (none) | profession-window.png can't be staged: the Crafting list button lives in Blizzard's profession window, which an addon can't open. Take it on a character with any profession (`/sop demo shots` isn't needed: no demo data shows there). | profession-window.png |
| `advanced` | extra: the Options page with Show advanced options on (demo copy) | options-advanced.png |
| `empty`, `long` | extra: an empty list; a very long name and count 999 | |

## Public API (used by Standing Orders: Mail; don't change without updating it)

- `StandingOrdersProfessional:GetMailNeeds()`: `{ { to, id, count } }` this character should mail to your own crafters (this ruleset and faction).
- `:GetSharedMailNeeds()`: the same for guild members' and friends' crafters (`shared = true`), when "use shared lists" is on.
- `:LetterSubject()`: `subject, token` (`Crafting materials [SOP:<token>]`). Any letter sent with it is counted here at `MAIL_SEND_SUCCESS` (a `SendMail` post-hook reads the attachments), whoever sent it.
- `:HandOffMail(name)`: the mail addon shows the buttons; Professional hides its own (`/sop mail`, `/sop fill`, keybindings still work).

## Rules

- **One hardware event per letter.** `ns.SendNext()` runs only from the button's OnClick: it attaches and calls `SendMail` once. Never send from a timer or event, never chain letters, never buy anything. If the attachments don't match the plan, fill in the letter and let the user click Send.
- Letters carry `[SOP:<token>]` in the subject. A letter counts as "on the way" (`db.transit`) until the crafter's inbox shows it (then the inbox counts it), or for 30 days.
- Never mail soulbound or locked stacks, or anything Custodian guards (level >= Confirm).
- No character or player names in the repo, commits or public text: use made-up names (the tests use "Aldren Brightwater" and "Bank Keeper").
