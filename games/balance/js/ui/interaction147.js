// BALANCE 1.4.7: purely decorative, pointer-safe effects. No effect on game logic.
export function initInteraction147(){
  if(typeof document==='undefined')return;
  const reduce=()=>window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
  document.addEventListener('click',e=>{
    if(reduce())return;
    const target=e.target?.closest?.('button');
    if(!target || target.disabled || target.closest?.('.log-ticker') || target.id==='musicBoxBtn')return;
    // A fresh high-light sweep runs only AFTER a click; never on hover.
    const previous=target.querySelector?.(':scope > .click-sheen');
    previous?.remove?.();
    const shine=document.createElement('span');
    shine.className='click-sheen';shine.setAttribute('aria-hidden','true');
    target.appendChild(shine);
    const remove=()=>shine.remove();
    shine.addEventListener('animationend',remove,{once:true});
    setTimeout(remove,700);
  },true);
  let last=0,px=0,py=0,alive=0;
  document.addEventListener('pointermove',e=>{
    if(reduce() || e.pointerType!=='mouse' || document.hidden || alive>=20)return;
    if(document.body.classList.contains('is-intro')||document.body.classList.contains('menu-open')||document.body.classList.contains('wallpaper-open'))return;
    // Only empty spaces: no buttons, text, panels, menus or cards.
    if(e.target?.closest?.('button,a,input,textarea,select,label,[role="dialog"],.overview,.game-board,.primary-nav,.secondary-stats,.music-float,.music-box,.log-ticker,.topbar'))return;
    const now=performance.now();
    if(now-last<42 || Math.hypot(e.clientX-px,e.clientY-py)<5)return;
    last=now;px=e.clientX;py=e.clientY;
    const shard=document.createElement('span');
    const offset=((Math.round(now)%5)-2)*3;
    shard.className='pixel-glint';shard.setAttribute('aria-hidden','true');
    shard.style.left=`${e.clientX+offset}px`;
    shard.style.top=`${e.clientY-offset}px`;
    alive++;document.body.appendChild(shard);
    let removed=false;
    const remove=()=>{if(!removed){removed=true;alive--;shard.remove();}};
    shard.addEventListener('animationend',remove,{once:true});
    setTimeout(remove,650);
  },{passive:true});
}
