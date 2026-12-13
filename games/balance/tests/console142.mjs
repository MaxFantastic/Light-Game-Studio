/** v1.4.2 source-level regressions for the new console UX. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
const root=path.resolve(import.meta.dirname,'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8');
const html=read('index.html');
const main=read('js/main.js');
const view=read('js/ui/view.js');
const music=read('js/music/player.js');
const css=read('css/console142.css');
const vbs=read('tests/fixtures/legacy-launchers/START_BALANCE_FULLSCREEN.vbs');
for(const name of ['home','city','social','shop','journal']){
  assert(html.includes(`data-main="${name}"`),`Missing primary navigation: ${name}`);
  assert(view.includes(`${name}:`),`Missing view section: ${name}`);
}
for(const id of ['pauseMenuBtn','pauseOverlay','pauseReturn','pauseSave','pauseQuit','pauseFullscreen','musicFloat','musicBoxBtn','soundBtn','musicQuickBtn'])
  assert(html.includes(`id="${id}"`),`Missing control ${id}`);
assert(view.includes("journal:[['tasks','任务'],['history','生存记录']]"));
assert(view.includes("social:[['phone','手机'],['news','新闻']]"));
assert(view.includes('export function renderHistory()'));
assert(main.includes("musicFloat.addEventListener")===false,'wrong event target expected');
assert(main.includes("orb.addEventListener('pointermove'"),'orb drag event missing');
assert(main.includes("localStorage.setItem(FLOAT_KEY"),'orb position persistence missing');
assert(main.includes("document.documentElement.requestFullscreen"),'fullscreen gesture request missing');
assert(main.includes("quit.addEventListener('click'"),'quit action missing');
assert(main.includes("save();") && main.includes("window.close();"),'save-and-quit sequence incomplete');
assert(music.includes('hidePanel(){showPanel(false);}') && music.includes('seekBySeconds'));
assert(css.includes('.pause-overlay.open') && css.includes('.music-float'));
assert(vbs.includes('--app=') && !vbs.toLowerCase().includes('cmd.exe') && !vbs.includes('node scripts'));
console.log('PASS: 5 navigation tabs, draggable music orb, saved position, console menu, fullscreen gesture, no-CMD launcher');
