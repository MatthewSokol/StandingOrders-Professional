# Changelog

## [Unreleased]

## [1.1.1] - 2026-12-21

### Changed
- With LagLens installed, Professional adds its own context to LagLens's lag snapshots: how often it rebuilt the crafting needs, drew tooltip lines, refreshed bag marks, redrew the requests window and sent or received list messages, the time its tooltip lines took, and a few numbers (list entries, letters on the way, shared lists, the slowest needs rebuild in the last 30 to 60 seconds). Nothing changes without LagLens.

### Known issues
- Promoted at its 7-day deadline with one check not yet played: with LagLens turned off, tooltips, bag marks, the requests window and mailing should work as before. Report anything odd on the project page.

## [1.1.0] - 2026-12-19

### Added
- **Demo tour:** `/sop demo` walks you through every feature with made-up crafting lists in the real windows, step by step (Back, Next, End tour). Nothing is mailed, traded, crafted, shared or saved while it runs, and the windows say DEMO.
- **Welcome and What's new:** a small popup once after a fresh install or an update, with the highlights since the version you last saw and a Take the tour button. `/sop whatsnew` shows it again.

### Fixed
- The requests window showed "item 14047" instead of a material's name when the game hadn't loaded that item yet; it now asks for the name and redraws when it arrives.
- Materials in the reagent bag weren't offered for mailing (the mail and fill buttons, and Standing Orders: Mail's list) though they were counted; the reagent bag is now read too.

### Known issues
- Released without its in-game test pass: the full demo tour, the What's new popup after upgrading from 1.0.0, a mailbox ending the tour, and a clean install haven't been played on this build yet. Report anything odd on the project page.
- Still untested from 1.0.0: **Crafted by** in a row's right-click menu, the menu's **For a player...**, and **Send list to...**.

## [1.0.0] - 2026-12-10

### Changed
- First full release: the same addon as the 0.2.0 Beta (crafting list, needs and marks, one-click mail, direct requests, request priority, the requests window and its second ways).

### Known issues
- Not yet checked in game: the row menu's **Crafted by** and **For a player...**, and **Send list to...** at the bottom of Your requests. Their slash commands (`/sop for`, `/sop request`, `/sop push`) do the same.

## [0.2.0] - 2026-12-02

### Added
- **Crafting list:** add a recipe from the profession window's **Crafting list** button (with its own count box, any number even with no materials) or `/sop add`; a reagent the crafter can make is expanded one level, so alts are asked for what goes into it.
- **Needs per crafter:** what's still missing after bags, bank, mailbox and mail on the way; it counts down as you mail and craft.
- **Tooltip lines and bag marks:** materials another of your characters needs say who needs them, for what and how many, and Blizzard's bag slots holding them are marked.
- **One-click mail:** at a mailbox, one button sends one letter with exactly the materials still needed (stacks split to fit). Also `/sop mail`, a keybinding and a `/click` macro.
- **Requests window:** `/sop` opens it, with tabs along the bottom: Your requests (priority order, drag with a visible insert line, Craft and Craft N) and Alts and Others (checklists in the order you'd send, with Direct, Friend, Guild and Alt badges; Others can split into Guild and Friends). Each row shows the recipe's icon and each material as its icon with counts.
- **Manual edits:** on Your requests rows, a count box, For... (direct request or not), Done (one without a craft) and Paid (a direct request paid another way); also `/sop done` and `/sop paid`.
- **Row menu and list buttons:** right-click a row for Crafted by (another of your characters), For a player..., Done and Remove; Send list to... and Clear list... (asks first) at the bottom of Your requests.
- **Direct requests:** Shift-click Crafting list with a player targeted (or `/sop request <n> <player>`) to craft something for them. Only materials from other players pay for it; when theirs arrive it moves to Ready to craft, noting who it's for and who sent them.
- **Request priority:** requests you help with are one list in a fixed group order (direct requests to you, your characters, friends, guild leaders, the rest of your guild), newest first in each group, each accepted or not. Your bags are shared out down that list, and the mail and trade buttons send exactly that. `/sop requests` shows it; `/sop move` orders your own list.
- **Guild leaders:** the guild ranks you pick (guild master and officers by default), per guild; if the guild's ranks move under a pick, you're warned and can follow the names.
- **Guild and friends (optional):** share what your crafters still need with your guild and online friends, refreshed every few minutes or with `/sop share`, and see what theirs need on your tooltips and bag slots. Only your faction and ruleset count.
- **Fill trade:** trading with a crafter whose list you use, one click puts exactly the materials they still need in the trade; you click Trade. Also `/sop trade` and a keybinding.
- **Fill letter:** at a mailbox, one click attaches what a guild member's or friend's crafter still needs and fills in the letter; you click Send. Also `/sop fill` and a keybinding.
- **Bars or ore:** a crafter with Mining takes ore for bars (copper to thorium; dark iron at 8 ore a bar); helpers send bars first, then ore.
- **Vendor materials:** threads, dyes, vials and what you've seen merchants sell are marked; ask for them or not, separately for your alts, direct requests, and guild and friends. A direct request that leaves them out shows their gold value instead.
- **Rulesets:** the list, characters and mail are kept per Forever ruleset and faction; saved data moves over at login.
- **Options page:** Esc > Options > AddOns (and the Standing Orders hub), `/sop settings`: simple options up front, the rest behind Show advanced options, with Back to simple.
- **Chat logging:** `/sop log off|basic|verbose`, a dropdown on the Options page (off by default; your choice is kept); `/sop debug` switches verbose on and back.
- **Works with Standing Orders: Mail:** Mail can show the crafting-materials buttons (Professional's own step aside), and the letters it sends count here.
- **Commands and help:** `/sop help` lists every command; `/sop status` and `/sop test` (self-tests).

### Other
- Project logo and in-game icon (AddOn List, settings window, button tooltips); optional Mechanic support; for Standing Orders: Mail, the `GetMailNeeds`, `GetSharedMailNeeds`, `LetterSubject` and `HandOffMail` API.
