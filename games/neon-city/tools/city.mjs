import {Model as Builder,scale} from './model.mjs'
import {random,rand,pick,cyan,pink,blue,coral,gold,violet,ice} from './art.js'

// Clad a rounded, stepped footprint with a continuous strip of glazing.
function deck(g,x,y,z,w,h,d,r,col,kind='solid',taper=1){
  const u=kind==='wall'?random():0,v=kind==='wall'?random():0
  const points=[]
  const n=r>2?6:3
  for(let j=0;j<4;j++)for(let k=0;k<=n;k++){
    const t=-(j+k/n)*HALF
    const sx=j===0||j===3?1:-1,sz=j<2?-1:1
    points.push([(w*.5-r)*sx+r*Math.cos(t),(d*.5-r)*sz+r*Math.sin(t)])
  }
  const bot=y-h/2,top=y+h/2
  const vertices=points.map(([a,b])=>g.point(x+a,bot,z+b))
  const roof=points.map(([a,b])=>g.point(x+a*taper,top,z+b*taper))
  const a=g.point(x,top,z),b=g.point(x,bot,z)
  let offset=0
  for(let i=0;i<vertices.length;i++){
    const j=(i+1)%vertices.length
    const length=Math.hypot(points[j][0]-points[i][0],points[j][1]-points[i][1])
    g.batch(kind).quad(vertices[i],vertices[j],roof[j],roof[i],col,{u:u+offset/108,v,w:length/108,h:h/122})
    const cap=g.batch('solid')
    const color=kind==='wall'||kind==='light'?trim:col
    cap.quad(a,roof[i],roof[j],a,color)
    cap.quad(b,vertices[j],vertices[i],b,kind==='light'?color:scale(color,.5))
    offset+=length
  }
}

function market(g,panel){
  const vermilion='#ff381d', wood='#663342', lit='#ffab57'
  const {box,strip,glow,tube,local}=Object.fromEntries(
    ['box','strip','glow','tube','local'].map(k=>[k,g[k].bind(g)]))
  function lantern(x,y,z,ink){
    const flame=ink===vermilion?'#ff7242':'#ffd587'
    g.cyl([x,y+.41,z],.015,.45,dark)
    g.cyl([x,y,z],.124,.685,dark,'y',.34,18)
    const radius=t=>.126+.126*Math.sin(t*Math.PI)**.67
    for(let i=0;i<16;i++){
      const base=y-.306+i*.03825
      const r=radius(i/16)
      g.cyl([x,base+.019,z],r,.038,scale(ink,.61+.37*Math.sin(i*Math.PI/16)),'y',-1,20,radius((i+1)/16))
      if(i%2===0)g.torus([x,base,z],r,.005,wood,'y',.12,16)
    }
    for(const s of [-1,1])g.torus([x,y+s*.302,z],.135,.009,'#c59660','y',.54,18)
    glow(x,y,z+.28,.87,1.16,flame,.31)
    glow(x,y,z+.3,1.72,1.52,ink,.17)
    strip(x,y-.346,z,.086,.186,.081,vermilion)
  }
  function stall(z,id,ink){
    local(-12.62,0,z,HALF,()=>{
      // Striped awning, hanging menus and an illuminated counter.
      g.round([0,1.24,.89],[6.7,.18,.99],.048,'#854631',.58)
      g.pipe([[-3.25,.581,1.285],[-3.22,.534,1.548],[-2.82,.514,1.571],[2.82,.514,1.571],[3.22,.534,1.548],[3.25,.581,1.285]],.026,'#ce9359',.76,24)
      for(let j=0;j<3;j++){
        box(0,1.47+j*.415,-.37,6.64,.07,.45,wood)
        for(let k=0;k<18;k++){
          const x=k*.338-2.82
          const y=1.62+j*.415
          const c=['#427163','#ddbb8d','#b16c39','#334649','#934e2e'][(k*3+j)%5]
          g.cyl([x,y,-.303],.071,.239,c,'y',.47,8)
          g.cyl([x,y+.142,-.303],.073,.068,c,'y',.56,8,.026)
          g.cyl([x,y+.198,-.303],.024,.061,'#c3964e','y',.49,8)
          g.cyl([x,y,-.303],.072,.114,'#b89b79','y',.22,8)
        }
      }
      box(0,.74,.84,6.48,.91,.74,'#311829')
      for(let i=-8;i<=8;i++)box(i*.374,.71,1.209,.27,.8,.037,wood)
      strip(0,1.15,1.352,6.45,.055,.068,ink)
      for(const s of [-1,1]){
        box(s*3.31,1.64,.99,.108,2.93,.14,wood)
        strip(s*3.31,1.53,1.07,.041,2.39,.033,lit)
      }
      for(let i=-7;i<=7;i++){
        const tint=i%2?scale(ink,.61):'#b3857a'
        const ripple=(u,v)=>.034*Math.sin(u*6.283+v*.67)
        g.grid(7,7,(u,v)=>[(i+.5-u)*.462,3.43-.356*v-.076*Math.sin(v*Math.PI)+ripple(u,v),-1+2.59*v],tint,.13,false,false)
        g.grid(8,5,(u,v)=>[(i-.5+u)*.462,2.786+.313*v-.09*Math.sin(Math.PI*u)*(1-v),1.59+ripple(u,v)],tint,.12,false,false)
        g.pipe([[i*.462-.231,2.785,1.595],[i*.462,2.695,1.591],[i*.462+.231,2.785,1.593]],.011,lit,-1,6,5)
      }
      // End-grain slats, a brass rail and a curved exhaust flue.
      for(const s of [-1,1]){
        for(let j=0;j<12;j++)g.round([3.35*s,1.765,-.51+j*.126],[.087,3.06,.098],.022,j%2?'#4e1f19':'#783e2b',.19)
        g.pipe([[3.36*s,3.29,-.6],[3.36*s,3.27,.78],[3.36*s,3.04,1.48],[3.36*s,2.81,1.56],[3.36*s,.24,1.56]],.044,'#c1894e',.69,20)
        for(let j=0;j<3;j++)g.torus([3.36*s,.429+j*1.07,1.56],.053,.012,'#d4884b','y',.47)
      }
      g.pipe([[-2.76,2.3,-.6],[-2.76,3.12,-.61],[-3.35,3.56,-.65],[-3.554,4.36,-.73],[-3.554,5.05,-.73]],.196,trim,.59,24,12)
      panel(id,0,4.02,.705,5.89,1.63)
      for(let i=0;i<6;i++){
        const px=(i-2.5)*1.08
        g.cyl([px,.607,1.83],.056,.754,trim,'y',.79)
        g.cyl([px,.258,1.83],.224,.084,'#171725','y',.48,20,.148)
        g.torus([px,.49,1.83],.206,.018,'#947750','y',.79,20)
        g.cyl([px,.94,1.83],.201,.071,trim,'y',.51,20,.254)
        g.cyl([px,1.014,1.83],.258,.113,wood,'y',.43,24,.252)
        g.torus([px,1.04,1.83],.234,.041,wood,'y',.33,24)
        g.torus([px,.976,1.83],.251,.009,'#f2ae70','y',.4,20)
        // Bowls, chopsticks, bottles and paper menus.
        g.cyl([px,1.428,1],.073,.182,'#c29c87','y',.45,24,.172)
        g.torus([px,1.52,1],.167,.012,'#efe7c9','y',.58,24)
        g.cyl([px,1.51,1],.158,.009,'#b76126','y',.32,20)
        g.cyl([px-.046,1.52,.969],.058,.015,'#f0d9b5')
        g.cyl([px-.046,1.53,.969],.027,.009,'#ffa43b')
        for(const k of [0,.042])tube([px+k,1.46,1],[px+.18+k,1.807,1.05],.01,'#caa88f')
        g.cyl([px-.34,1.477,.72],.071,.298,'#841e21','y',.37,14,.058)
        g.cyl([px-.34,1.666,.72],.038,.096,'#ddb66a','y',.53,14,.013)
        if(i%2)panel(i===1?14:12,px,2.45,.21,.96,.45)
        lantern(px,2.38,1.43,ink)
      }
      strip(0,2.93,.59,6.41,.06,.22,lit)
      glow(0,2.27,.79,10,3.67,ink,.32)
    })
  }
  stall(17,31,vermilion)
  stall(8.96,14,'#ff7421')
  stall(.95,12,vermilion)
  stall(-15.23,21,vermilion)
  box(-11.54,3.45,20.86,.106,6.9,.11,dark)
  box(-11.54,5.6,20.86,1.72,.08,.11,steel)
  panel(2,-10.94,4.98,20.86,.73,2.85,.38)
}

const steel='#10182c', dark='#060b19', trim='#273650', red='#ff2447'
const HALF=Math.PI/2, cool=[cyan,cyan,blue,ice,blue,violet], warm=[pink,coral,violet,pink,gold]
const neon=[...cool,...warm]
export function city({scene,atlas,mats}){
  const g=new Builder()
  const blocks=[], roofs=[]
  const {box,strip,glow,plane,tube,local}=Object.fromEntries(
    ['box','strip','glow','plane','tube','local'].map(k=>[k,g[k].bind(g)]))
  function panel(id,x,y,z,w,h,angle=0,power=1){
    const art=atlas.map.get(id)
    const ink=art?.ink??pink
    local(x,y,z,angle,()=>{
      box(0,0,-.23,w+.21,h+.21,.42,dark)
      box(0,0,-.022,w+.085,h+.085,.044,scale(ink,.52))
      if(art)plane(0,0,.01,w,h,[power,power,power],'sign',art)
      else plane(0,0,.01,w,h,[power,power,power],'poster')
      glow(0,0,.27,w*2.5,h*1.8,ink,(id===0?.13:.255)*power)
    })
  }
  function mast(x,y,z,h,color=red){
    box(x,y+h*.2,z,.24,h*.4,.28,trim)
    box(x,y+h*.5,z,.098,h,.098,steel)
    strip(x,y+h,z,.16,.27,.16,color)
    glow(x,y+h+.1,z,2.8,2.8,color,1.3)
  }
  function building(x,z,w,d,h,detail=1,hue=pick(neon)){
    // Leave the train corridors open through the inner blocks.
    for(const track of [-56,73]){
      if(Math.abs(x)<105 && Math.abs(z-track)<d*.5+3.3){
        z=track+(z>=track?1:-1)*(d*.5+3.3)
      }
    }
    blocks.push({x,z,w,d,h})
    const col=pick(['#8bacdf','#baaff6','#caeaff','#8098b2','#a9cbea','#7d94dd'])
    const fx=w/2, fz=d/2
    const tier=random()<.47 && h>36
    const bh=tier?h*rand(.61,.86):h
    const near=Math.abs(x)<57&&Math.abs(z)<136
    const shape=Math.abs(Math.floor(x*11+z*3))%5
    const radius=Math.min(w,d)*[.14,.38,.105,.24,.45][shape]
    const shell=(y,w,h,d,col,kind='solid',factor=1)=>{
      if(near)deck(g,x,y,z,w,h,d,Math.min(radius*factor,w*.486,d*.486),col,kind)
      else box(x,y,z,w,h,d,col,kind)
    }
    shell(bh*.5,w,bh,d,col,'wall')
    if(tier){
      shell(bh,w+.5,1,d+.5,steel)
      shell((bh+h)*.5,w*.78,h-bh,d*.81,col,'wall',.78)
      if(detail)shell(bh+.3,w+.59,.13,d+.6,hue,'light')
    }
    const rw=w*(tier?.78:1),rd=d*(tier?.81:1)
    shell(h+.26,rw+.38,.64,rd+.35,steel,'solid',tier?.78:1)
    if(random()<.52)shell(h-.24,rw+.2,.15,rd+.21,scale(hue,.84),'light',tier?.78:1)
    if(!detail)return
    roofs.push({x,z,w:rw,d:rd,h,hue,near,shape,radius:radius*(tier?.78:1)})
    const height=rand(1,4)
    box(x,h+height/2,z,rw*.6,height,rd*.64,dark)
    for(let i=0;i<3;i++){
      box(x+rand(-rw,rw)*.32,h+height,z+rand(-rd,rd)*.34,rand(1,3),rand(1,4),rand(1,3),steel)
    }
    if(random()<.76)mast(x+rw*.24,h,z,rw*rand(.32,.85))
    if(random()<.54)mast(x-rw*.29,h,z-rd*.22,rw*rand(.22,.51))
    for(const side of [-1,1]){
      const k=x+side*(fx-(near?radius+.22:.48))
      box(k,bh*.5,z,.91,bh,d+.46,dark)
      box(k+side*.13,bh*.5,z+fz-.58,.21,bh,1.27,steel)
      if(random()<.49){
        const size=bh*rand(.15,.72)
        strip(k,bh-size*.5-1,z+fz+.256,.17,size,.038,hue)
        glow(k,bh-size*.48,z+fz+.4,3,size*1.37,hue,.28)
      }
      box(x,bh*.5,z+side*(fz-(near?radius+.31:1)),w+.54,bh,.57,steel)
    }
    const interval=pick([6,9,12,18])
    for(let y=interval;y<bh;y+=interval){
      shell(y,w+.68,.4,d+.61,steel)
      if(random()<.22)shell(y-.27,w+.57,.09,d+.52,scale(hue,.69),'light')
    }
    if(detail===1 && random()<.48){
      const side=x<0?1:-1
      panel(pick([10,16,17,22,23,25,32,33]),x,bh-5,z+fz+.5,w*.74,w*.27,0,.87)
      if(h>55)panel(pick([1,5,7,9]),x+side*(fx+.38),bh-18,z,4,18,side*HALF)
    }
    if(near){
      // Tapered external ribs, recessed spandrels and cable conduits.
      const side=x<0?1:-1
      const gap=d-2*radius
      for(let zz=-gap*.5;zz<=gap*.5+.1;zz+=1.55){
        box(x+side*(fx+.1),bh*.5,z+zz,.235,bh,.116,trim)
        box(x+side*(fx+.235),bh*.5,z+zz,.035,bh,.075,steel)
      }
      if(shape===0||shape===3){
        for(let y=3;y<bh-.1;y+=3.12)
          shell(y,w+.28,.135,d+.28,'#243047')
      }
      if(detail===2){
        for(let j=0;j<3;j++){
          const zz=z-gap*.33+j*.37
          g.pipe([[x+side*(fx+.31),6,zz],[x+side*(fx+.42),8,zz],[x+side*(fx+.86),10,zz],[x+side*(fx+.86),14,zz],[x+side*(fx+.41),15,zz],[x+side*(fx+.41),bh,zz]],.136,trim,.64,16)
          for(let y=15.5;y<bh;y+=3.3)g.cyl([x+side*(fx+.41),y,zz],.174,.126,'#47526b','y',.63,8)
        }
      }
    }
    if(detail===2){
      for(let i=0;i<9;i++){
        const side=x<0?1:-1
        const zz=z+rand(-.42,.42)*(d-2*radius),mid=rand(.3,.61)*bh
        const pw=rand(.2,1.8)
        box(x+side*fx,mid,zz,rand(.5,1.6),mid*1.45,pw,steel)
        if(random()<.42)
          strip(x+side*(fx+.82),mid,zz,.09,bh*.4,.13,scale(hue,.76))
      }
    }
  }

  // Skyline. Keep a clear view corridor towards the spire at the end of the road.
  for(let i=-8;i<=8;i++)for(let j=-9;j<=7;j++){
    const x=i*27+rand(-4,4),z=j*28+rand(-4,4)
    if(Math.abs(x)<54 && Math.abs(z)<153)continue
    if(z<0 && Math.abs(x)<36)continue
    const h=rand(30,122)*(Math.abs(x)<80 && z<0?.56:1)
    building(x,z,rand(12,22),rand(14,23),h,Math.hypot(x,z)<153?1:0)
  }
  for(const s of [-1,1]){
    for(let i=0;i<7;i++){
      const z=-124+i*39
      building(s*46,z,16,rand(17,25),rand(34,82),1,pick(s<0?cool:warm))
    }
  }

  function spire(x,z){
    local(x,0,z,0,()=>{
      box(0,24,0,22,48,23,'#c0d6ff','wall',17,18)
      box(0,65,0,12,46,13,'#b2ceff','wall',9,10)
      for(let i=0;i<8;i++){
        local(0,0,0,i*Math.PI/4,()=>{
          const end=i%2?65:86
          tube([0,0,13],[0,end,5.3],1.72,steel,'solid',6,.54)
          tube([0,13,12.5],[0,end,5.78],.27,cyan,'light',5,.16)
          box(0,76,5,.24,21,.25,ice,'light')
        })
      }
      for(let i=0;i<6;i++){
        box(0,85+i*1.23,0,12-i*.9,1.2,12-i*.9,steel)
        strip(0,85.4+i*1.23,0,12.2-i*.9,.21,12.2-i*.9,i%2?cyan:ice)
      }
      tube([0,90,0],[0,111,0],3,steel,'solid',12,.43)
      for(let i=0;i<4;i++)local(0,0,0,i*HALF,()=>{
        tube([0,91,3.1],[0,113,.2],.34,ice,'light',5,.14)
      })
      mast(0,110,0,9)
      g.ring(0,83,0,15,.47,cyan,.09)
      g.ring(0,84,0,15,.13,ice,.09)
      g.ring(0,78,0,10.5,.21,cyan,.09)
      for(let i=0;i<12;i++)local(0,0,0,i*Math.PI/6,()=>{
        tube([0,77,5],[0,83+Math.sin(i*Math.PI/6)*1.35,14.8],.13,trim)
        glow(0,83+Math.sin(i*Math.PI/6)*1.35,15,5,6,cyan,1)
      })
      glow(0,84,15,61,27,cyan,.2)
      glow(0,104,4,12,41,ice,.61)
      glow(0,42,14,49,89,blue,.7)
    })
    blocks.push({x,z,w:22,d:23,h:113})
  }
  spire(-5,-144)
  for(const s of [-1,1]){
    building(s*18,-121,13,18,s>0?45:35,1,blue)
    building(s*27,-95,21,18,s>0?70:52,1,s<0?cyan:pink)
    building(s*19,-72,13,21,s<0?42:26,1)
    building(s*24,-43,18,24,s<0?56:48,2,s<0?blue:violet)
    building(s*22,54,15,19,48,2)
    building(s*24,91,15,26,72,1)
    building(s*20,124,15,20,56,1)
    building(s*8,149,12,20,74,1,pink)
  }
  building(-24,2,18,28,69,2,cyan)
  building(-24,-21,17,14,39,2,blue)
  building(-23,32,17,19,54,2,blue)
  building(25,-10,18,26,61,2,pink)
  building(24,27,18,26,65,2,violet)
  building(34,10,10,14,41,1)
  building(23.8,7,5,8,24,2,pink)
  // Vertical marquees, their brackets, and the big corner display.
  function blade(id,x,y,z,w,h,angle=0){
    const s=Math.sign(x)
    for(const m of [-.43,.43])box(s*(Math.abs(x)+1.9),y+h*m,z-.18,4,.18,.22,trim)
    panel(id,x,y,z,w,h,angle)
    local(x,y,z,angle,()=>panel(id,0,0,-.49,w,h,Math.PI,.8))
    for(const k of [-1,1])strip(x+k*w*.49,y,z+.05,.041,h*.96,.04,atlas.map.get(id).ink)
  }
  blade(0,-12.64,12.46,11.6,2.95,11.96,.12)
  blade(1,-11.86,9.6,.7,2.3,8.4,.11)
  blade(6,-13.1,8.25,-9,2.25,8.1,.06)
  blade(3,-13.8,18,-19,1.94,8,.12)
  blade(8,-12.6,9.5,-27,1.67,7.6)
  blade(5,12.45,9.5,-11.2,2.89,10.8,-.1)
  blade(9,13.65,15.5,-20,2.75,12)
  blade(4,12.6,15.4,-35,3.6,15,-.08)
  blade(34,13.17,9.88,18.25,1.8,7.18,-.1)
  blade(7,13.5,11,39,2.95,10,Math.PI)
  blade(3,-12.5,15,40,3.1,14,Math.PI)
  panel(10,-21,21.6,16.71,10,4.1,0)
  panel(22,-14.12,22.6,2,13,5.15,HALF)
  panel(26,14.1,21.3,22,11,4.45,-HALF)
  panel(13,21,21.4,-30.03,9.4,3.84)
  panel(16,-23,23.5,-30.19,11,4.45)
  panel(17,-19,6.1,16.72,6.3,2.32)
  local(16.66,13.26,6.83,-.63,()=>{
    box(0,0,-.56,11.9,17.22,.99,steel)
    panel('poster',0,0,0,10.8,16.2,0,.78)
    for(const k of [-1,1]){
      strip(5.68*k,0,.03,.09,16.92,.11,pink)
      strip(0,8.42*k,.03,11.46,.075,.04,pink)
      for(let i=0;i<6;i++)box(5.7*k,7-i*2.84,.07,.32,.38,.19,trim)
    }
    for(let i=0;i<12;i++)box(-5.38+i*.98,-8.96,-.6,.8,.66,.68,dark)
    glow(-4,1,.2,9,22,pink,.25)
  })
  for(const side of [-1,1]){
    for(let j=0;j<4;j++){
      const z=-37-23*j
      if(j%2===0)blade((side===1?3:7)+j%3,side*11.7,rand(9,17),z,rand(1.9,2.7),rand(7,11))
    }
  }

  // Shop fronts, service doors, louvres, lit coves, canopies and street furniture.
  function shop(x,z,id,side){
    const tint=atlas.map.get(id).ink
    local(x,0,z,-side*HALF,()=>{
      box(0,2.63,-1.4,7.88,5.26,2.8,steel)
      box(0,1.56,.027,7.72,3.12,.1,scale(tint,.27))
      for(let i=-3;i<=3;i++){
        box(i,1.52,.12,.89,2.86,.08,'#0e1934')
        plane(i,1.68,.17,.78,2.24,scale(tint,rand(.1,.5)),'light')
        for(let j=0;j<5;j++)plane(i,rand(.7,2.7),.18,.79,.045,steel)
        box(i-.48,1.64,.21,.063,3.18,.1,dark)
      }
      for(let i=0;i<4;i++){
        const tx=rand(-3,3)
        const w=rand(.4,.9),h=rand(.8,1.52)
        g.cyl([tx,.23+h*.4,.52],w*.42,h*.82,steel,'y',.31,12,w*.32)
        g.cyl([tx,.23+h*.8,.52],w*.37,.078,trim,'y',.59,12)
        g.cyl([tx,.23+h*.85,.52],w*.27,.12,dark,'y',.33,12,w*.18)
        g.torus([tx,.2+h*.77,.52],w*.345,.014,tint,'y',-1,12)
      }
      g.round([0,3.27,.46],[7.97,.22,1.54],.099,dark,.34)
      g.pipe([[-3.7,.24,.285],[-3.7,2.79,.285],[-3.18,3.05,.314],[3.18,3.05,.314],[3.7,2.79,.285],[3.7,.24,.285]],.051,trim,.72,32)
      for(const s of [-1,1]){
        g.pipe([[s*.16,1.04,.197],[s*.16,1.15,.304],[s*.16,1.618,.304],[s*.16,1.73,.197]],.027,'#9eb0b8',.74,12)
        for(let j=0;j<4;j++)box(3.53*s,3.65+j*.34,.27,.16,.235,.48,trim)
      }
      strip(0,3.23,1.25,7.96,.079,.078,tint)
      strip(0,3.14,.96,7.56,.05,.14,ice)
      if(side>0 || ![17,9,1,-15].includes(z))panel(id,0,4.27,.15,6.8,1.65)
      for(const k of [-1,1]){
        box(k*3.83,2.62,.17,.31,5.22,.58,dark)
        strip(k*3.83,2,.49,.05,1.84,.035,tint)
      }
      glow(0,2.1,.62,10,6,tint,.37)
      if(random()<.43){
        g.round([2.64,1.145,.97],[1.13,1.924,.86],.086,trim,.34)
        g.round([2.64,.49,1.39],[.74,.178,.047],.019,dark,.29)
        for(let j=0;j<3;j++)for(let k=0;k<6;k++){
          const p=[2.226+k*.158,1.759-j*.287,1.438]
          g.cyl(p,.061,.207,[coral,cyan,gold,ice][(k+j)%4],'y',.38,8)
          g.cyl(p,.062,.092,'#e5d3be','y',.22,8)
        }
        plane(2.64,1.27,1.41,1,1.24,scale(tint,.78),'light')
        for(let k=0;k<4;k++)box(2.64,.77+k*.28,1.425,1.06,.044,.022,dark)
      }
    })
  }
  for(const s of [-1,1]){
    for(let n=-14;n<15;n++){
      const z=n*8+1
      if([25,-31,-63,73,-95].includes(z))continue
      shop(s*13.68,z,10+((n*7+(s<0?31:27)+120)%24),s)
    }
    box(s*12.4,.105,0,5.1,.21,290,steel)
    for(let i=-24;i<=24;i++){
      const z=i*5.8
      box(s*9.96,.18,z,.33,.36,5.76,trim)
      const color=s<0?cyan:pink
      strip(s*9.78,.23,z,.05,.068,4.72,scale(color,.8))
      for(const k of [-1,1]){
        g.cyl([s*10.3,.587,z+k*2.8],.102,1.031,trim,'y',.51,10,.084)
        g.cyl([s*10.3,.97,z+k*2.8],.093,.074,ice,'y',-1,10)
        g.cyl([s*10.3,.245,z+k*2.8],.137,.18,steel,'y',.31,10,.104)
      }
      // Keep the signed service roads open. Every other two-post span is solid.
      const crossing=[-10,4,12].includes(i)
      if(i%2===0 && !crossing){
        g.cyl([s*10.3,.98,z],.059,5.72,trim,'z',.63,12)
        g.cyl([s*10.3,.59,z],.038,5.72,steel,'z',.53,9)
        for(const k of [-1,1])g.cyl([s*10.3,.98,z+k*2.42],.062,.30,ice,'z',-1,9)
      }
      if(crossing)for(const k of [-1,1]){
        strip(s*9.67,.028,z+2.57*k,.37,.026,.18,cyan)
        strip(s*10.32,.216,z+2.57*k,.54,.012,.18,cyan)
      }
    }
    for(let i=-7;i<8;i++){
      const z=19*i+6.3
      const x=s*10.7
      g.cyl([x,.82,z],.204,1.64,trim,'y',.46,14,.142)
      for(const y of [.31,.62,1.57])g.torus([x,y,z],.19,.027,steel,'y',.44,14)
      tube([x,0,z],[x,6.22,z],.102,trim)
      g.pipe([[x,5.12,z],[x,6.22,z],[x-s*.19,6.63,z],[x-s*.68,6.9,z],[x-s*1.8,6.95,z]],.105,trim,.47,14,8)
      g.round([x-s*2.42,7,z],[1.65,.18,.36],.086,steel,.49)
      strip(x-s*2.42,6.9,z,1.52,.1,.35,ice)
      glow(x-s*2.33,6.82,z,5.2,2.1,ice,.83)
      glow(x-s*2.31,5.8,z,4.6,5.4,cyan,.19)
      for(let j=0;j<2;j++)strip(x,.79+j*.24,z,.36,.07,.36,gold)
    }
  }
  // Close each end of the boulevard just beyond the marked return lane.
  for(const end of [-1,1]){
    const z=131.52*end
    for(let j=-4;j<=4;j++){
      const x=2.1*j
      box(x,.31,z,2.07,.62,.57,steel)
      box(x,.78,z,1.98,.57,.23,trim)
      box(x,.81,z-end*.124,1.92,.42,.04,dark)
      strip(x,.22,z-end*.29,1.79,.048,.04,cyan)
      for(const k of [-1,0,1])for(const d of [-1,1]){
        tube([x+k*.49,.8,z-end*.15],[x+k*.49+end*.21,.8+d*.146,z-end*.15],.035,gold,'light',6)
      }
      if(j%2===0){
        g.cyl([x,1.22,z],.084,.4,steel,'y',.44,12)
        g.cyl([x,1.45,z],.124,.15,coral,'y',-1,12)
        glow(x,1.47,z-end*.13,1.1,1.1,coral,1.2)
      }
    }
  }
  // Elevated transit line and service bridges.
  function viaduct(z,y){
    box(0,y,z,188,1.16,4.2,dark)
    for(let side of [-1,1]){
      box(0,y+.34,z+side*2.09,188,.43,.36,trim)
      strip(0,y+.26,z+side*2.28,188,.095,.09,cyan)
      strip(0,y-.36,z+side*2.21,188,.07,.08,blue)
      for(let j=0;j<3;j++)box(0,y+.64+.21*j,z+side*2.06,188,.04,.07,trim)
    }
    for(let j=-45;j<=45;j++){
      box(j*2,y-.19,z, .12,1.62,4.32,steel)
      if(j%3===0)strip(j*2,y-.49,z+2.2,.74,.11,.13,gold)
    }
    // Covered termini. The outboard bumper sits beyond the 27.52 m half-train.
    for(const side of [-1,1]){
      const x=side*79
      box(x,y+4.66,z,30,.42,5.72,steel)
      box(side*93.6,y+1.31,z,.63,1.42,3.69,trim)
      for(const k of [-1,1]){
        const edge=z+2.38*k
        box(x,y+.19,edge,30,1.0,.86,steel)
        strip(x,y+4.44,edge,29,.14,.14,cyan)
        strip(x,y+4.67,z+2.88*k,29,.13,.075,gold)
        for(let j=0;j<7;j++){
          const px=side*(64.5+j*4.8)
          box(px,y+2.54,edge,.32,3.96,.29,trim)
          strip(px,y+3.07,edge+.16*k,.15,1.77,.058,ice)
          if(j<6)box(px+side*2.4,y+1.37,edge,4.49,1.32,.13,dark)
        }
        strip(side*93.21,y+1.75,z+k,.11,.22,.62,coral)
      }
    }
    for(let i=-4;i<4;i++){
      const x=11.4+22.8*i
      box(x,y/2,z,1.56,y,2.6,steel, 'solid',2.1,2.6)
      box(x,y-1,z,4,1.06,3.1,steel,'solid',7,3.8)
      strip(x,y*.42,z+1.35,.084,y*.7,.06,cyan)
    }
  }
  viaduct(-56,9.6)
  viaduct(73,13.1)
  panel(20,5.8,9.39,-53.32,6.36,2.14)
  panel(15,-5.8,9.39,-53.34,6.36,2.14)
  // Festooned utility lines trace genuine catenary-like curves over the road.
  function wire(a,b,sag,r){
    let prev=a
    for(let i=1;i<=24;i++){
      const t=i/24
      const pt=a.map((f,j)=>f+(b[j]-f)*t)
      pt[1]-=4*sag*t*(1-t)
      tube(prev,pt,r,'#050819','solid',4)
      prev=pt
    }
  }
  for(let i=0;i<4;i++){
    wire([-16,19+i*.55,18],[19,27-i*.52,5],3.05+i*.45,i===1?.047:.024)
    wire([-16,11.8-i*.32,18],[ -15,14.5,-22],rand(2,4),.029)
    wire([-15,22.5+i*.53,-7],[16,13.5+i*.62,-18],rand(1.4,3.8),.038)
  }
  for(let i=0;i<3;i++)
    wire([13.72,14+i*.29,18],[14,13,-31],rand(3,5),.034)
  for(const s of [-1,1]){
    for(const z of [-26,29,63,-83]){
      const x=s*10.25
      box(x,2.9,z,.145,5.8,.16,steel)
      box(x-s*1.8,5.85,z,3.68,.11,.14,trim)
      box(x-s*3.45,5.56,z,1.23,.53,.37,dark)
      for(let i=0;i<3;i++){
        const c=i===2?'#34ffbc':'#321726'
        strip(x-s*3.83+i*.37,5.56,z+.2,.23,.24,.08,c)
        if(i===2)glow(x-s*3.83+i*.37,5.56,z+.4,1.6,1.5,c,.73)
      }
    }
  }
  // Roof service decks, condenser banks, rail lights and aerials.
  for(const {x,z,w,d,h,hue,near,shape,radius} of roofs){
    local(x,h+.6,z,0,()=>{
      const a=w/2,b=d/2
      if(near){
        deck(g,0,.2,0,w+.33,.42,d+.31,radius,trim)
        deck(g,0,.46,0,w+.39,.074,d+.38,radius,scale(hue,.66),'light')
        for(const s of [-1,1]){
          for(const side of [-1,1]){
            const px=s*a*.694, pz=side*b*.294
            const R=Math.min(w,d)*.075
            g.cyl([px,1.05,pz],R,1.38,steel,'y',.37,18,R*1.12)
            g.cyl([px,1.71,pz],R*.97,.125,dark,'y',.31,18)
            g.torus([px,1.84,pz],R,.074,trim,'y',.61,18)
            for(let j=0;j<6;j++)local(px,1.818,pz,j*Math.PI/3,()=>box(.391*R,0,0,.793*R,.076,.207*R,trim))
            g.cyl([px,1.87,pz],R*.21,.16,trim)
            g.pipe([[px,1.32,pz],[px,1.22,0],[px,.84,-pz]],.13,trim,.42,8)
          }
          mast(s*a*.52,.16,b*.5,1.16,red)
        }
        const top=rand(2.8,6.2)
        deck(g,0,top*.5,0,w*.57,top,d*.56,Math.min(w,d)*.12,steel)
        for(let j=0;j<5;j++)deck(g,0,top-.39*j,0,w*.593,.177,d*.586,Math.min(w,d)*.12,j===1?hue:trim,j===1?'light':'solid')
        if(shape===1||shape===3){
          const R=Math.min(w,d)*.205
          g.cyl([0,top+1.56,0],R,3.14,trim,'y',.47,32,R*.78)
          for(let j=0;j<=6;j++)g.torus([0,top+.44*j,0],R*(1.02-.03*j),.08,j===5?hue:steel,'y',j===5?-1:.56,28)
          mast(0,top+3,0,R*3)
        }else{
          for(let i=0;i<3;i++)g.cyl([(i-1)*w*.154,top+.64,0],w*.057,1.33,trim)
          mast(-a*.29,top,0,5.7,coral)
        }
        if(Math.abs(x)<36&&h>52){
          const side=x<0?1:-1
          panel(pick([10,16,17,22,23,25,32,33]),side*(a+.94),-6,0,d*.68,d*.27,side*HALF,.85)
        }
        return
      }
      for(const s of [-1,1]){
        box(s*(a-.16),.23,0,.36,.53,d,trim)
        box(0,.23,s*(b-.15),w,.53,.35,trim)
        if(h>36)strip(0,.44,s*b,w,.086,.19,scale(hue,.73))
        for(let i=0;i<3;i++){
          const px=s*a*.797, pz=d*(i-1)*.24
          box(px,.42,pz,w*.125,.84,d*.2,steel)
          for(let j=-2;j<=2;j++)box(px,.862,pz+j*d*.034,w*.11,.046,.16,trim)
        }
        for(const k of [-1,1]){
          box(s*a,.52,k*b,.23,1.1,.23,steel)
          strip(s*a,1.1,k*b,.2,.15,.2,red)
          glow(s*a,1.17,k*b,1.65,1.65,red,.76)
        }
      }
      const height=rand(2.8,6.2)
      box(0,height*.5,0,w*.52,height,d*.52,steel)
      for(let j=0;j<4;j++)
        box(0,height-.3-j*.39,0,w*.55,.21,d*.55,j===0?trim:dark)
      strip(0,height-.49,0,w*.537,.16,d*.537,hue)
      if(h>43){
        box(0,height+.12,0,w*.57,.29,d*.57,trim)
        for(let i=0;i<4;i++)box((i-1.5)*w*.125,height+.38,0,w*.098,.28,d*.44,dark)
        mast(-a*.44,height,0,rand(3,10),coral)
        if(Math.abs(x)<36 && h>52){
          const side=x<0?1:-1
          panel(pick([10,16,17,22,23,25,32,33]),side*(a+.94),-6,0,d*.68,d*.27,side*HALF,.85)
        }
      }
    })
  }
  market(g,panel)
  scene.add(g.build(mats))
  return blocks
}
