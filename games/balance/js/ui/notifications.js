import {refs} from './dom.js';

export function toast(text,type=""){
    const d=document.createElement("div");
    d.className="toast "+type;
    d.textContent=text;
    refs.toastWrap.appendChild(d);
    setTimeout(()=>d.remove(),2600);
  }
