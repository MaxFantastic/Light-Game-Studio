// Stored locally per browser/origin; unlike save data, media blobs live in IndexedDB.
const DB_NAME='BALANCE_LOCAL_ASSETS_v1';
let dbPromise;
function openDb(){
 if(!dbPromise)dbPromise=new Promise((resolve,reject)=>{
  if(!('indexedDB' in window)){reject(new Error('浏览器不支持本地文件存储'));return;}
  const req=indexedDB.open(DB_NAME,1);
  req.onupgradeneeded=()=>{const db=req.result;if(!db.objectStoreNames.contains('assets'))db.createObjectStore('assets',{keyPath:'id'});};
  req.onsuccess=()=>resolve(req.result);req.onerror=()=>reject(req.error||new Error('无法打开本地数据库'));
 }).catch(err=>{dbPromise=null;throw err;});
 return dbPromise;
}
export async function getAsset(id){const db=await openDb();return new Promise((res,rej)=>{
 const req=db.transaction('assets','readonly').objectStore('assets').get(id);req.onsuccess=()=>res(req.result||null);req.onerror=()=>rej(req.error);
});}
export async function listAssets(prefix){const db=await openDb();return new Promise((res,rej)=>{
 const req=db.transaction('assets','readonly').objectStore('assets').getAll();req.onsuccess=()=>res((req.result||[]).filter(x=>x.id.startsWith(prefix)));req.onerror=()=>rej(req.error);
});}
export async function putAsset(record){const db=await openDb();return new Promise((res,rej)=>{
 const tx=db.transaction('assets','readwrite');tx.objectStore('assets').put(record);tx.oncomplete=()=>res();tx.onerror=()=>rej(tx.error);
});}
export async function removeAsset(id){const db=await openDb();return new Promise((res,rej)=>{
 const tx=db.transaction('assets','readwrite');tx.objectStore('assets').delete(id);tx.oncomplete=()=>res();tx.onerror=()=>rej(tx.error);
});}
