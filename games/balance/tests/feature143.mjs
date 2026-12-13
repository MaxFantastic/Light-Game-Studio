import assert from 'node:assert/strict';
import './smoke.mjs';
const {state}=await import('../js/core/state.js');
const {JOBS}=await import('../js/data/catalog.js');
const {initPerformance,performanceScore,weeklyThreshold,reviewPerformance,recordPerformanceDay}=await import('../js/core/performance.js');
const {housePayment,switchHouse,emergencyHousingFallback,currentHouse}=await import('../js/core/housing.js');
const {restOptions,tidyOptions}=await import('../js/core/actions.js');
const {sleep}=await import('../js/core/time.js');
const {render}=await import('../js/ui/view.js');
window.confirm=()=>true;
state.ended=false;state.rentPending=false;state.progressPhase='stage2';state.currentTab='home';state.mainTab='home';
state.employed=true;state.job=JOBS[0];state.cash=200000;state.day=10;state.hour=19;
state.rentDueDay=50;state.housing={id:'old_room',tenure:'rent',costPaid:0};state.housingGraceUsed=false;
initPerformance();
assert.equal(performanceScore({health:100,energy:100,stress:0}),100);
assert.equal(performanceScore({health:0,energy:0,stress:100}),0);
assert.equal(performanceScore({health:80,energy:60,stress:20}),74);
assert.equal(weeklyThreshold(1),42);
assert.equal(weeklyThreshold(2),45);
assert.equal(weeklyThreshold(100),88);
// Salary paid once, according to actual weekly average rather than the momentary UI gauges.
state.wageAccrued=1000;
state.performance.samples=[85,85,85,85,85,85,85];
state.day=17;
const cash0=state.cash;
assert.equal(reviewPerformance(),true);
assert.equal(state.wageAccrued,0);
assert.equal(state.cash,cash0+1250);
assert.equal(state.employed,true);
assert.equal(state.performance.week,2);
assert.equal(reviewPerformance(),false);
assert.equal(state.cash,cash0+1250);
// If a worker's seven-day average drops below the increasing threshold, dismissal is real.
state.wageAccrued=1000;
state.performance.samples=[10,10,10,10,10,10,10];
state.day=24;
assert.equal(reviewPerformance(),true);
assert.equal(state.employed,false);
assert.equal(state.job,null);
assert.equal(state.wageAccrued,0);
assert.equal(state.performance.last.fired,true);
// Leasing requires upfront funds, replaces the previous house and affects action duration.
state.cash=500000;state.rentPending=false;state.day=25;state.hour=19;state.progressPhase='stage2';
assert.equal(switchHouse('studio','rent'),true);
assert.equal(currentHouse().id,'studio');
assert.equal(state.housing.tenure,'rent');
assert.equal(state.rentDueDay,55);
assert.equal(tidyOptions().hours,1);
// Buying then switching to another home recovers only 75% of the original purchase amount.
assert.equal(switchHouse('studio','owned'),true);
const purchase=state.housing.costPaid;
const priceBefore=state.cash;
assert.equal(switchHouse('old_room','rent'),true);
assert.equal(state.cash,priceBefore+Math.round(purchase*.75)-housePayment());
// Insufficient rent triggers only one free week, then normal payment/extension rules resume.
state.cash=0;state.day=55;state.rentDueDay=55;state.rent=housePayment();state.housingGraceUsed=false;
assert.equal(emergencyHousingFallback(),true);
assert.equal(state.rentDueDay,62);
assert.equal(state.housingGraceUsed,true);
assert.equal(currentHouse().id,'old_room');
state.day=62;
assert.equal(emergencyHousingFallback(),false,'Do not give infinitely many free weeks');
// Owned homes are not evicted simply because the account cannot pay maintenance.
state.cash=500000;
assert.equal(switchHouse('studio','owned'),true);
state.cash=0;state.rentDueDay=state.day+1;state.hour=19;state.ended=false;state.rentPending=false;
const owedBefore=state.unpaidUtilities;
sleep();
assert.equal(state.housing.id,'studio');
assert.equal(state.housing.tenure,'owned');
assert(state.unpaidUtilities>owedBefore);
assert(!state.rentPending);
// Switch to housing listing and verify no browser DOM exception in the renderer.
state.currentTab='housing';state.sectionTabs.shop='housing';
render();
assert.equal(document.getElementById('locationTitle').textContent,'房地产市场');
const source=(await import('node:fs')).readFileSync(new URL('../index.html',import.meta.url),'utf8');
assert(source.includes('id="pauseReset"') && source.includes('id="restartConfirm"'));
console.log('PASS v1.4.3: weighted weekly reviews, accelerating thresholds, layoffs, payroll idempotency, housing switch/trade-in, free-week cap, home ownership maintenance, new market rendering, reset confirmation');
