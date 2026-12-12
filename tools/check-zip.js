// Checks a release zip before it's uploaded (the pipeline's verifyPackage stage), on Windows and on Linux CI:
//   node tools/check-zip.js dist/StandingOrders_Professional-1.2.0.zip [--version 1.2.0]
// One top-level StandingOrders_Professional/ folder, the .toc's version filled in (not @project-version@), every
// file the .toc lists, LICENSE.txt, and no dev files (Tests/, tools/, docs/, scripts). Exits 0 when the zip is good.
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const NAME = "StandingOrders_Professional";
const args = process.argv.slice(2);
const zip = args.find((a) => !a.startsWith("--") && args[args.indexOf(a) - 1] !== "--version");
const want = args.includes("--version") ? args[args.indexOf("--version") + 1] : null;
if (!zip || !fs.existsSync(zip)) { console.log("usage: node tools/check-zip.js <zip> [--version x.y.z]"); process.exit(2); }

const dir = fs.mkdtempSync(path.join(os.tmpdir(), "sop-zip-"));
const problems = [];
try {
  // Windows' own tar.exe (bsdtar) reads zip files; GNU tar (Git Bash, Linux CI) doesn't, so elsewhere use unzip.
  if (process.platform === "win32") {
    execFileSync(path.join(process.env.SystemRoot || "C:\\Windows", "System32", "tar.exe"), ["-xf", path.resolve(zip), "-C", dir]);
  } else execFileSync("unzip", ["-q", path.resolve(zip), "-d", dir]);
  const top = fs.readdirSync(dir);
  if (top.length !== 1 || top[0] !== NAME) problems.push("top level is [" + top.join(", ") + "], not just " + NAME + "/");
  const addon = path.join(dir, NAME);
  const tocPath = path.join(addon, NAME + ".toc");
  if (!fs.existsSync(tocPath)) throw new Error("no " + NAME + "/" + NAME + ".toc");
  const toc = fs.readFileSync(tocPath, "utf8");
  const version = (toc.match(/^## Version:\s*(.+)$/m) || [])[1]?.trim();
  if (!version || version.includes("@project-version@")) problems.push("the .toc's version wasn't filled in: " + version);
  else if (want && version.replace(/^v/, "") !== want) problems.push(`.toc version ${version}, expected ${want}`);
  const listed = toc.split(/\r?\n/).filter((l) => l.trim() && !l.startsWith("#")).map((l) => l.trim().replace(/\\/g, "/"));
  for (const f of listed) if (!fs.existsSync(path.join(addon, f))) problems.push("missing " + f);
  if (!fs.existsSync(path.join(addon, "LICENSE.txt"))) problems.push("missing LICENSE.txt");
  const all = [];
  const walk = (d, rel) => fs.readdirSync(d, { withFileTypes: true }).forEach((e) =>
    e.isDirectory() ? walk(path.join(d, e.name), rel + e.name + "/") : all.push(rel + e.name));
  walk(addon, "");
  const dev = all.filter((f) => /^(Tests|tools|docs|dist|\.devroutine)\//.test(f) || /\.(ps1|md|js|json)$/i.test(f) || /^\./.test(f));
  if (dev.length) problems.push("dev files: " + dev.join(", "));
  // The demo's screenshot mode hides the DEMO marker: dev builds only, never in a zip.
  if (all.includes("DemoShots.lua")) problems.push("DemoShots.lua shipped (the demo's dev-only screenshot mode)");
  if (/do-not-package/.test(toc)) problems.push("the .toc still has its #@do-not-package@ block");
  console.log(`${zip}: ${all.length} files, version ${version}`);
} catch (e) {
  problems.push(e.message);
} finally {
  fs.rmSync(dir, { recursive: true, force: true });
}
for (const p of problems) console.log("FAIL  " + p);
console.log(problems.length ? "RED: the zip isn't ready" : "GREEN: the zip is ready to upload");
process.exit(problems.length ? 1 : 0);
