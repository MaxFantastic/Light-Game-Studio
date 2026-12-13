const pending=new Map();let sequence=0,listening=false;
const nativeHost=()=>Boolean(window.chrome?.webview?.postMessage);
function nativeRequest(op,fields={}){
  if(!listening){listening=true;window.chrome.webview.addEventListener('message',event=>{
    const message=event.data;if(message?.type!=='balance-file-result')return;
    const request=pending.get(message.id);if(!request)return;pending.delete(message.id);
    if(!message.ok&&!message.cancelled)request.reject(new Error(message.error||'文件操作失败。'));
    else request.resolve(message);
  });}
  return new Promise((resolve,reject)=>{const id='file-'+(++sequence);pending.set(id,{resolve,reject});
    try{window.chrome.webview.postMessage({type:'balance-file-request',id,op,...fields});}
    catch(error){pending.delete(id);reject(error);}
  });
}
export async function exportBalFile(bytes,name){
  if(nativeHost()){
    let binary='';for(const byte of bytes)binary+=String.fromCharCode(byte);
    return nativeRequest('export',{name,data:btoa(binary)});
  }
  const url=URL.createObjectURL(new Blob([bytes],{type:'application/octet-stream'}));
  const link=document.createElement('a');link.href=url;link.download=name;link.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
  return {ok:true,name};
}
export async function importBalFile(){
  if(nativeHost()){
    const result=await nativeRequest('import');if(result.cancelled)return null;
    return {name:result.name,bytes:Uint8Array.from(atob(result.data),character=>character.charCodeAt(0))};
  }
  return new Promise((resolve,reject)=>{
    const input=document.createElement('input');input.type='file';input.accept='.bal,application/octet-stream';
    input.hidden=true;document.body.append(input);
    input.addEventListener('cancel',()=>{input.remove();resolve(null);},{once:true});
    input.addEventListener('change',async()=>{try{const file=input.files[0];resolve(file?{name:file.name,bytes:new Uint8Array(await file.arrayBuffer())}:null);}catch(error){reject(error);}finally{input.remove();}},{once:true});
    input.click();
  });
}
