#!/usr/bin/env node
// github-stats-extended hard-caps pin descriptions at 3 lines. Widening the
// card to fit long descriptions in 3 lines makes GitHub downscale the SVG in
// its ~415px half-width README column, shrinking the 13px font. Instead, keep
// the native 400px width and expand the card height from 150 to 170 so
// browser-wrapped descriptions get a 4th line at full, legible scale.
import { readdirSync, readFileSync, writeFileSync } from "node:fs";

const pinsDir = new URL("../assets/pins/", import.meta.url);
const replacements = [
  [/height="150"/, 'height="170"'],
  [/viewBox="0 0 400 150"/, 'viewBox="0 0 400 170"'],
  [/--lines: 3;/, "--lines: 4;"],
  [/height="58">/, 'height="74">'],
  [/translate\(30, 75\)/, "translate(30, 95)"],
];

for (const file of readdirSync(pinsDir).filter((name) => name.endsWith(".svg"))) {
  const path = new URL(file, pinsDir);
  let svg = readFileSync(path, "utf8");
  for (const [pattern, replacement] of replacements) {
    if (!pattern.test(svg)) {
      throw new Error(`${file}: expected SVG pattern ${pattern} not found`);
    }
    svg = svg.replace(pattern, replacement);
  }
  writeFileSync(path, svg);
}
