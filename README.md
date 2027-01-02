# Standing Orders: Professional

![Standing Orders: Professional](docs/logo.png)

A WoW Forever addon (interface 16001) in the **Standing Orders** suite: an account-wide **crafting list**.
Put a recipe on the list on the character who'll craft it, and your other characters see which of
their materials the crafter still lacks and mail exactly that, one click per letter.

> You want a Mooncloth Robe on your tailor, who has no Felcloth or Mooncloth. Add the robe from the
> profession window. Your other characters now see "Needed by *your tailor* for Mooncloth Robe: 8 of 8"
> on their Felcloth, and at a mailbox one click sends exactly the next 8 Felcloth and 6 Runecloth to
> the tailor.

New here? Type `/sop demo` for a two-minute tour of every feature, with made-up crafting lists (nothing is mailed or saved).

## What makes this crafting list different

- **Your alts know what's wanted, and by whom.** Every needed material gets a tooltip line naming the crafter,
  the recipe and how many are still missing, plus a mark on the bag slot. You don't have to look anything up.
- **It sends the next few, not the whole stack.** Each letter carries exactly the count still missing, with
  stacks split to fit, so your other characters keep the rest.
- **Nothing gets sent twice.** Letters on their way and mail waiting in the crafter's mailbox count as
  delivered, so two alts don't both send the same Felcloth.
- **It plans one step back.** If the crafter can make a reagent (Mooncloth from Felcloth), your alts are asked for
  what goes into it, after the crafter's own Mooncloth is used.
- **Small and focused.** No auction pricing, no desktop app and no account: a list, its needs and one mail
  button. It never mails anything Standing Orders: Custodian protects, and it uses Forever's full names with
  surnames.

## Features

- **Crafting list** (account-wide): a **Crafting list** button next to Create in the profession window adds
  the recipe shown, with the count from the small box beside it (any number, even with none of the materials yet). `/sop add [count] [recipe name]` does the same.
- **One level of sub-crafts:** a reagent the crafter can make (Mooncloth from Felcloth) is expanded, so
  alts are asked for Felcloth. Mooncloth the crafter already has is used first.
- **Needs** = needed − what the crafter has (bags, the bank once it's been opened, the mailbox) − what's
  already on the way. They count down as letters go out and as the crafter crafts.
- **Automarking:** a tooltip line on every needed item, in any bag addon ("Needed by *crafter* for
  *recipe*: 3 of 10"), and a small mailbox mark on Blizzard's bag slots.
- **One-click mail:** at a mailbox on another character, a button beside the mail window attaches the
  needed materials for one crafter (splitting stacks to the exact count) and sends that one letter.
  Nothing is ever sent without your click, and nothing is ever bought.
- Works on its own. With **Standing Orders: Custodian**, items it protects (Confirm, Locked, Always on me)
  are never mailed. With **Standing Orders: Mail**, once it shows the crafting-materials buttons,
  Professional's own mail buttons step aside; `/sop mail`, `/sop fill` and the keybindings keep working.
- With **LagLens** installed (optional), what Professional was doing (needs rebuilds, tooltip lines, bag marks,
  list messages) shows up in LagLens's lag snapshots, for debugging a hitch.

## Screenshots

![The requests window with the demo tour panel beside it](docs/screenshots/requests-tour.png)
*New here? `/sop demo` walks you through every feature with made-up lists in the real windows.*

![The Crafting list button and its count box in the profession window](docs/screenshots/profession-window.png)
*Add any recipe to your crafting list, any count, even with none of the materials yet.*

![The tooltip line on an alt: needed by the crafter, for the recipe, how many](docs/screenshots/tooltip.png)
*Your other characters see what's needed, by whom and for what, on the item's tooltip.*

![The requests window, Alts tab](docs/screenshots/window-alts.png)
*Your alts' requests as a checklist in the order you'd send, with what each still needs.*

## Direct requests

Crafting something for someone who brings the materials? Target them and **Shift-click** Crafting list (or
`/sop request <n> <player>` for an entry already on the list). It's shared with them as a request to them.
Only materials from other players pay for it: your own stock and your alts' letters never do, and what they
send is set aside for it. When their materials reach you (by mail or trade) it moves to **Ready to craft**
in `/sop list`, with who it's for and who sent the materials ("completed by *their alt*, for *them*").

## Bars or ore

A crafter with Mining takes ore for the bars a recipe needs (copper, tin, silver, iron, gold, mithril,
truesilver, thorium; dark iron at 8 ore a bar). Ore they already have counts, rows say "or Copper Ore" (or whichever ore it takes), and your
other characters send bars first, then ore for the rest. A crafter without Mining is only sent bars.

## Vendor materials

Materials merchants sell (threads, dyes, vials, flux, and whatever you've seen a merchant sell in unlimited
supply) are marked "(vendor)". In the advanced options you choose who's asked for them: your own alts (on by
default), direct requests and guild and friends (both off: you buy them). A direct request that leaves them out
shows the person it's for their gold value instead, once you've seen the price at a merchant.

## Who gets your materials first

Everything you could send (your other characters' lists, and guild members' and friends' if you use them)
is one list in this order: **direct requests to you** > your characters in this guild > your other
characters > friends in your guild > friends outside it > **guild leaders** (the ranks you pick: guild
master and officers unless you choose others) > others in your guild > others. If your guild's ranks move
(a rank inserted above one you picked), you're warned and asked to follow the names or pick again. Within each group the newest request goes first (or the oldest: your choice). Each group is
accepted or not by default (Options page), and you can accept, skip or move any one request
(`/sop requests`). Your bags are shared out down the list, and the mailbox and trade buttons send exactly
that, so with too few materials the request you care about most gets them. `/sop requests` shows what
you'd send, not what you have.

Your own list works the same way: its order is its priority (`/sop move <n> <position>`), so materials that
arrive without being earmarked fill the first entries first.

## The requests window

`/sop` (or `/sop window`, a keybinding, or **Open requests window** in the Options page) has tabs along the
bottom:

- **Your requests:** this character's list in priority order. Drag a row (a gold line shows where it lands) or
  use its arrows. Each row shows the recipe's icon, whether it's ready to craft (and for whom), and each
  material as its icon with have/need counts. When you can craft one, **Craft** makes one and **Craft N** makes
  all you can, like the profession window's Create All. Each row also has a count box, **For...** (make it a
  direct request, or not), **Done** (one is done without crafting it here) and, on a direct request still waiting,
  **Paid** (they paid another way, so your own materials count for it). Right-click a row for **Crafted by**
  (another of your characters), **For a player...**, **Done** and **Remove**; **Send list to...** and **Clear list...**
  (asks first) sit at the bottom of the tab.
- **Alts** and **Others** (or **Guild** and **Friends**, an advanced option): checklists in the order you'd
  send. Ticked is accepted. Badges say whether a request is **Direct** to you, from a **Friend**, the **Guild** or
  an **Alt**. The counts are what you'd send of what's still needed, not what you have.

## Guild and friends (optional)

Switch it on in the Options page (Guild and friends; friends and how often are under Show advanced options) or with `/sop sharing`:

- **Share my list with my guild / with online friends:** what your crafters still need goes out at login, every
  few minutes (5 to 60, your choice) and when you click **Share now** (or type `/sop share`). `/sop push <name>` sends it
  to one player.
- **Use lists guild members and friends share:** their needs show on your tooltips ("Needed by *name* (shared)
  for *recipe*: 5") and bag slots, and the trade and mailbox fill buttons offer them. Lists arrive silently,
  only from your guild and your friends, and only lists of your own faction and ruleset count, since those are
  the players you can trade and mail.

**Fill trade:** open a trade with a crafter whose list you use, and a **Fill trade** button beside the trade
window puts exactly what they still need in your trade slots (also `/sop trade` or a keybinding). You check
it and click Trade yourself.

**Fill letter:** at a mailbox, a **Fill letter** button attaches what a guild member's or friend's crafter still
needs and fills in the letter (also `/sop fill` or a keybinding). You check it and click Send. Letters to your
own characters keep their one-click send.

Nothing is ever traded or mailed to anyone without your click.

<!-- feature-status:start -->
## Feature status

### Released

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

<!-- feature-status:end -->

## Commands

| Command | What it does |
| --- | --- |
| `/sop` | the requests window (also `/sop window`) |
| `/sop list` | the crafting list and what each recipe still needs, in chat |
| `/sop settings` (or `options`) | the Options page (also Esc > Options > AddOns, and the Standing Orders hub): chat logging, tooltip lines, bag-slot marks, guild and friends |
| `/sop add [count] [recipe name]` | add the recipe shown in the profession window, or one by name |
| `/sop count <n> <count>` | change how many of entry n to craft |
| `/sop for <n> <character>` | entry n is crafted by another of your characters |
| `/sop mail` | at a mailbox, send the next letter of crafting materials (one letter per use) |
| `/sop remove <n>`, `/sop clear` | take entries off the list (or right-click **Crafting list** in the profession window) |
| `/sop log off`, `basic`, `verbose` | how much the addon logs to chat: off (the default), basic (routine lines) or verbose (debugging detail). Results, warnings and replies always show. Your choice is saved and kept. |
| `/sop sharing`; `/sop sharing guild on` (or `friends`, `use`; `off` to stop); `/sop sharing every <minutes>` | the guild and friends settings, one per line |
| `/sop trade` | in a trade: put in what that crafter still needs (you click Trade) |
| `/sop fill` | at a mailbox: fill a letter for a guild member's or friend's crafter (you click Send) |
| `/sop share` (or `sync`), `/sop push <name>` | send your list now (and ask for theirs); send it to one player |
| `/sop requests`, `accept <n> on` (or `off`, `default`), `move <n> <position>`, `order newest` (or `oldest`), `reset` | the requests you help with, in order, and what your bags cover |
| `/sop ranks`, `/sop ranks <n> on` (or `off`), `/sop ranks follow` | which guild ranks count as guild leaders |
| `/sop move <n> <position>` | reorder your own list (its order is its priority) |
| `/sop done <n>`, `/sop paid <n>` | one of entry n is done without a craft; a direct request was paid another way (both also buttons on the window's rows) |
| `/sop request <n> <player>` | make entry n a direct request for that player (`none` to undo) |
| `/sop demo` (`next`, `back`, `off`, `list`, or a step's name) | a two-minute tour of every feature with made-up lists; the windows say DEMO, and nothing is mailed, traded, crafted, shared or saved |
| `/sop whatsnew` | what's new in this version, with a button for the tour |
| `/sop help` (or `?`) | every command, one line each |
| `/sop status`, `/sop test`, `/sop debug` | status, self-tests, verbose logging on (and back to your level) |

### Every action, more than one way

| Action | Ways |
| --- | --- |
| Add a recipe | **Crafting list** button · `/sop add` · keybinding |
| Take a recipe off | right-click **Crafting list** · `/sop remove <n>` |
| Mail the next letter (one per press) | mailbox button · `/sop mail` · keybinding · macro `/click StandingOrdersProfessionalMailButton` |
| See the list | `/sop` · keybinding · the count in `/sop settings` |
| See what's needed | tooltip line · bag-slot mark |

Keybindings are under Options > Keybindings > AddOns > Standing Orders: Professional.

Characters are known once they've logged in with the addon enabled. Mail can't cross realms or
factions, so the list is kept per Forever ruleset and faction.

<!-- feature-status:start -->
## Feature status

### Released

- **Demo tour:** `/sop demo` walks you through every feature with made-up crafting lists in the real windows, step by step (Back, Next, End tour). Nothing is mailed, traded, crafted, shared or saved while it runs, and the windows say DEMO.
- **Welcome and What's new:** a small popup once after a fresh install or an update, with the highlights since the version you last saw and a Take the tour button. `/sop whatsnew` shows it again.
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

<!-- feature-status:end -->
