// Every skills/*/SKILL.md must have YAML frontmatter that a real parser accepts,
// with name equal to the directory name and a description that includes "Use when".
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const yaml = require('js-yaml');
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
let fail = 0;
for (const dir of fs.readdirSync(path.join(root, 'skills'))) {
  const f = path.join(root, 'skills', dir, 'SKILL.md');
  if (!fs.existsSync(f)) continue;
  const text = fs.readFileSync(f, 'utf8');
  const m = text.match(/^---\n([\s\S]*?)\n---\n/);
  if (!m) { console.log(`FAIL[${dir}]: no frontmatter`); fail = 1; continue; }
  let fm;
  try { fm = yaml.load(m[1]); } catch (e) { console.log(`FAIL[${dir}]: YAML error: ${e.message.split('\n')[0]}`); fail = 1; continue; }
  if (fm.name !== dir) { console.log(`FAIL[${dir}]: name is "${fm.name}"`); fail = 1; }
  if (typeof fm.description !== 'string' || !fm.description.includes('Use when')) { console.log(`FAIL[${dir}]: description lacks "Use when"`); fail = 1; }
}
console.log(fail ? 'FAIL' : 'PASS');
process.exit(fail);
