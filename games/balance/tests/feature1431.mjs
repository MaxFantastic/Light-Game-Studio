import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
const root=path.resolve(import.meta.dirname,'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8');
const html=read('index.html');
const view=read('js/ui/view.js');
const housing=read('js/core/housing.js');
const modal=read('js/ui/housing-confirm.js');
for(const name of ['housingConfirmOverlay','housingConfirmAccept','housingConfirmCancel','housingConfirmOld','housingConfirmAfter']){
 assert(html.includes(`id="${name}"`),`Missing ${name}`);
}
assert(!/\bwindow\.(?:confirm|alert|prompt)\s*\(/.test(housing),'Gameplay property actions must never use native browser dialogs');
assert(view.includes('openHousingConfirmation(h.id,btn.dataset.mode)'),'The trading UI must request consent before settlement');
assert(modal.includes("accept.addEventListener('click'"),'Only a confirm action can settle housing');
assert(modal.includes('closeHousingConfirmation'),'Cancel must close without deducting any money');
assert(modal.includes('Escape'),'ESC dismisses property confirmation');
assert(!housing.includes('state.housingGraceUsed=false'),'Moving house must not replenish emergency grace');
assert(html.includes('v1.4.9') && read('package.json').includes('1.4.9'));
assert(read('tests/fixtures/legacy-launchers/START_BALANCE_FULLSCREEN.vbs').includes('BALANCE_v1.4.8_Standalone.html'));
assert(read('tests/fixtures/legacy-launchers/START_BALANCE_WINDOWS.bat').includes('BALANCE_v1.4.8_Standalone.html'));
console.log('PASS v1.4.5: fullscreen-safe in-page transaction confirmation, cancellation, transactional settlement, grace protection, release versions');

// Stage-II transaction quote is side-effect-free, including with existing ownership.
await import('./smoke.mjs');
const {state}=await import('../js/core/state.js');
const {quoteHouse,switchHouse}=await import('../js/core/housing.js');
state.progressPhase='stage2';state.ended=false;state.rentPending=false;
state.cash=200000;state.day=40;state.rentDueDay=50;
state.housing={id:'old_room',tenure:'rent',costPaid:0};
state.housingGraceUsed=true;
const oldCash=state.cash;
const quote=quoteHouse('studio','rent');
assert(quote && quote.affordable && quote.cost>0);
assert.equal(state.cash,oldCash,'A quotation must never take money');
assert.equal(state.housing.id,'old_room','A quotation must never switch houses');
assert.equal(switchHouse('studio','rent'),true,'A confirmed trade can settle');
assert.equal(state.cash,oldCash-quote.cost,'Payment must be processed exactly once');
assert.equal(state.housingGraceUsed,true,'Moving house must not restore used emergency entitlement');
assert.equal(switchHouse('studio','rent'),false,'Cannot repeat identical transaction');
assert.equal(state.cash,oldCash-quote.cost,'Invalid repeat cannot charge again');
console.log('PASS v1.4.5: pure quotes, atomic trade, no double charge, no free-week reset');
