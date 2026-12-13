// v1.4.5.3: adapt to an actual restored window instead of leaving fullscreen-scale layout.
// Native window resizing is intentionally handled by the Windows app launcher.
export function initViewport1453(){
  let scheduled=false;
  const sync=()=>{
    scheduled=false;
    const fullscreen=Boolean(document.fullscreenElement);
    document.body.classList.toggle('windowed-mode', !fullscreen);
    document.body.classList.toggle('fullscreen-mode', fullscreen);
    if(document.documentElement){
      document.documentElement.dataset.viewportMode=fullscreen?'fullscreen':'windowed';
      document.documentElement.style.setProperty('--usable-vh',`${Math.max(400,Number(window.innerHeight)||780)}px`);
    }
  };
  const queue=()=>{if(!scheduled){scheduled=true;if(typeof requestAnimationFrame==='function')requestAnimationFrame(sync);else sync();}};
  document.addEventListener('fullscreenchange',queue);
  window.addEventListener('resize',queue,{passive:true});
  window.addEventListener('orientationchange',queue,{passive:true});
  sync();
}
