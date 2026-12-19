A WoW Forever addon (interface 16001) in the **Standing Orders** suite: an account-wide **crafting list**. Put a recipe on the list on the character who'll craft it, and your other characters see which of their materials the crafter still lacks and mail exactly that, one click per letter.

> You want a Mooncloth Robe on your tailor, who has no Felcloth or Mooncloth. Add the robe from the profession window. Your other characters now see "Needed by _your tailor_ for Mooncloth Robe: 8 of 8" on their Felcloth, and at a mailbox one click sends exactly the next 8 Felcloth and 6 Runecloth to the tailor.

## What makes this crafting list different

*   **Your alts know what's wanted, and by whom.** Every needed material gets a tooltip line naming the crafter, the recipe and how many are still missing, plus a mark on the bag slot. You don't have to look anything up.
*   **It sends the next few, not the whole stack.** Each letter carries exactly the count still missing, with stacks split to fit, so your other characters keep the rest.
*   **Nothing gets sent twice.** Letters on their way and mail waiting in the crafter's mailbox count as delivered, so two alts don't both send the same Felcloth.
*   **It plans one step back.** If the crafter can make a reagent (Mooncloth from Felcloth), your alts are asked for what goes into it, after the crafter's own Mooncloth is used.
*   **Small and focused.** No auction pricing, no desktop app and no account: a list, its needs and one mail button. It never mails anything Standing Orders: Custodian protects, and it uses Forever's full names with surnames.

## Features

*   **Crafting list** (account-wide): a **Crafting list** button next to Create in the profession window adds the recipe shown, with the count from the small box beside it (any number, even with none of the materials yet). `/sop add [count] [recipe name]` does the same.
*   **One level of sub-crafts:** a reagent the crafter can make (Mooncloth from Felcloth) is expanded, so alts are asked for Felcloth. Mooncloth the crafter already has is used first.
*   **Needs** = needed − what the crafter has (bags, the bank once it's been opened, the mailbox) − what's already on the way. They count down as letters go out and as the crafter crafts.
*   **Automarking:** a tooltip line on every needed item, in any bag addon ("Needed by _crafter_ for _recipe_: 3 of 10"), and a small mailbox mark on Blizzard's bag slots.
*   **One-click mail:** at a mailbox on another character, a button beside the mail window attaches the needed materials for one crafter (splitting stacks to the exact count) and sends that one letter. Nothing is ever sent without your click, and nothing is ever bought.
*   Works on its own. With **Standing Orders: Custodian**, items it protects (Confirm, Locked, Always on me) are never mailed. With **Standing Orders: Mail**, once it shows the crafting-materials buttons, Professional's own mail buttons step aside; `/sop mail`, `/sop fill` and the keybindings keep working.

## Direct requests

Crafting something for someone who brings the materials? Target them and **Shift-click** Crafting list (or `/sop request <n> <player>` for an entry already on the list). It's shared with them as a request to them. Only materials from other players pay for it: your own stock and your alts' letters never do, and what they send is set aside for it. When their materials reach you (by mail or trade) it moves to **Ready to craft** in `/sop list`, with who it's for and who sent the materials ("completed by _their alt_, for _them_").

## Bars or ore

A crafter with Mining takes ore for the bars a recipe needs (copper, tin, silver, iron, gold, mithril, truesilver, thorium; dark iron at 8 ore a bar). Ore they already have counts, rows say "or Copper Ore" (or whichever ore it takes), and your other characters send bars first, then ore for the rest. A crafter without Mining is only sent bars.

## Vendor materials

Materials merchants sell (threads, dyes, vials, flux, and whatever you've seen a merchant sell in unlimited supply) are marked "(vendor)". In the advanced options you choose who's asked for them: your own alts (on by default), direct requests and guild and friends (both off: you buy them). A direct request that leaves them out shows the person it's for their gold value instead, once you've seen the price at a merchant.

## Who gets your materials first

Everything you could send (your other characters' lists, and guild members' and friends' if you use them) is one list in this order: **direct requests to you** > your characters in this guild > your other characters > friends in your guild > friends outside it > **guild leaders** (the ranks you pick: guild master and officers unless you choose others) > others in your guild > others. If your guild's ranks move (a rank inserted above one you picked), you're warned and asked to follow the names or pick again. Within each group the newest request goes first (or the oldest: your choice). Each group is accepted or not by default (Options page), and you can accept, skip or move any one request (`/sop requests`). Your bags are shared out down the list, and the mailbox and trade buttons send exactly that, so with too few materials the request you care about most gets them. `/sop requests` shows what you'd send, not what you have.

Your own list works the same way: its order is its priority (`/sop move <n> <position>`), so materials that arrive without being earmarked fill the first entries first.

## The requests window

`/sop` (or `/sop window`, a keybinding, or **Open requests window** in the Options page) has tabs along the bottom:

*   **Your requests:** this character's list in priority order. Drag a row (a gold line shows where it lands) or use its arrows. Each row shows the recipe's icon, whether it's ready to craft (and for whom), and each material as its icon with have/need counts. When you can craft one, **Craft** makes one and **Craft N** makes all you can, like the profession window's Create All. Each row also has a count box, **For…** (make it a direct request, or not), **Done** (one is done without crafting it here) and, on a direct request still waiting, **Paid** (they paid another way, so your own materials count for it). Right-click a row for **Crafted by** (another of your characters), **For a player…**, **Done** and **Remove**; **Send list to…** and **Clear list…** (asks first) sit at the bottom of the tab.
*   **Alts** and **Others** (or **Guild** and **Friends**, an advanced option): checklists in the order you'd send. Ticked is accepted. Badges say whether a request is **Direct** to you, from a **Friend**, the **Guild** or an **Alt**. The counts are what you'd send of what's still needed, not what you have.

## Guild and friends (optional)

Switch it on in the Options page (Guild and friends; friends and how often are under Show advanced options) or with `/sop sharing`:

*   **Share my list with my guild / with online friends:** what your crafters still need goes out at login, every few minutes (5 to 60, your choice) and when you click **Share now** (or type `/sop share`). `/sop push <name>` sends it to one player.
*   **Use lists guild members and friends share:** their needs show on your tooltips ("Needed by _name_ (shared) for _recipe_: 5") and bag slots, and the trade and mailbox fill buttons offer them. Lists arrive silently, only from your guild and your friends, and only lists of your own faction and ruleset count, since those are the players you can trade and mail.

**Fill trade:** open a trade with a crafter whose list you use, and a **Fill trade** button beside the trade window puts exactly what they still need in your trade slots (also `/sop trade` or a keybinding). You check it and click Trade yourself.

**Fill letter:** at a mailbox, a **Fill letter** button attaches what a guild member's or friend's crafter still needs and fills in the letter (also `/sop fill` or a keybinding). You check it and click Send. Letters to your own characters keep their one-click send.

Nothing is ever traded or mailed to anyone without your click.

## Commands

| Command                                                                                                                                                                                                                        | What it does                                                                                                                                                                       |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| <code>/sop</code>                                                                                                                                                                                                              | the requests window (also <code>/sop window</code>)                                                                                                                                |
| <code>/sop list</code>                                                                                                                                                                                                         | the crafting list and what each recipe still needs, in chat                                                                                                                        |
| <code>/sop settings</code> (or <code>options</code>)                                                                                                                                                                           | the Options page (also Esc &gt; Options &gt; AddOns, and the Standing Orders hub): chat logging, tooltip lines, bag-slot marks, guild and friends                                  |
| <code>/sop add [count] [recipe name]</code>                                                                                                                                                                                    | add the recipe shown in the profession window, or one by name                                                                                                                      |
| <code>/sop count &lt;n&gt; &lt;count&gt;</code>                                                                                                                                                                                | change how many of entry n to craft                                                                                                                                                |
| <code>/sop for &lt;n&gt; &lt;character&gt;</code>                                                                                                                                                                              | entry n is crafted by another of your characters                                                                                                                                   |
| <code>/sop mail</code>                                                                                                                                                                                                         | at a mailbox, send the next letter of crafting materials (one letter per use)                                                                                                      |
| <code>/sop remove &lt;n&gt;</code>, <code>/sop clear</code>                                                                                                                                                                    | take entries off the list (or right-click <strong>Crafting list</strong> in the profession window)                                                                                 |
| <code>/sop log off</code>, <code>basic</code>, <code>verbose</code>                                                                                                                                                            | how much the addon logs to chat: off (the default), basic (routine lines) or verbose (debugging detail). Results, warnings and replies always show. Your choice is saved and kept. |
| <code>/sop sharing</code>; <code>/sop sharing guild on</code> (or <code>friends</code>, <code>use</code>; <code>off</code> to stop); <code>/sop sharing every &lt;minutes&gt;</code>                                           | the guild and friends settings, one per line                                                                                                                                       |
| <code>/sop trade</code>                                                                                                                                                                                                        | in a trade: put in what that crafter still needs (you click Trade)                                                                                                                 |
| <code>/sop fill</code>                                                                                                                                                                                                         | at a mailbox: fill a letter for a guild member's or friend's crafter (you click Send)                                                                                              |
| <code>/sop share</code> (or <code>sync</code>), <code>/sop push &lt;name&gt;</code>                                                                                                                                            | send your list now (and ask for theirs); send it to one player                                                                                                                     |
| <code>/sop requests</code>, <code>accept &lt;n&gt; on</code> (or <code>off</code>, <code>default</code>), <code>move &lt;n&gt; &lt;position&gt;</code>, <code>order newest</code> (or <code>oldest</code>), <code>reset</code> | the requests you help with, in order, and what your bags cover                                                                                                                     |
| <code>/sop ranks</code>, <code>/sop ranks &lt;n&gt; on</code> (or <code>off</code>), <code>/sop ranks follow</code>                                                                                                            | which guild ranks count as guild leaders                                                                                                                                           |
| <code>/sop move &lt;n&gt; &lt;position&gt;</code>                                                                                                                                                                              | reorder your own list (its order is its priority)                                                                                                                                  |
| <code>/sop done &lt;n&gt;</code>, <code>/sop paid &lt;n&gt;</code>                                                                                                                                                             | one of entry n is done without a craft; a direct request was paid another way (both also buttons on the window's rows)                                                             |
| <code>/sop request &lt;n&gt; &lt;player&gt;</code>                                                                                                                                                                             | make entry n a direct request for that player (<code>none</code> to undo)                                                                                                          |
| <code>/sop help</code> (or <code>?</code>)                                                                                                                                                                                     | every command, one line each                                                                                                                                                       |
| <code>/sop status</code>, <code>/sop test</code>, <code>/sop debug</code>                                                                                                                                                      | status, self-tests, verbose logging on (and back to your level)                                                                                                                    |

### Every action, more than one way

| Action                               | Ways                                                                                                                  |
| ------------------------------------ | --------------------------------------------------------------------------------------------------------------------- |
| Add a recipe                         | <strong>Crafting list</strong> button · <code>/sop add</code> · keybinding                                            |
| Take a recipe off                    | right-click <strong>Crafting list</strong> · <code>/sop remove &lt;n&gt;</code>                                       |
| Mail the next letter (one per press) | mailbox button · <code>/sop mail</code> · keybinding · macro <code>/click StandingOrdersProfessionalMailButton</code> |
| See the list                         | <code>/sop</code> · keybinding · the count in <code>/sop settings</code>                                              |
| See what's needed                    | tooltip line · bag-slot mark                                                                                          |

Keybindings are under Options > Keybindings > AddOns > Standing Orders: Professional.

Characters are known once they've logged in with the addon enabled. Mail can't cross realms or factions, so the list is kept per Forever ruleset and faction.
