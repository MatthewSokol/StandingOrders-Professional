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
- Crafting list: add a recipe from the profession window (or `/sop add`), with one level of sub-crafts expanded.
- Needs per crafter, counting bags, bank, mailbox and mail on the way; they count down as you mail and craft.
- Tooltip lines and bag-slot marks on the materials another of your characters needs.
- One-click mailbox button that sends one letter with exactly the materials still needed.
- `/sop` list, status, self-tests (`/sop test`), debug, and optional Mechanic support.
- Chat logging levels: `/sop log off|basic|verbose` (off by default on every build; a level you pick is kept); `/sop debug` switches verbose on, then back to the level you had before.
- Bare `/sop` opens the requests window; `/sop list` prints the crafting list in chat. `/sop help` (or `/sop ?`) lists the commands; an unknown word gets one line pointing to it.
- Project logo and in-game icon (AddOn List, settings window, button tooltips).
- The list, characters and mail are kept per Forever ruleset (PvP, RP-PvE, ...) and faction, not per server name; saved data moves over at login.
- Guild and friends (optional, off until you switch it on): share what your crafters still need with your guild and online friends, refreshed every few minutes, and see what theirs need on your tooltips and bag slots. Lists from guild members and friends arrive silently; only your faction and ruleset count.
- Fill trade: trading with a crafter whose list you use (or one of your own crafters), one click puts exactly the materials they still need in the trade; you check it and click Trade. Also `/sop trade` and a keybinding.
- Fill letter: at a mailbox, one click attaches what a guild member's or friend's crafter still needs and fills in the letter; you check it and click Send. Also `/sop fill` and a keybinding.
- The Crafting list button has its own count box, since the profession window's won't go above what you can craft now.
- `/sop share` sends your list now; `/sop sharing` shows the sharing settings one per line, values in capitals.
- For Standing Orders: Mail: `GetMailNeeds`, `GetSharedMailNeeds`, `LetterSubject` and `HandOffMail`, so Mail can show the crafting-materials buttons; Professional counts the letters it sends.
- Direct requests: Shift-click Crafting list with a player targeted (or `/sop request <n> <player>`) to craft something for them; they see it as a direct request. Only materials from other players pay for it, never your own stock or your alts'. When theirs arrive it moves to Ready to craft, noting who it's for and who sent them (their alt, say).
- Priority: requests you help with are one list in a fixed group order (direct requests to you, your characters, friends, guild leaders, the rest of your guild), newest first in each group (or oldest), each accepted or not by its group's default or your choice. Your bags are shared out down that list, and the mailbox and trade buttons send exactly that. `/sop requests` shows it; `/sop move` orders your own list.
- Simple and advanced options: the few you need up front, the rest behind Show advanced options, with a note of what you changed and Back to simple (`/sop simple`).
- Alternates: a crafter with Mining takes ore for bars (copper to thorium; dark iron at 8 ore a bar); their ore counts, and helpers send bars first, then ore.
- Vendor materials (threads, dyes, vials, and what you've seen merchants sell): ask for them or not, separately for your alts, direct requests, and guild and friends; a direct request that leaves them out asks for their gold value instead.
- Second ways for the slash-only actions: right-click a row on Your requests for Crafted by (another of your characters), For a player..., Done and Remove; Send list to... and Clear list... (asks first) at the bottom of the tab.
- Manual edits on Your requests rows: a count box, For... (direct request or not), Done (one without a craft) and Paid (a direct request paid another way); also `/sop done <n>` and `/sop paid <n>`.
- Requests window (`/sop`, a keybinding, or the Options page), with tabs: Your requests (priority order, drag with a visible insert line, Craft / Craft N), Alts and Others (checklists in the order you'd send, with Direct, Friend, Guild and Alt badges; Others can split into Guild and Friends). Each row shows the recipe's icon and each material as its icon with counts.
- Guild leaders are the guild ranks you pick (guild master and officers by default), per guild (`/sop ranks`, or the advanced options). If the guild's ranks move under a pick, you're warned and can follow the names.
- Options page (Esc > Options > AddOns, and the Standing Orders hub's tab; `/sop settings` or `/sop options`): a chat-logging dropdown, and switches for tooltip lines and bag-slot marks.
- More ways to do each thing: keybindings to add the shown recipe, mail the next letter and show the list; `/sop mail`; a `/click StandingOrdersProfessionalMailButton` macro; right-click Crafting list to take a recipe off.

