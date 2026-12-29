// Puts the cover and screenshots beside this file on a game's page, as the site's admin, in place of the ones that are there.
// With "cover" or "screenshots" at the end, only those. Run in the convex/ folder of a devslistened checkout with .env.production: node --env-file=.env.production <path>/set-pictures.mjs super-karting-gp [cover|screenshots] (Node 22 or newer)
import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const here = dirname(fileURLToPath(import.meta.url)); const slug = process.argv[2];
const cli = (...args) => { const out = execFileSync("npx", ["convex", "run", "--prod", "--typecheck", "disable", "--codegen", "disable", ...args], { encoding: "utf8", stdio: ["ignore", "pipe", "inherit"] }).trim(); return out ? JSON.parse(out) : null; };
const admins = cli("--inline-query", 'return (await ctx.db.query("users").take(50)).filter((u) => u.isAdmin).map((u) => u.tokenIdentifier)');
if (admins.length !== 1) throw new Error(`Expected one admin, found ${admins.length}`);
const [issuer, subject] = admins[0].split("|"); const identity = JSON.stringify({ issuer, subject, tokenIdentifier: admins[0] });
const as = (name, args) => cli("--identity", identity, name, JSON.stringify(args));
const row = () => cli("--inline-query", `const g = await ctx.db.query("games").withIndex("by_slug", (q) => q.eq("slug", ${JSON.stringify(slug)})).unique(); return g && { id: g._id, name: g.name, cover: g.coverId ?? null, coverFiles: g.coverFiles ?? null, shots: g.screenshotIds, isHeld: g.isHeld ?? null }`);
const before = row(); if (!before) throw new Error(`No game at ${slug}`); console.log("before", JSON.stringify(before));
const send = async (file) => {
  const url = as("media:uploadUrl", { gameId: before.id });
  const sent = await fetch(url, { method: "POST", headers: { "content-type": file.endsWith(".mp4") ? "video/mp4" : "image/avif" }, body: readFileSync(file) });
  if (!sent.ok) throw new Error(`${file}: upload answered ${sent.status}`);
  return url.split("/").pop();
};
const put = async (file, kind) => {
  const result = as("media:attach", { gameId: before.id, key: await send(file), as: kind }); if (!result.ok) throw new Error(result.problem);
  console.log(kind, file.split("/").pop());
};
const only = process.argv[3];
const files = {};
if (only !== "screenshots") {
for (const name of ["still.avif", "thumb.avif", "small.mp4", "large.mp4"]) { files[name.split(".")[0]] = await send(join(here, "cover", name)); console.log("sent", name); }
as("media:attachMovingCover", { gameId: before.id, ...files }); console.log("cover on");
}
if (only === "cover") { console.log("after", JSON.stringify(row())); process.exit(); }
for (const name of readdirSync(join(here, "screenshots")).filter((n) => n.endsWith(".avif")).sort()) await put(join(here, "screenshots", name), "screenshot");
for (const key of before.shots) as("media:detach", { gameId: before.id, key });
console.log("after", JSON.stringify(row()));
