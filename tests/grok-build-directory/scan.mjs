// Runs the directory's scanner against a local checkout. The scanner reads
// GitHub over HTTP, so this answers its requests from local files.
//
// Usage: tsx scan.mjs <path to scanner github.ts> <project root>

import { execFileSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const [scannerPath, projectRoot] = process.argv.slice(2);

// Like GitHub's file tree, git lists a symlink as one entry and does not
// descend into it.
const files = execFileSync(
  "git",
  ["ls-files", "--cached", "--others", "--exclude-standard"],
  { cwd: projectRoot, encoding: "utf8" },
)
  .split("\n")
  .filter((path) => path && existsSync(join(projectRoot, path)));

globalThis.fetch = async (url) => {
  const { hostname, pathname } = new URL(url);
  if (hostname === "api.github.com" && pathname.includes("/git/trees/")) {
    return Response.json({ tree: files.map((path) => ({ path, type: "blob" })) });
  }
  if (hostname === "raw.githubusercontent.com") {
    const path = decodeURIComponent(pathname.split("/HEAD/")[1] ?? "");
    if (files.includes(path)) {
      return new Response(readFileSync(join(projectRoot, path)));
    }
  }
  return new Response("", { status: 404 });
};

const { parseGitHubPlugin } = await import(pathToFileURL(scannerPath).href);

let components;
try {
  ({ components } = await parseGitHubPlugin(
    "https://github.com/andonimichael/arxitect",
    { repoMeta: null },
  ));
} catch (error) {
  console.error(`Scan failed: ${error.message}`);
  process.exit(1);
}

const pluginRoot = join(projectRoot, "plugins/arxitect");
const expected = [
  ...readdirSync(join(pluginRoot, "skills")).map((name) => `skill:${name}`),
  ...readdirSync(join(pluginRoot, "agents")).map(
    (name) => `agent:${name.replace(/\.md$/, "")}`,
  ),
].filter((name) => !name.includes(":."));

const found = new Set(components.map(({ type, slug }) => `${type}:${slug}`));
const missing = expected.filter((name) => !found.has(name));

for (const name of found) console.log(`Found ${name}`);
if (missing.length > 0) {
  console.error(`Scanner did not find: ${missing.join(", ")}`);
  process.exit(1);
}
console.log(`Scanner found all ${expected.length} skills and agents`);
