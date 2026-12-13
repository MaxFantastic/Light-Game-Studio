import {Builder,scale} from './geometry.js'
import {cyan,blue,ice,pink,gold,coral,violet} from './art.js'


function interceptor(mats,paint,accent,taxi=false){
  // Layered hull, swept canopy, recessed air intakes and independent levitation pods.
  const g=new Builder(), metal='#151e37', carbon='#070921', red='#ff1243'
  const {box,strip,glow}=Object.fromEntries(['box','strip','glow'].map(k=>[k,g[k].bind(g)]))
  box(0,-.28,.04,2,.34,4.5,carbon,'solid',2.64,4.95)
  box(0,.01,.02,2.68,.29,5,paint,'solid',2.32,4.73)
  box(0,.145,-1.7,2.22,.13,1.06,metal,'solid',1.9,.84)
  box(0,.404,.38,2.16,.54,2.97,'#0a1630','solid',1.69,1.39,.18)
  box(0,.686,.57,1.74,.075,1.51,paint,'solid',1.57,1.36)
  box(0,.46,.42,2.189,.5,.087,metal,'solid',1.66,.12,.15)
  box(0,.261,1.94,2.13,.22,.72,carbon,'solid',2.13,.5)
  box(0,.038,2.505,2.57,.25,.1,carbon)
  strip(0,.068,2.573,2.48,.054,.043,red)
  glow(0,.068,2.622,4,.48,red,.72)
  box(0,-.16,2.55,.67,.235,.06,metal)
  strip(0,-.15,2.59,.42,.114,.04,scale(ice,.7))
  for(let k=0;k<5;k++)box((k-2)*.078,-.147,2.619,.03,.081,.022,carbon)
  for(let i=0;i<6;i++)box(0,.23+i*.069,1.823-i*.081,1.76-i*.06,.035,.092,metal)
  for(const s of [-1,1]){
    box(s*.85,.495,2.21,.076,.48,.14,carbon)
    box(s*1.19,.03,.28,.33,.32,3.62,metal,'solid',.14,3.5)
    strip(s*1.37,-.08,0,.03,.073,4.21,accent)
    box(s*1.1,.072,1.6,.49,.28,1.66,paint,'solid',.38,1.4,.07)
    box(s*1.18,.52,2.24,.095,.36,.78,paint,'solid',.052,.58,.2)
    strip(s*.79,.026,2.59,.86,.079,.052,red)
    glow(s*.83,.04,2.63,1.84,.76,red,1.09)
    strip(s*1.047,.135,-2.414,.58,.104,.14,ice)
    glow(s*1.047,.138,-2.531,2.8,1.04,cyan,1.44)
    glow(s*1.047,.148,-2.55,4.58,.14,ice,1)
    for(const z of [-1.58,1.56]){
      box(s*1.247,-.19,z,.56,.58,1.47,carbon,'solid',.36,1.24)
      box(s*1.46,-.13,z,.18,.3,1.43,paint,'solid',.1,1.12)
      strip(s*1.497,-.32,z,.08,.069,1.18,accent)
      strip(s*1.249,-.462,z,.52,.062,1.41,accent)
      glow(s*1.26,-.487,z,2,.82,accent,.62)
    }
    box(s*.82,-.32,2.47,.63,.278,.186,metal)
    for(let k=0;k<3;k++)strip(s*(.65+.17*k),-.31,2.572,.123,.138,.04,accent)
    glow(s*.8,-.3,2.63,1.49,.74,accent,1)
    g.tube([s*1.07,.19,1.87],[s*.84,.69,1.27],.043,paint)
    g.tube([s*1.08,.19,-1.1],[s*.85,.69,-.13],.047,paint)
  }
  box(0,.614,2.24,2.54,.097,.38,paint)
  strip(0,.607,2.437,2.38,.032,.036,red)
  strip(0,-.42,0,1.66,.04,3.87,accent)
  glow(0,-.53,0,5.4,2.1,accent,.47)
  if(taxi){
    box(0,.867,.67,.98,.32,.34,carbon)
    strip(0,.873,.67,.86,.23,.36,gold)
    glow(0,.876,.67,2,.7,gold,.6)
  }
  return g.build(mats)
}

function train(mats){
  const g=new Builder()
  for(let i=-2;i<=2;i++){
    g.local(i*10.9,0,0,0,()=>{
      g.box(0,1.69,0,10.85,1.42,2.49,'#172239')
      g.box(0,2.58,0,10.62,1.32,2.81,'#5b6b8a','solid',9.57,2.14)
      g.box(0,1.03,0,10.43,.71,2.41,'#354e75')
      for(const s of [-1,1]){
        for(let j=-4;j<=4;j++){
          g.strip(j*1.11,2.27,s*1.36,.91,.72,.16,scale(j%3===0?cyan:ice,.67))
          g.box(j*1.11+.15,2.19,s*1.46,.046,.72,.06,'#071731')
        }
        g.strip(0,1.62,s*1.388,10.81,.19,.17,blue)
        g.strip(0,1.35,s*1.388,10.76,.079,.11,ice)
        g.glow(0,2.18,s*1.56,17,4.8,cyan,.24)
      }
    })
  }
  return g.build(mats)
}

export function traffic({scene,mats}){
  const prototypes=[
    interceptor(mats,'#303260',cyan),interceptor(mats,'#8e462a',gold,true),
    interceptor(mats,'#294661',blue),interceptor(mats,'#4a1743',pink),interceptor(mats,'#66668f',violet)]
  const fleet=[]
  const add=(i,x,y,z,speed,side=0,size=1)=>{
    const mesh=prototypes[i].clone()
    mesh.scale.setScalar(size)
    scene.add(mesh)
    mesh.rotation.y=side?(-Math.sign(speed)*Math.PI/2):speed>0||(!speed&&x>0)?Math.PI:0
    fleet.push({mesh,x,y,z,speed,side,size})
  }
  add(0,-6.86,1.13,14.5,0,0,1.08)
  add(1,7.73,1.01,.4,0)
  add(2,-7.71,1.08,-46,0)
  add(4,7.52,1.06,53,0)
  for(let i=0;i<5;i++){
    add(i,-3.21,1.35,-4-i*53,-12.2)
    add((i+2)%5,3.21,1.29,-24-i*53,13.8)
  }
  for(let i=0;i<4;i++){
    add((i+2)%5,-4.44,18.62,4-i*66,-10.1,0,.83)
    add(i,4.28,20.66,-24-i*66,12,0,.78)
    add(i,-10+i*17,34+9*i,i%2?-56:73,i%2?13:-15,1,.91)
  }
  const a=train(mats), b=a.clone()
  scene.add(a,b)
  function advance(t){
    const wrap=(v,range)=>v-range*Math.floor(v/range+.5)
    for(const {mesh,x,y,z,speed,side} of fleet){
      const dx=side?wrap(x+t*speed,134):x
      const dz=side?z:wrap(z+t*speed,265)
      mesh.position.set(dx,y+Math.sin(t*1.7+z)*.068,dz)
      mesh.rotation.z=.011*Math.sin(t+z*.5)
    }
    a.position.set(wrap(t*15.2-33,228),9.6,-56)
    b.position.set(wrap(67-t*13,228),13.1,73)
  }
  return advance
}
