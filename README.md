# Standing Orders: Professional

A WoW Forever addon (interface 16001) in the **Standing Orders** suite: an account-wide **crafting list**.
Put a recipe on the list on the character who'll craft it, and your other characters see which of
their materials the crafter still lacks and mail exactly that, one click per letter.

> You want a Mooncloth Robe on your tailor, who has no Felcloth or Mooncloth. Add the robe from the
> profession window. Your other characters now see "Needed by *your tailor* for Mooncloth Robe: 8 of 8"
> on their Felcloth, and at a mailbox one click sends exactly the next 8 Felcloth and 6 Runecloth to
> the tailor.

## Features

- **Crafting list** (account-wide): a **Crafting list** button next to Create in the profession window adds
  the recipe shown, with the count from the craft-count box. `/sop add [count] [recipe name]` does the same.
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
  are never mailed. With **Standing Orders: Mail**, use Professional's button for crafting materials;
  `StandingOrdersProfessional:GetMailNeeds()` is there for Mail to pick them up later.

## Commands

| Command | What it does |
| --- | --- |
| `/sop` | the crafting list and what each recipe still needs |
| `/sop settings` (or `options`) | the settings window: chat logging, tooltip lines, bag-slot marks |
| `/sop add [count] [recipe name]` | add the recipe shown in the profession window, or one by name |
| `/sop count <n> <count>` | change how many of entry n to craft |
| `/sop for <n> <character>` | entry n is crafted by another of your characters |
| `/sop remove <n>`, `/sop clear` | take entries off the list |
| `/sop log off`, `basic`, `verbose` | how much the addon logs to chat: off (the default in releases), basic (routine lines) or verbose (debugging detail). Results, warnings and replies always show. |
| `/sop status`, `/sop test`, `/sop debug` | status, self-tests, verbose logging on/off |

Characters are known once they've logged in with the addon enabled. Mail can't cross realms or
factions, so the list is kept per realm and faction.
