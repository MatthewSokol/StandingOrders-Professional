# In-game test checklist

Every row has an outline id and a tier. **Auto validated** rows are proven by the test journal or `/sop test`.

Tiers (for the next release, after v0.1.0-beta1):
- **[beta]**: the bar for a Beta: clean install, upgrade from the last release, one quick test of the core feature and one of the new feature, and screenshots when the change shows in them.
- **[release]**: the bar for promoting that Beta to Release: the new features' main rows. With no open problem and a few days in Beta without a new bug, that's it.
- **[backlog]**: everything else (edge cases, two-account guild and friends rows, rank changes). It never blocks; a failure becomes a fix and the next Beta.

Feature ideas aren't test rows: they're in [BACKLOG.md](BACKLOG.md).

## 0. Standing rows

- 0.1 [backlog] [P5] Upgrade from v0.1.0-beta1 (skipped 2026-12-30: no one runs v0.1.0-beta1 now; the 1.0.0 to 1.1.x upgrade was played as 2.2.47.2): install the new build over it; your crafting list, its order, your settings and your chat-logging level are all still there, and `/sop test` passes.
- [x] 0.2 [beta] Screenshots (done 2026-12-19: requests-tour.png replaced window-your-requests.png and shows both buttons): when a change shows in a listing screenshot, retake it (names hidden). For this release: the Your requests tab now has **Send list to...** and **Clear list...** at the bottom, so `window-your-requests.png` needs retaking.

## 2.2.58 Unit 1.1.1: LagLens reports

- [x] 2.2.58.1 [beta] With LagLens on: `/laglens watch StandingOrders_Professional`, hover a needed material a few times and open `/sop`, then `/laglens api`: StandingOrders_Professional is listed with tooltip_pass, needs_rebuild and window_redraw counts and its numbers (entries, lettersOnTheWay, needsCached...). No Lua errors. (played 2026-12-21: works, no Lua errors).
- 2.2.58.2 [backlog] [P3] With LagLens off (disabled in the AddOn List): tooltips, bag marks, the requests window and mailing work as before, with no Lua errors.

## 2.2.47 Unit 1.1.0: demo tour and What's new (#47-#51)

- 2.2.47.1 [backlog] [P2] Take the whole tour: `/sop demo`, then **Next** through all 9 steps (the tour panel sits beside the requests window (beside the Options page on step 8), shows the step's lines and count, can be dragged, and says DEMO; the requests window's title says DEMO, a Felcloth tooltip says DEMO). Type `/sop mail` and `/sop share` (any character): both say "Not in the demo". Step 5's Felcloth tooltip shows the made-up lines and DEMO, nothing about your own character. **End tour**: your own list is back as it was (auto validated: `acc-whatsnew` or `acc-welcome` for the popup, `selftest-demoguard`). (played 2026-12-22 on 1.1.1-1: all good, no Lua errors)
- 2.2.47.2 [backlog] [P2] What's new: after installing this build over 1.0.0, a few seconds after login a What's new popup lists 1.1.0; **Take the tour** starts the tour at step 1. `/reload`: it doesn't show again; `/sop whatsnew` does (auto validated: `acc-whatsnew`). (played 2026-12-22 on 1.1.1-1: all good, no Lua errors)
- 2.2.47.3 [backlog] [P2] During the tour, open a mailbox: chat says the demo ended, and the mail button (if any) is for your real crafters.
- 2.2.47.4 [backlog] [P4] `/sop demo list`, `/sop demo direct` (jumps to that step), `/sop demo empty` and `/sop demo long`; Back on step 1 does nothing; `/sop demo off` when no demo runs says so.

## 1. Unit 0.1.0: crafting list, needs, marks, one-click mail

- [x] 1.1 [beta] Install: full game restart (new addon folder); Standing Orders: Professional is enabled in the AddOn List. (done: v1.1.1 loaded and played on 2026-12-21, 2.2.58.1)
- [x] 1.2 [beta] `/sop test` on any character: 11/11 passed (auto validated: `smoke-selftest`).
- [x] 1.3 [beta] Crafter: open Tailoring on a recipe with a craftable reagent (Mooncloth Robe), type 2 in the small box left of **Crafting list** (it takes any number, even with no materials), click **Crafting list**: chat says "Added 2 x ..." (auto validated: `acc-add`).
- 1.4 [backlog] [P3] Crafter: `/sop list` lists the entry with Felcloth (not Mooncloth) and Runecloth, minus what the crafter holds.
- 1.5 [backlog] [P3] Crafter: hover Runecloth: "Crafting list: ... (n still to come)".
- 1.6 [backlog] [P3] Alt (same realm and faction): hover Felcloth in the bags: "Needed by <crafter> for Mooncloth Robe: n of n"; its Blizzard bag slot has a small mailbox mark.
- 1.7 [backlog] [P3] Alt with a bag addon: the tooltip line still shows.
- 1.8 [backlog] [P3] Alt at a mailbox: a **Mail n to <crafter>** button beside the mail window; its tooltip lists the exact counts.
- 1.9 [backlog] Alt: one click sends one letter with exactly those counts (a stack split if needed); chat says "Mailed ..." (auto validated: `acc-mail-sent`).
- 1.10 [backlog] [P3] Alt: the tooltip line and mark are gone for what was covered; `/sop list` shows the needs counted down.
- 1.11 [backlog] [P3] Crafter: open the mailbox: the letter is in the inbox, and `/sop` doesn't count it twice.
- 1.12 [backlog] [P3] Crafter: craft one robe: chat says "crafted one, 1 to go" (chat logging basic) (auto validated: `acc-crafted`).
- 1.13 [backlog] [P3] With Standing Orders: Custodian: a Locked stack of a needed material isn't attached.
- 1.14 [backlog] [P4] Without Mechanic, Custodian and Mail: no Lua errors anywhere above.

## 2. Unit 0.1.0, wow-mod-dev standards

- 2.1 [backlog] [P3] Chat logging: `/sop log` prints the level: basic on a character that ran an earlier dev build (kept once by the upgrade, auto validated by the smoke `upgrade` scenario), off on a fresh install; `/sop log off` hides "crafted one, n to go" and the mailbox's "Crafting materials ready" line, while "Added", "Mailed" and errors still show; `/sop log verbose` adds grey debug lines; `/sop debug` switches verbose on, and again returns to the level you had before (off stays off, basic stays basic); `/sop log nonsense` is refused. `/sop test` includes Chat logging (auto validated: `selftest-chatlog`). `/reload` and log out/in keep the level you picked; installing a newer build never resets it.
- 2.2 [backlog] [P3] `/sop settings` and `/sop options` both open the settings window; Esc closes it.
- 2.3 [backlog] [P3] Its Chat logging dropdown: the current level is ticked, hovering each choice says what it does, picking one applies at once (`/sop log` agrees); Verbose is offered on this dev build.
- 2.4 [backlog] [P3] Unticking Tooltip lines removes the "Needed by" line; unticking Mark bag slots removes the slot marks; ticking brings them back.
- 2.5 [backlog] `/sop test` includes Settings window (auto validated: `selftest-settings`).
- 2.6 [backlog] [P4] Add a recipe, way 2: bind "Add the shown recipe to the crafting list" (Options > Keybindings > AddOns), press it with a recipe shown: "Added ..." with the box's count.
- 2.7 [backlog] [P3] Add a recipe, way 3: `/sop add 1 <part of a recipe name>` adds it.
- 2.8 [backlog] [P3] Take a recipe off: right-click **Crafting list** on a listed recipe: "taken off the crafting list"; on one that isn't listed it says so.
- 2.9 [backlog] [P3] Mail, way 2: at a mailbox on an alt, `/sop mail` sends one letter (the same as one button click); typing it again before the letter is through says it's still on its way.
- 2.10 [backlog] [P4] Mail, way 3: bind "Mail the next letter of crafting materials" and press it: one letter per press.
- 2.11 [backlog] [P4] Mail, way 4: a macro `/click StandingOrdersProfessionalMailButton` sends one letter per press.
- 2.12 [backlog] [P4] Show the list by keybinding: "Show the crafting list" prints the same as `/sop`.
- 2.13 [backlog] [P4] Icon: the AddOn List shows the Professional logo next to the addon; the settings window shows it bottom right; the Crafting list and mailbox button tooltips start with it.
- 2.14 [backlog] [P3] README "What makes this crafting list different": each bullet is still true in game (tooltip line names crafter, recipe and count; letters carry exact counts; a second alt does not resend what is on the way; Mooncloth asked for as Felcloth; Custodian-protected items stay). Re-check at every release.
- 2.15 [backlog] [P3] Bare command and help (sm-help): `/sop` opens the requests window (its main job) and `/sop list` prints the crafting list; `/sop help` and `/sop ?` list every command and say `/sop settings` opens the settings; `/sop frobnicate` prints one line pointing to `/sop help`.

## 3. Unit 0.1.0, rulesets, options page, guild and friends

- 3.1 [backlog] [P3] Rulesets: `/sop` heads the list with your ruleset and faction ("Crafting list (PvP, Horde)"); a list added before this build is still there; alts of the same ruleset and faction see it, a character on another ruleset or faction doesn't.
- 3.2 [backlog] [P3] Options page: Esc > Options > AddOns lists Standing Orders: Professional with the logo, chat logging dropdown and the two switches; `/sop settings`, `/sop options` and `/sop config` open it there. With the Standing Orders hub installed, `/so` shows a Professional tab with the same page.
- 3.3 [backlog] [P3] Sharing is off on a fresh install: `/sop sharing` lists each setting on its own bulleted line with OFF in red capitals (guild, friends, using shared lists) and the minutes in green; the Options page's Guild and friends section agrees.
- 3.4 [backlog] [P4] Share with guild (two accounts in one guild, same faction and ruleset, both with this build): on account A tick "Share my list with my guild" (or `/sop sharing guild on`); on account B tick "Use lists guild members and friends share". Within a few seconds B's tooltips show "Needed by <A's crafter> (shared) for <recipe>: n", and B's Blizzard bag slots holding it are marked. No chat lines appear on B at chat logging basic.
- 3.5 [backlog] [P4] Refresh: change "Share again every" to 5 minutes; A's list reaches B again after 5 minutes (B's `/sop sharing` count stays, needs update after A's needs change). **Share now**, `/sop share` and `/sop sync` send at once; with sharing off, `/sop share` says nothing was sent.
- 3.6 [backlog] [P4] Friends: with "Share my list with online friends" on A and A as B's friend (not in B's guild), B gets the list silently. `/sop push <B's character>` sends it once.
- 3.7 [backlog] [P4] Only your faction and ruleset: a list from a character of the other faction or another ruleset never shows on B. A whisper from someone neither in B's guild nor on B's friends list is ignored.
- 3.8 [backlog] [P4] `/sop sharing every 15`, `/sop sharing use off` (tooltip lines from shared lists go), `/sop sharing use on` (they come back after the next refresh or Share now).
- 3.9 [backlog] [P4] Trade fill: B (using A's shared list) opens a trade with A's crafter: a **Fill trade (n)** button sits beside the trade window; its tooltip lists the counts. One click puts exactly those counts in B's trade slots (a stack split if needed) and nothing else happens: B checks and clicks Trade. After the trade, B's tooltip line for that material counts down. Trading with someone who needs nothing shows no button.
- 3.10 [backlog] [P4] Trade fill, other ways: `/sop trade` and the keybinding "Fill the trade with what the crafter needs" do the same; with no trade open, `/sop trade` says to open one first.
- 3.11 [backlog] [P4] Mailbox fill: B (using A's shared list) at a mailbox: under the usual button, a **Fill letter: n to <A's crafter>** button; its tooltip lists the counts. One click attaches exactly those (a stack split if needed) and fills in recipient and subject, but sends nothing: B checks the letter and clicks Send. After it goes, B's tooltip line counts down. Your own alts' button still sends in one click.
- 3.12 [backlog] [P4] Mailbox fill, other ways: `/sop fill`, the keybinding "Fill a letter for a guild member's or friend's crafter", and a macro `/click StandingOrdersProfessionalFillButton` do the same; with nothing to fill, `/sop fill` says so.
- 3.13 [backlog] [P3] Mail hand-off (once Standing Orders: Mail has its crafting-materials button): with Mail loaded, Professional's **Mail n to** and **Fill letter** buttons don't show; Mail's do. A letter Mail sends for the crafting list counts down here too (`/sop`, tooltips). Without Mail, Professional's buttons are back.

## 4. Unit 0.2.0, direct requests and request priority

- 4.1 [backlog] [P4] Direct request, crafter side: target a friend or guild member, open your profession on a recipe, **Shift-click** Crafting list: "Added 1 x <recipe>, crafted by <you>, as a direct request for <them>". `/sop list` shows it under "Waiting for materials" with "a direct request for <them>". Shift-click with no player targeted says to target one.
- 4.2 [backlog] [P4] Your own stock never pays for a direct request: with the materials already in your bags it still waits; a letter from one of your own alts doesn't count for it either.
- 4.3 [backlog] [P4] Ready to craft: when their materials reach you (you take their letter, or they trade them), chat says "<recipe> is ready to craft (for <them>, materials from them)" and `/sop list` shows it under "Ready to craft". If one of their alts sent the materials: "(completed by <alt>, for <them>)" (auto validated: `acc-ready`, `acc-earmark`).
- 4.4 [backlog] [P3] `/sop request <n> <player>` makes entry n a direct request; `/sop request <n> none` undoes it. Crafting it counts it down and uses its materials.
- 4.5 [backlog] [P3] Your own list's order is its priority: `/sop move <n> <position>` reorders `/sop`; materials that aren't earmarked fill the first entries first.
- 4.6 [backlog] [P3] Requests you help with: `/sop requests` lists them in order (direct requests to you, your characters in this guild, your other characters, friends in your guild, friends outside it, guild leaders, others in your guild, others), newest first in each group, each with what it needs and "your bags cover it", "partly", "nothing in your bags" or "not accepted". It says it's what you'd send, not what you have.
- 4.7 [backlog] [P3] The Options page's "Requests you help with": the order dropdown (Newest first / Oldest first) and one checkbox per group (all on except Others) change `/sop requests` at once; Reset your order undoes moves.
- 4.8 [backlog] [P3] `/sop requests accept <n> off` skips one request (the next one gets your bags); `/sop requests move <n> 1` puts one first; `/sop requests reset`.
- 4.9 [backlog] [P3] The mailbox and trade buttons follow the order: with too few materials for everyone, the higher request gets them first; the Fill letter button offers crafters in that order.
- 4.10 [backlog] [P3] Simple and advanced options: the Options page shows Chat logging, Tooltip lines, Share my list with my guild and Use lists guild members and friends share; **Show advanced options** adds the rest (bag marks, friends, how often, Share now, the request order and groups). Change two advanced options: the note under the switch names them. **Back to simple** (or `/sop simple`) asks first, then puts them back; your list and single-request choices stay. The page scrolls when the advanced part is long.
- 4.11 [backlog] [P3] Requests window: `/sop`, `/sop window`, the keybinding "Open or close the requests window" and the Options page's **Open requests window** open it; Esc closes it; it moves by dragging its title.
- 4.12 [backlog] [P3] **Requests you make** tab: your list in order, each "Ready to craft (...)" in green or "waiting for <materials>", with "for <player>" on direct requests. Drag a row onto another, or use its arrows, and `/sop list` shows the new order. The X takes one off.
- 4.13 [backlog] [P3] Craft buttons: with your profession window open and the materials in your bags, **Craft** makes one and **Craft N** makes as many as you can (like Create All); without them the buttons are greyed, and with the profession closed a click says to open it.
- 4.14 [backlog] [P3] **Requests you help with** tab: a checklist in the order you'd send, labelled as what you'd send, not what you have. Ticked means accepted; untick one and the next one gets your bags. Colours: green = your bags cover it, yellow = part, grey = nothing yet, red = not accepted. Drag or arrows reorder it (`/sop requests` agrees).
- 4.15 [backlog] [P3] Guild leaders: `/sop ranks` lists your guild's ranks with Guild Master and Officer ticked; `/sop ranks 3 on` (or the advanced options' "Ranks that count" dropdown) opts another rank in, and that rank's members' requests move to the Guild leaders group in `/sop requests`.
- 4.16 [backlog] [P4] Ranks alarm: with a rank picked, insert, rename or remove a guild rank above it (Guild Control), or have an officer do it: chat warns "Your guild's ranks changed ("<name>" was rank N and is rank M now)" and a popup offers Follow the names, Later or Open settings. Follow the names ticks the same names at their new positions; the alarm comes once a session per change (auto validated: `acc-ranks-alarm`).

## 5. Unit 0.1.0, review changes (window, materials)

- 5.1 [backlog] [P3] `/sop` opens the requests window; `/sop list` prints the list in chat.
- 5.2 [backlog] [P3] Real tabs along the bottom: Your requests, Alts, Others; the selected tab looks selected. With the advanced option "Split Others into Guild and Friends tabs", Others becomes Guild and Friends.
- 5.3 [backlog] [P3] Rows: an icon, the title (count, recipe, "for <player>" on direct requests) with the status after it in colour, and below it each material as its icon with counts (have/need on Your requests; what you'd send/still needed on the other tabs). Counts read "4 of 6"; a material never breaks across two lines, a row's materials take two lines at most, and hovering a row lists them all.
- 5.4 [backlog] [P3] Badges on Alts and Others rows: Direct, Friend, Guild, Alt, several when more than one applies.
- 5.5 [backlog] [P3] Drag a row (by the move grip, or anywhere on it): it fades and a gold line shows where it lands; letting go moves it. The arrows still work.
- 5.6 [backlog] [P3] Manual edits on Your requests rows: type a number in a row's count box and press Enter (the count changes); **Done** counts one down without a craft (off the list at zero); **For...** asks for a player name (empty clears it), and the row then says "for <player>"; **Paid** shows only on a waiting direct request and makes it Ready to craft "(completed by you (marked paid), for <player>)". `/sop done <n>` and `/sop paid <n>` do the same (auto validated: `acc-done`, `acc-paid`).
- 5.7 [backlog] [P3] Vendor materials: open a merchant that sells a crafting material (thread, dye, vial): `/sop debug` shows it learned the price. Advanced options "Vendor materials": by default your alts are asked for them, guild and friends aren't, and a direct request isn't but shows "+ <gold> for vendor items" to the person it's for (once the price is known). On Your requests, vendor materials say "(vendor)". Switching each scope changes what's shared and what your alts' tooltips show.
- 5.8 [backlog] [P3] Alternates: on a crafter with Mining, add a recipe that needs bars (Copper Bar): the Your requests row says "or Copper Ore"; ore in the crafter's bags counts toward the bars (Dark Iron: 8 ore a bar). On another character holding ore, the ore's tooltip says it's needed "(as Copper Bar)", and the mailbox and trade buttons send bars first, then ore for the rest. A crafter without Mining asks for bars only.
- 5.9 [backlog] [P2] Set the crafter, second way: right-click a row on Your requests, **Crafted by** > another of your characters here: the row leaves this character's tab and `/sop list` shows "crafted by <alt>" (first way: `/sop for <n> <character>`).
- 5.10 [backlog] [P2] Direct request, more ways: the row menu's **For a player...** asks for a name, like the row's For... button and `/sop request`.
- 5.11 [backlog] [P3] Clear the list, second way: **Clear list...** at the bottom of Your requests asks "Take every request off...?"; No keeps them, Yes clears them (first way: `/sop clear`).
- 5.12 [backlog] [P2] Send your list to one player, second way: **Send list to...** asks for a name and sends it (first way: `/sop push <name>`).
- 5.13 [backlog] [P4] The row menu's **Done (one)** and **Remove** do what the row's Done and X do.
