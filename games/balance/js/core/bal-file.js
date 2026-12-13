import {validateStockMarket} from './stock-market.js';
// .bal is a portable binary/compressed container with damage detection, not DRM.
const magic=new Uint8Array([66,65,76,65,78,67,69,0]);
export const MAX_BAL_BYTES=4*1024*1024;
const encoder=new TextEncoder();
const fail=message=>{throw new Error(message);};
export function validateProgress(progress){
  if(!progress||typeof progress!=='object'||Array.isArray(progress))fail('存档缺少游戏进度。');
  let visited=0;const pending=[[progress,0]];
  while(pending.length){
    const [value,depth]=pending.pop();if(++visited>60000||depth>32)fail('存档结构过于复杂。');
    if(typeof value==='number'&&!Number.isFinite(value))fail('存档中存在无效数值。');
    if(typeof value==='string'&&(value.length>100000||/[<>]/.test(value)))fail('存档中存在不支持的文本内容。');
    if(value&&typeof value==='object')for(const [key,child] of Object.entries(value)){
      if(['__proto__','prototype','constructor'].includes(key))fail('存档包含无效字段。');
      pending.push([child,depth+1]);
    }
  }
  for(const field of ['day','hour','minute','cash','priceIndex','health','energy','hunger','stress'])
    if(typeof progress[field]!=='number'||!Number.isFinite(progress[field]))fail('存档缺少有效字段：'+field);
  if(!Number.isInteger(progress.day)||progress.day<1||progress.day>10000000)fail('游戏日期无效。');
  if(!Number.isInteger(progress.hour)||progress.hour<0||progress.hour>23||!Number.isInteger(progress.minute)||progress.minute<0||progress.minute>59)fail('游戏时间无效。');
  if(progress.priceIndex<=0)fail('物价指数无效。');
  for(const field of ['health','energy','hunger','stress'])if(progress[field]<0||progress[field]>100)fail('状态数值超出范围：'+field);
  for(const field of ['inventory','logs','supplies','ownedGoods','pendingApps','listings','savedQueue','dailyNews','completedGigs','gigIds','inflationHistory'])
    if(progress[field]!==undefined&&!Array.isArray(progress[field]))fail('存档列表格式错误：'+field);
  if(!Array.isArray(progress.inventory)||!Array.isArray(progress.logs))fail('存档缺少仓库或记录。');
  for(const field of ['ended','employed','rentPending','difficultyChosen'])if(progress[field]!==undefined&&typeof progress[field]!=='boolean')fail('存档标记格式错误：'+field);
  for(const field of ['housing','insurance','performance','sectionTabs','claimedTasks','beverageUsage','eventHistory','usedPurchasePrices','job','pendingChoice'])
    if(progress[field]!=null&&(typeof progress[field]!=='object'||Array.isArray(progress[field])))fail('存档字段格式错误：'+field);
  if(!['survival','survival_complete','transition','transition_complete','stage2'].includes(progress.progressPhase))fail('存档阶段不受支持。');
  if(!['rookie','normal','elite','legacy'].includes(progress.difficulty))fail('存档难度不受支持。');
  if(progress.saveSchemaVersion!==undefined&&progress.saveSchemaVersion!==1440)fail('此存档的数据版本暂不受支持。');
  for(const batch of progress.inventory)if(!batch||typeof batch.foodId!=='string'||!Number.isFinite(batch.uid)||!Number.isFinite(batch.qty)||batch.qty<0||!Number.isFinite(batch.expiresDay))fail('食物数据格式错误。');
  for(const row of progress.logs)if(!row||typeof row.text!=='string'||typeof row.time!=='string'||!Number.isFinite(row.day))fail('生存记录格式错误。');
  if(progress.employed&&(!progress.job||typeof progress.job.id!=='string'))fail('职业数据格式错误。');
  if(progress.performance&&(!Array.isArray(progress.performance.samples)||!Array.isArray(progress.performance.history)))fail('绩效数据格式错误。');
  if(progress.stockMarket!=null)validateStockMarket(progress.stockMarket,progress.day);
  return progress;
}
async function digest(header,payload){
  const input=new Uint8Array(header.length+payload.length);input.set(header);input.set(payload,header.length);
  return new Uint8Array(await globalThis.crypto.subtle.digest('SHA-256',input));
}
export async function encodeBal(snapshot){
  const {sound,...progress}=snapshot;
  validateProgress(progress);
  const plain=encoder.encode(JSON.stringify({game:'BALANCE',format:1,gameVersion:'1.4.9',exportedAt:new Date().toISOString(),progress}));
  if(plain.length>MAX_BAL_BYTES)fail('存档超过大小限制。');
  const payload=new Uint8Array(await new Response(new Blob([plain]).stream().pipeThrough(new CompressionStream('gzip'))).arrayBuffer());
  if(payload.length+48>MAX_BAL_BYTES)fail('存档超过大小限制。');
  const header=new Uint8Array(16);header.set(magic);const view=new DataView(header.buffer);
  view.setUint16(8,1);header[10]=1;view.setUint32(12,plain.length);
  const bytes=new Uint8Array(48+payload.length);bytes.set(header);bytes.set(await digest(header,payload),16);bytes.set(payload,48);
  return bytes;
}
export async function decodeBal(input){
  const bytes=input instanceof Uint8Array?input:new Uint8Array(input);
  if(bytes.length<49||bytes.length>MAX_BAL_BYTES)fail('存档大小无效，文件可能不完整。');
  if(!magic.every((value,index)=>bytes[index]===value))fail('这不是 BALANCE 的 .bal 存档；修改 JSON 后缀不会转换文件。');
  const view=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
  if(view.getUint16(8)!==1||bytes[10]!==1||bytes[11]!==0)fail('存档封装版本不受支持。');
  const expected=view.getUint32(12);if(expected<1||expected>MAX_BAL_BYTES)fail('存档声明大小无效。');
  const sum=await digest(bytes.subarray(0,16),bytes.subarray(48));
  if(!sum.every((value,index)=>bytes[index+16]===value))fail('存档校验失败，文件可能损坏或被修改。');
  const reader=new Blob([bytes.subarray(48)]).stream().pipeThrough(new DecompressionStream('gzip')).getReader();
  const chunks=[];let total=0;
  try{for(;;){const {value,done}=await reader.read();if(done)break;total+=value.length;
    if(total>expected||total>MAX_BAL_BYTES){await reader.cancel();fail('存档解包大小超出限制。');}chunks.push(value);}}
  catch(error){throw new Error('存档内容无法解包：'+error.message);}
  finally{reader.releaseLock();}
  if(total!==expected)fail('存档内容长度不完整。');
  const plain=new Uint8Array(total);let offset=0;for(const chunk of chunks){plain.set(chunk,offset);offset+=chunk.length;}
  let envelope;try{envelope=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(plain));}catch{fail('存档内容无法读取。');}
  if(envelope?.game!=='BALANCE'||envelope.format!==1||typeof envelope.gameVersion!=='string')fail('存档标识无效。');
  validateProgress(envelope.progress);
  return envelope;
}
