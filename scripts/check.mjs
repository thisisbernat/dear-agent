#!/usr/bin/env node
// Checks the skill limits in skills/dear-agent/SKILL-MECHANICS.md and every link in the
// repo's Markdown files. Pass --offline to skip external links.
import { execFileSync } from "node:child_process";
import { existsSync, readFileSync, readdirSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

process.chdir(resolve(dirname(fileURLToPath(import.meta.url)), ".."));
const offline = process.argv.includes("--offline");
const errors = [];
const warnings = [];

// New files count before they are committed; ignored ones don't. Eval cases are test data.
const files = execFileSync("git", ["ls-files", "-co", "--exclude-standard", "*.md"], { encoding: "utf8" })
  .split("\n")
  .filter((f) => f && existsSync(f) && !f.startsWith("evals/"));
const read = (f) => readFileSync(f, "utf8");
const lineCount = (text) => text.trimEnd().split("\n").length;
const withoutFences = (text) => text.replace(/^```[\s\S]*?^```/gm, "");
const linkTargets = (text) => [...withoutFences(text).matchAll(/\]\(([^)\s]+)\)/g)].map((m) => m[1]);

// GitHub's heading anchors: lower case, punctuation dropped, spaces to hyphens.
const anchors = (f) =>
  [...withoutFences(read(f)).matchAll(/^#{1,6} +(.+)$/gm)].map((m) =>
    m[1].trim().toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, "").replace(/\s/g, "-"),
  );

// Skill limits
const skills = ["skills", ".claude/skills"].flatMap((root) =>
  readdirSync(root, { withFileTypes: true })
    .filter((d) => d.isDirectory())
    .map((d) => [root, d.name]),
);
for (const [root, folder] of skills) {
  const dir = join(root, folder);
  const file = join(dir, "SKILL.md");
  if (!existsSync(file)) {
    errors.push(`${dir}: no SKILL.md`);
    continue;
  }
  const match = read(file).match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/);
  if (!match) {
    errors.push(`${file}: no frontmatter on line 1`);
    continue;
  }
  const [, frontmatter, body] = match;
  const field = (key) => frontmatter.match(new RegExp(`^${key}: *(.+)$`, "m"))?.[1].trim() ?? "";
  const name = field("name");
  const description = field("description");
  if (!/^[a-z0-9-]{1,64}$/.test(name)) errors.push(`${file}: name must be 1-64 lower-case letters, numbers or hyphens`);
  if (name !== folder) errors.push(`${file}: name "${name}" differs from its folder "${folder}"`);
  if (!description || /^[|>]/.test(description)) errors.push(`${file}: description must be on one line and not empty`);
  if (description.length > 1024) errors.push(`${file}: description is ${description.length} characters (limit 1,024)`);
  if (/<[^>]+>/.test(description)) errors.push(`${file}: description contains an XML tag`);
  if (lineCount(body) >= 500) errors.push(`${file}: body is ${lineCount(body)} lines (limit: under 500)`);

  const linked = linkTargets(body).map((t) => t.split("#")[0]);
  for (const ref of files.filter((f) => f.startsWith(`${dir}/`) && f !== file)) {
    if (!linked.includes(ref.slice(dir.length + 1))) errors.push(`${ref}: not linked from ${file}`);
    const text = read(ref);
    if (lineCount(text) > 100 && !/^#+ .*contents/im.test(text.split("\n").slice(0, 20).join("\n")))
      errors.push(`${ref}: over 100 lines without a table of contents at the top`);
  }
}

// Links
const external = new Map();
for (const file of files) {
  const text = withoutFences(read(file));
  for (const target of linkTargets(text)) {
    if (/^[a-z]+:/i.test(target)) continue;
    const [path, anchor] = target.split("#");
    const resolved = path ? join(dirname(file), path) : file;
    if (!existsSync(resolved)) errors.push(`${file}: broken link ${target}`);
    else if (anchor && resolved.endsWith(".md") && !anchors(resolved).includes(anchor))
      errors.push(`${file}: no heading for ${target}`);
  }
  for (const [raw] of text.matchAll(/https?:\/\/[^\s)`"'<>]+(<?)/g)) {
    if (raw.endsWith("<")) continue; // a template such as docs/en/<topic>.md
    const url = raw.replace(/[.,;:]+$/, "").split("#")[0];
    external.set(url, [...(external.get(url) ?? []), file]);
  }
}

async function status(url) {
  let last;
  for (let attempt = 0; attempt < 3; attempt++) {
    if (attempt) await new Promise((r) => setTimeout(r, 2000 * attempt));
    try {
      const res = await fetch(url, { signal: AbortSignal.timeout(20_000) });
      await res.body?.cancel();
      last = res.status;
      if (res.ok || last === 404 || last === 410) return last;
    } catch (error) {
      last = error.cause?.code ?? error.name;
    }
  }
  return last;
}

if (!offline) {
  await Promise.all(
    [...external].map(async ([url, from]) => {
      const result = await status(url);
      const where = `${[...new Set(from)].join(", ")}: ${url} returned ${result}`;
      // Only a missing page fails: a site that blocks or throttles CI says nothing about the link.
      if (result === 404 || result === 410 || result === "ENOTFOUND") errors.push(where);
      else if (typeof result !== "number" || result >= 400) warnings.push(where);
    }),
  );
}

for (const w of warnings) console.warn(`warning: ${w}`);
for (const e of errors) console.error(`error: ${e}`);
console.log(
  `${skills.length} skills, ${files.length} Markdown files, ` +
    `${offline ? "external links skipped" : `${external.size} external links`}: ${errors.length} errors`,
);
process.exit(errors.length ? 1 : 0);
