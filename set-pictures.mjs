// Puts the cover and screenshots beside this file on a game's page, as the site's admin, in place of the ones that are there.
// Run in the convex/ folder of a devslistened checkout with .env.production: node --env-file=.env.production <path>/set-pictures.mjs kerb-weight (Node 22 or newer)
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
const row = () => cli("--inline-query", `const g = await ctx.db.query("games").withIndex("by_slug", (q) => q.eq("slug", ${JSON.stringify(slug)})).unique(); return g && { id: g._id, name: g.name, cover: g.coverId ?? null, shots: g.screenshotIds, isHeld: g.isHeld ?? null }`);
const before = row(); if (!before) throw new Error(`No game at ${slug}`); console.log("before", JSON.stringify(before));
const put = async (file, kind) => {
  const url = as("media:uploadUrl", { gameId: before.id });
  const sent = await fetch(url, { method: "POST", headers: { "content-type": "image/avif" }, body: readFileSync(file) });
  if (!sent.ok) throw new Error(`${file}: upload answered ${sent.status}`);
  const result = as("media:attach", { gameId: before.id, key: url.split("/").pop(), as: kind }); if (!result.ok) throw new Error(result.problem);
  console.log(kind, file.split("/").pop());
};
await put(join(here, "cover.avif"), "cover");
for (const name of readdirSync(join(here, "screenshots")).filter((n) => n.endsWith(".avif")).sort()) await put(join(here, "screenshots", name), "screenshot");
for (const key of before.shots) as("media:detach", { gameId: before.id, key });
console.log("after", JSON.stringify(row()));
