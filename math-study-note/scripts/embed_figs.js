#!/usr/bin/env node
// 使い方: node embed_figs.js <note.html>
// ノートの最後の<script>が公開するFIGで，初期状態の図を描き，
// <!--fig:名前.キー-->と<!--/fig-->の間に書き込む（FIG.名前(FIG.initial(), FIG.W0).キー）．
// JavaScriptが動く前と，無効のときと，印刷でも，初期状態の図が見える．
const fs = require('fs'), os = require('os'), path = require('path');
const file = process.argv[2];
if (!file) { console.error('usage: node embed_figs.js <note.html>'); process.exit(2); }
const html = fs.readFileSync(file, 'utf8');
const tmp = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'figs-')), 'figs.cjs');
fs.writeFileSync(tmp, html.slice(html.lastIndexOf('<script>') + 8, html.lastIndexOf('</script>')));
const {FIG} = require(tmp);
fs.rmSync(path.dirname(tmp), {recursive: true});
const drawn = {};
let n = 0;
const out = html.replace(/<!--fig:(\w+)\.(\w+)-->[\s\S]*?<!--\/fig-->/g, (m, name, key) => {
  drawn[name] = drawn[name] || FIG[name](FIG.initial(), FIG.W0);
  if (typeof drawn[name][key] !== 'string') throw new Error('FIG.' + name + '(...).' + key + ' が文字列でない');
  n++;
  return '<!--fig:' + name + '.' + key + '-->' + drawn[name][key] + '<!--/fig-->';
});
if (n === 0) throw new Error('<!--fig:名前.キー--> の印が無い');
fs.writeFileSync(file, out);
console.log(n + ' 箇所に初期状態を書き込んだ');
