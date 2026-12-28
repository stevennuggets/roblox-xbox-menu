// Bundles src/ into dist/XboxMenu.lua, one file for loadstring, and points the download lines at this version's tag.
// Run: node build.mjs (check.mjs does it too)
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';

const read = (path) => readFileSync(path, 'utf8').replace(/\r/g, '');
const modules = ['Files', 'Arrow', 'Light', 'Kit', 'Loading', 'Games', 'Avatar', 'Scenery', 'Hush', 'Chat', 'Leaderboard', 'Lower', 'Cursor', 'Hub', 'Radial', 'Board', 'Pad', 'Emoji', 'Keyboard', 'Classic', 'Console', 'Window', 'Menu']; // in dependency order
const bundle = modules.map((name) => {
  const code = read(`src/${name}.luau`)
    .replace(/^--!strict\n/, '')
    .replace(/^local \w+ = require\(.*\)\n/gm, '')
    .replace(/^export type/gm, 'type');
  return `local ${name} = (function()\n${code}end)()\n`;
}).join('\n');
mkdirSync('dist', { recursive: true });
writeFileSync('dist/XboxMenu.lua', `-- Generated from src/ by build.mjs, don't edit\n${bundle}\nreturn Menu\n`);

const version = read('src/Menu.luau').match(/Version = "([\d.]+)"/)[1];
for (const file of ['README.md', 'example.lua']) {
  writeFileSync(file, read(file).replace(/(roblox-xbox-menu\/)v[\d.]+(\/dist\/XboxMenu\.lua)/g, `$1v${version}$2`));
}
