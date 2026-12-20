# CurseForge audit

Every change made to this project's CurseForge pages through the browser: the plan, the backup, the approvals, what was done and the review. Append only; entries are kept at least 2 weeks (wow-mod-seo `references/curseforge-ui.md` §5).

## 2026-12-19: gallery, description and listing settings (plan section 13)

- **Plan:** CurseForge update plan page, section 13 (project 1840688):
  - 13.1.1 delete gallery image `window-your-requests-png.png`
  - 13.1.2 delete gallery image `tooltip-png.png`
  - 13.1.3 delete gallery image `profession-window-png.png`
  - 13.1.4 delete gallery image `window-alts-png.png`
  - 13.1.5 delete gallery image `options-png.png`
  - 13.1.6 delete gallery image `options-advanced-png.png`
  - 13.2.1 upload `01 - requests-tour.png`: title "Requests window and demo tour", caption "New here? /sop demo walks you through every feature with made-up lists in the real windows.", featured
  - 13.2.2 upload `02 - profession-window.png`: title "Crafting list button", caption "Add any recipe to your crafting list, any count, even with none of the materials yet."
  - 13.2.3 upload `03 - tooltip.png`: title "Tooltip lines", caption "Your other characters see what's needed, by whom and for what, on the item's tooltip."
  - 13.2.4 upload `04 - window-alts.png`: title "Alts tab", caption "Your alts' requests as a checklist in the order you'd send, with what each still needs."
  - 13.3.1 replace the description with the approved text (17,121 characters; shown as a diff against the live text)
  - 13.4.1 Relations: add Optional dependency Standing Orders: Mail
  - 13.4.2 Relations: add Optional dependency Standing Orders: Custodian
- **Approved:** 13 of 13 rows ticked on the plan page and "Proceed with UI driven update" clicked 2026-12-19 19:01 UTC (ticked content matched each row's hash). Then every row of sections 3-15 was approved in chat: "Ok all are approved, run them all then give me the validation page".
- **Backup:** `docs/curseforge-backup/2026-12-19/`: the live description, gallery (images, titles, captions, featured), relations and general settings as read at 19:55 UTC, before any change.
- **Done (2026-12-19, after the backup above; finished by 20:10 UTC):** signed in and on project 1840688 checked first; then:
  - 13.1.1-13.1.6 deleted 6
  - 13.2.1-13.2.4 uploaded 4; titles, captions, featured read back
  - 13.3.1 description saved; words match after reload
  - 13.4.1-13.4.2 Mail and Custodian as Optional Dependencies; reload lists both
- **Not done:** nothing skipped.
- **Validation:** pending: the validation page, checked in incognito.

## 2026-12-20: GitHub social link and source (plan section 16)

- **Plan:** CurseForge update plan page, section 16 "GitHub links" (project 1840688): General → Social Links → Add Socials → Github: https://github.com/MatthewSokol/StandingOrders-Professional; Source → Source Code: GitHub, https://github.com/MatthewSokol/StandingOrders-Professional; Automatic Packaging stays "No automatic packaging". The repo was private; it was made public 2026-12-20 on the user's go-ahead in chat ("Yes, make public"), after a privacy scan of its files, full history, issues, PRs and every committed image (Windows OCR) found no real names, emails, paths or secrets.
- **Approved:** all 15 rows of section 16 ticked and "Proceed with UI driven update" clicked 2026-12-20 17:58 UTC (ticked content matched each row's hash).
- **Backup:** `docs/curseforge-backup/2026-12-20/links.json`: social links and source settings as read at 17:58 UTC, before the change (no social links; source not public).
- **Done (2026-12-20, finished by 18:07 UTC):** sign-in checked first; social link added and General saved ("Changes saved successfully"); source set to GitHub with the repo URL and saved. Read back: social link GitHub (type 13) https://github.com/MatthewSokol/StandingOrders-Professional; source host GitHub, https://github.com/MatthewSokol/StandingOrders-Professional, no automatic packaging.
- **Not done:** nothing.
- **Validation:** pending: the validation page, checked in incognito.
