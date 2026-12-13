import assert from 'node:assert/strict';
import fs from 'node:fs';
const read=p=>fs.readFileSync(p,'utf8');
const html=read('index.html'), css=read('css/refinement1452.css'),
      feed=read('js/ui/log-feed.js'),view=read('js/ui/view.js');
assert.match(html,/refinement1452\.css/);
assert.match(html,/id="logTicker"/);
assert.match(css,/\.primary-nav::before,\.primary-nav::after\{content:none!important/);
assert.match(css,/background:none!important/);
assert.match(css,/transform:translateX\(calc\(100% - 33px\)\)/);
assert.match(css,/\.log-ticker\.is-live/);
assert.match(feed,/slice\(0,5\)/);
assert.match(feed,/textContent=String\(entry.text/);
assert.match(feed,/5500/);
assert.match(view,/updateLogFeed\(state.logs/);
console.log('PASS v1.4.5.2: plate removed, rounded tabs, compact event feed, 5-entry refresh');
