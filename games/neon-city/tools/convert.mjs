// Bake the existing city generator once. Nothing from the web runtime ships in the game.
import {createRequire} from 'node:module'
import {writeFile,mkdir} from 'node:fs/promises'
import {resolve} from 'node:path'
const web=resolve('tools')
const require=createRequire(web+'/package.json')
const {build}=require('esbuild'),{chromium}=require('playwright-core')
await mkdir('artifacts',{recursive:true})

const js=await build({stdin:{resolveDir:resolve('tools'),contents:`
  import * as T from 'three'
  import {city} from './city.mjs'
  import {traffic} from './traffic.js'
  import {vehicle,express} from './vehicles.mjs'
  import {facade,noiseMap,random,signs} from './art.js'
  const TAU=Math.PI*2
const spots=[
  ['凌云大道',0,5.2,32,.11,0],
  ['霓光夜市',-6.93,2.21,25.03,.125,.448],
  ['空轨枢纽',-7.87,15.73,-32,-.026,-.29],
  ['云端天际',-5.6,74,70,-.265,-.055]
]
const route=[
  spots[0].slice(1),spots[1].slice(1),[-4.37,5.41,15,.145,-.008],[.65,6.02,-10,.115,.12],
  spots[2].slice(1),[-1.83,20,-62,.1,.067],[1,32,-87,.21,.11],
  [-3,53,-107,.16,.105],[-2,74,-115,-.23,-.54],
  [2,80,-109,-.64,-1.98],[.45,73,-91,-.535,-3.18],
  [-1,49,-55,-.39,-3.18],[-2.5,32,-22,-.37,-3.11],
  [.52,36,7,-.25,-3.18],[.44,48,37,-.22,-3.23],
  [2,66,58,-.25,-4.32],[-5.6,74,70,-.265,-TAU-.055],[-4,55,65,-.51,-TAU],[0,23,49,-.215,-TAU]
]

  const scene=new T.Scene(),atlas=signs()
  const fac=facade(), noise=noiseMap()
  for(let i=0;i<4700*4;i++)random()
  const mats={}
  for(const name of ['solid','wall','sign','poster','light','glow'])mats[name]=new T.MeshBasicMaterial({name})
  const ctx={scene,atlas,mats}, blocks=city(ctx),tick=traffic(ctx)
  tick(0)
  const parts=[],meshes=[],blobs=[]
  function pack(a){
    const bytes=new Uint8Array(a.buffer,a.byteOffset,a.byteLength)
    const start=blobs.reduce((n,b)=>n+b.length,0)
    blobs.push(bytes)
    return [start,bytes.length]
  }
  const ids=new Map()
  for(const obj of scene.children){
    const key=obj.children[0].geometry
    if(!ids.has(key)){
      ids.set(key,meshes.length)
      const model=meshes.length
      const source=model===0?obj:model===6?express(mats):vehicle(mats,model)
      meshes.push(source.children.map(({geometry:g,material:m})=>{
        const att=k=>pack(g.attributes[k].array)
        if(m.name==='glow')return {kind:'glow',offset:att('offset'),extent:att('extent'),color:att('shade')}
        g.computeVertexNormals()
        return {kind:m.name,pos:att('position'),normal:att('normal'),uv:att('uv'),color:att('shade'),index:pack(new Int32Array(g.index.array))}
      }))
    }
    parts.push({model:ids.get(key),p:obj.position.toArray(),yaw:obj.rotation.y,scale:obj.scale.x})
  }
  tick(.005)
  scene.children.forEach((obj,i)=>{
    const o=parts[i], after=obj.position.toArray()
    o.dx=Math.round((after[0]-o.p[0])*2000)/10
    o.dz=Math.round((after[2]-o.p[2])*2000)/10
  })
  for(let i=1;i<=5;i++){
    meshes.push(vehicle(mats,i,true).children.map(({geometry:g,material:m})=>{
      const att=k=>pack(g.attributes[k].array)
      if(m.name==='glow')return {kind:'glow',offset:att('offset'),extent:att('extent'),color:att('shade')}
      g.computeVertexNormals()
      return {kind:m.name,pos:att('position'),normal:att('normal'),uv:att('uv'),color:att('shade'),index:pack(new Int32Array(g.index.array))}
    }))
  }
  window.data={meshes,parts,blocks,spots,route}
  window.maps={sign:atlas.tex.image.toDataURL(),wall:fac.image.toDataURL(),noise:noise.image.toDataURL()}
  window.bytes=new Blob(blobs)
`},write:false,bundle:true})
const browser=await chromium.launch({channel:'chrome',headless:true})
try{
  const page=await browser.newPage()
  page.on('pageerror',console.error)
  await page.addScriptTag({content:js.outputFiles[0].text})
  const {data,maps,size}=await page.evaluate(()=>({data,maps,size:bytes.size}))
  const chunks=[]
  for(let i=0;i<size;i+=1048576){
    const url=await page.evaluate(i=>new Promise(r=>{const fr=new FileReader();fr.onload=()=>r(fr.result);fr.readAsDataURL(bytes.slice(i,i+1048576))}),i)
    chunks.push(Buffer.from(url.split(',')[1],'base64'))
  }
  await writeFile('artifacts/mesh.bin',Buffer.concat(chunks))
  await writeFile('artifacts/mesh.json',JSON.stringify(data.meshes))
  delete data.meshes
  await writeFile('assets/scene.json',JSON.stringify(data))
  for(const [key,url] of Object.entries(maps))await writeFile('assets/'+key+'.png',Buffer.from(url.split(',')[1],'base64'))

  console.log(data.parts.length,data.blocks.length,size)
}finally{await browser.close()}
