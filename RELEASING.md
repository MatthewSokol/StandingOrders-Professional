# Releasing Standing Orders: Professional

Versions are plain `X.Y.Z`; tags are lightweight `vX.Y.Z` on main, pushed by name only. Betas before the first full
release are `0.x`; the first full release is always `1.0.0` (make `candidate 1.0.0` from the same code, ship it as a
Beta, then promote it). Old tags like `v0.1.0-beta1` stay as they are and are skipped when finding the last release.

**Pushing a tag uploads it:** `.github/workflows/release.yml` runs `node tools/run.js`, builds the zip with
`release.ps1`, checks it with `tools/check-zip.js` and uploads it to CurseForge project 1840688 (from the TOC's
`X-Curse-Project-ID`) with `tools/cf-upload.js`. A branch push that touches those files, or a manual run, is a dry
run. Repository variables: `CF_GAME_VERSION=1.60.1` (WoW Forever) and `CF_RELEASE_TYPE=beta`; the `CF_API_KEY`
secret is yours to add. CurseForge's GitHub packaging webhook must stay disconnected (one uploader only). The run
summary says when to paste the description (`docs/curseforge-description.md`, made from the README by `tools/cf-description.js`) or upload images by hand, since the API can't.

**Beta, then promote:** every candidate ships as a **Beta** (`CF_RELEASE_TYPE` stays `beta`), pushed by Claude once
its `[beta]` rows in `TESTING.md` pass (your standing OK, unless the check shows a blocking bug). A Beta reaches only
players who opt in (CurseForge app or WowUp: the addon's release type or channel set to Beta). After each upload the
workflow makes a GitHub prerelease for the tag with the zip and a `CurseForge file: <id>` line, since CurseForge's API
can't list a project's files. **Promoting** that Beta to Release needs your go-ahead, and keeps the same file and
version: `gh workflow run promote.yml -f version=x.y.z -f dry_run=false` (`.github/workflows/promote.yml`) finds the
id in the GitHub release, switches the CurseForge file to Release (`tools/cf-promote.js`, the upload API's
`update-file`) and marks the GitHub release as a full release. Its default dry run only finds the id and checks the
token.
