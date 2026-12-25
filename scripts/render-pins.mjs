#!/usr/bin/env node
// Render "Featured Repositories" cards that mirror GitHub's native pinned
// repository cards: 16px padding, 6px radius, 14px/600 title, 12px/18px
// description and meta text, GitHub's font stack and dark-theme colours.
//
// Each repo gets two cards, picked by <picture> in the README: pin-X.svg for
// phones and narrow windows, and pin-X-wide.svg, whose intrinsic width matches
// half of the desktop README column, so text renders at true size in both.
// Descriptions wrap natively in the browser via <foreignObject>; the height
// is estimated server-side and equalised per README row like GitHub's grid.
//
// Usage: GITHUB_TOKEN=... node scripts/render-pins.mjs owner repo1 repo2 ...
import { mkdirSync, writeFileSync } from "node:fs";

const VARIANTS = [
  { suffix: "", width: 292 },
  { suffix: "-wide", width: 396 },
];
const PAD = 16;
const TITLE_LH = 21;
const DESC_LH = 18;
const META_LH = 18;
const GAP = 8; // mt-2 between title and description
const META_GAP = 16; // space above the meta row
// Conservative average glyph width for 12px Mona Sans / system UI fonts.
const AVG_CHAR_PX = 6.4;

const [owner, ...repos] = process.argv.slice(2);
const token = process.env.GITHUB_TOKEN;
if (!owner || repos.length === 0 || !token) {
  throw new Error("usage: GITHUB_TOKEN=... render-pins.mjs <owner> <repo...>");
}

const esc = (s) =>
  String(s)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");

const query = `query {${repos
  .map(
    (r, i) => `r${i}: repository(owner: ${JSON.stringify(owner)}, name: ${JSON.stringify(r)}) {
      name description stargazerCount forkCount
      primaryLanguage { name color }
    }`,
  )
  .join("\n")}}`;

const res = await fetch("https://api.github.com/graphql", {
  method: "POST",
  headers: { Authorization: `bearer ${token}`, "Content-Type": "application/json" },
  body: JSON.stringify({ query }),
});
const { data, errors } = await res.json();
if (errors) throw new Error(JSON.stringify(errors));
const items = repos.map((_, i) => data[`r${i}`]);

const countLines = (text, width) => {
  const maxChars = Math.floor((width - 2 * PAD) / AVG_CHAR_PX);
  let lines = 1;
  let len = 0;
  for (const word of text.split(/\s+/).filter(Boolean)) {
    const add = len === 0 ? word.length : word.length + 1;
    if (len + add > maxChars && len > 0) {
      lines += 1;
      len = word.length;
    } else {
      len += add;
    }
  }
  return lines;
};

const heightFor = (repo, width) =>
  PAD +
  TITLE_LH +
  GAP +
  countLines(repo.description || "No description provided", width) * DESC_LH +
  META_GAP +
  META_LH +
  PAD;

const icons = {
  repo: "M2 2.5A2.5 2.5 0 0 1 4.5 0h8.75a.75.75 0 0 1 .75.75v12.5a.75.75 0 0 1-.75.75h-2.5a.75.75 0 0 1 0-1.5h1.75v-2h-8a1 1 0 0 0-.714 1.7.75.75 0 1 1-1.072 1.05A2.495 2.495 0 0 1 2 11.5Zm10.5-1h-8a1 1 0 0 0-1 1v6.708A2.486 2.486 0 0 1 4.5 9h8ZM5 12.25a.25.25 0 0 1 .25-.25h3.5a.25.25 0 0 1 .25.25v3.25a.25.25 0 0 1-.4.2l-1.45-1.087a.249.249 0 0 0-.3 0L5.4 15.7a.25.25 0 0 1-.4-.2Z",
  star: "M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.751.751 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25Zm0 2.445L6.615 5.5a.75.75 0 0 1-.564.41l-3.097.45 2.24 2.184a.75.75 0 0 1 .216.664l-.528 3.084 2.769-1.456a.75.75 0 0 1 .698 0l2.77 1.456-.53-3.084a.75.75 0 0 1 .216-.664l2.24-2.183-3.096-.45a.75.75 0 0 1-.564-.41L8 2.694Z",
  fork: "M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0ZM5 3.25a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Zm6.75.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm-3 8.75a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Z",
};

const svgIcon = (d, fill) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16" fill="${fill}" style="vertical-align:text-bottom;margin-right:4px"><path d="${d}"/></svg>`;

const render = (repo, width, height) => {
  const desc = repo.description || "No description provided";
  const lang = repo.primaryLanguage;
  const meta = [
    lang
      ? `<span style="margin-right:16px"><span style="display:inline-block;width:12px;height:12px;border-radius:50%;background:${esc(lang.color || "#8b949e")};vertical-align:-1px;margin-right:4px"></span>${esc(lang.name)}</span>`
      : "",
    repo.stargazerCount > 0
      ? `<span style="margin-right:16px">${svgIcon(icons.star, "#9198a1")}${repo.stargazerCount}</span>`
      : "",
    repo.forkCount > 0 ? `<span>${svgIcon(icons.fork, "#9198a1")}${repo.forkCount}</span>` : "",
  ].join("");
  const font = `'Mona Sans VF','Mona Sans',-apple-system,BlinkMacSystemFont,'Segoe UI','Noto Sans',Helvetica,Arial,sans-serif`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
  <title>${esc(repo.name)}</title>
  <rect x="0.5" y="0.5" width="${width - 1}" height="${height - 1}" rx="6" fill="#0d1117" stroke="#3d444d"/>
  <foreignObject x="0" y="0" width="${width}" height="${height}">
    <div xmlns="http://www.w3.org/1999/xhtml" style="box-sizing:border-box;width:${width}px;height:${height}px;padding:${PAD}px;display:flex;flex-direction:column;font-family:${font};-webkit-font-smoothing:antialiased">
      <div style="font-size:14px;line-height:${TITLE_LH}px;font-weight:600;color:#4493f8;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${svgIcon(icons.repo, "#9198a1")}<span style="margin-left:4px">${esc(repo.name)}</span></div>
      <p style="margin:${GAP}px 0 0;font-size:12px;line-height:${DESC_LH}px;color:#9198a1;overflow-wrap:anywhere;flex:1 1 auto">${esc(desc)}</p>
      <p style="margin:${META_GAP}px 0 0;font-size:12px;line-height:${META_LH}px;color:#9198a1;white-space:nowrap">${meta}</p>
    </div>
  </foreignObject>
</svg>
`;
};

// README lays cards out two per row; equalise heights within each row.
mkdirSync("assets/pins", { recursive: true });
for (const { suffix, width } of VARIANTS) {
  for (let i = 0; i < items.length; i += 2) {
    const row = items.slice(i, i + 2);
    const height = Math.max(...row.map((repo) => heightFor(repo, width)));
    for (const repo of row) {
      writeFileSync(`assets/pins/pin-${repo.name}${suffix}.svg`, render(repo, width, height));
    }
  }
}
