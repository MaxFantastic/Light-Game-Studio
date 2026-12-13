import * as T from 'three'

let state = 38627
export function random() {
  state = (Math.imul(1664525, state) + 1013904223) >>> 0
  return state / 4294967296
}
export const pick = list => list[Math.floor(random()*list.length)]
export const rand = (lo,hi) => lo + random()*(hi-lo)

export function canvas(w,h) {
  const c = document.createElement('canvas')
  c.width=w; c.height=h
  return c.getContext('2d')
}
export function texture(ctx, repeat=true) {
  const tex=new T.CanvasTexture(ctx.canvas)
  if (repeat) tex.wrapS=tex.wrapT=T.RepeatWrapping
  tex.anisotropy=4
  return tex
}

// One continuous elevation. Offsets, scale, and glazing color vary per building.
export function facade() {
  const c=canvas(2048,2048)
  const rect=(x,y,w,h,color)=>{ c.fillStyle=color; c.fillRect(x,y,w,h) }
  rect(0,0,2048,2048,'#050917')
  const palettes=[
    ['#294670','#3999bb','#7bbfd2','#508bd8','#b5e4ec','#459cb1'],
    ['#40508c','#c796aa','#696895','#d3b5ad','#ffbf8f','#806384'],
    ['#283966','#5677ac','#498cb5','#7cd6ff','#afe7fd','#3e76c4']]
  for(let row=0;row<64;row++){
    const y=row*32
    const palette=pick(palettes)
    const bright=random()<.18
    const shutter=random()<.1, low=random()<.15
    rect(0,y,2048,31,pick(['#101a2d','#121d32','#0c1428','#0b1122']))
    rect(0,y,2048,2,'#233051')
    rect(0,y+4,2048,2,'#090e18')
    for (let col=0;col<64;col++){
      const x=col*32, h=low?8:20
      rect(x,y,2,31,'#060d20')
      rect(x+3,y+5,27,h+3,'#030818')
      const on=random()<(bright?.68:.24)
      const color=on?pick(palette):pick(['#080f21','#0f1830','#121c36','#0b152b'])
      rect(x+4,y+7,25,h,color)
      if (on){
        const drape=rand(2,16)|0
        rect(x+4,y+7,25,h,'#060b2680')
        rect(x+4,y+7,25,rand(2,5),color)
        if(random()<.7) rect(x+4,y+7,drape,h,'#060b2677')
        rect(x+5,y+6,24,2,'#c0f6ff55')
        for(let i=0;i<5;i++)rect(x+4+random()*21,y+7+h-random()*7,3,7,'#03102280')
      }
      if (shutter || random()<.13) for(let i=2;i<h;i+=4)rect(x+4,y+7+i,25,2,'#030819a8')
      rect(x+15,y+7,2,h,'#03091dba')
      rect(x+4,y+7+h,25,3,'#070a17')
      if (random()<.12) rect(x+7,y+30,17,1,'#77b5ee')
    }
  }
  for (let i=0;i<64;i++){
    const x=i*32
    if(i%4===0){
      rect(x-4,0,10,2048,'#070b18')
      rect(x,0,2,2048,'#1e3050')
    }
    if(random()<.1)rect(x-2,0,35,2048,'#0409119a')
  }
  return texture(c)
}

export function noiseMap(){
  const ctx=canvas(512,512), im=ctx.createImageData(512,512)
  // Tileable value noise stored at several scales for asphalt, water and haze.
  for(let l=0;l<8;l++){
    const n=4<<l, f=n/512, map=Float32Array.from({length:n*n},random)
    for(let y=0,p=0;y<512;y++){
      const v=y*f, j=Math.floor(v), a=v-j, j1=((j+1)%n)*n
      for(let x=0;x<512;x++,p+=4){
        const u=x*f, i=Math.floor(u), b=u-i, i1=(i+1)%n
        const t=(map[i+n*j]*(1-b)+map[i1+n*j]*b)*(1-a)+(map[i+j1]*(1-b)+map[i1+j1]*b)*a
        im.data[p]+=Math.round(t*[80,56,38,28,20,14,10,8][l])
        if(l>=3) im.data[p+1]+=Math.round(t*[0,0,0,80,66,48,36,25][l])
        if(l===7)im.data[p+2]=t*255
        im.data[p+3]=255
      }
    }
  }
  ctx.putImageData(im,0,0)
  return texture(ctx)
}

export const cyan='#37edff', blue='#3186ff', pink='#ff207a', coral='#ff5441',
  gold='#ffac4c', ice='#a8fbff', violet='#9863ff'

export function signs(){
  const map=new Map()
  const font='"Microsoft YaHei","PingFang SC","Noto Sans CJK SC",sans-serif'
  const mono='Consolas, monospace'
  const sheet=canvas(2048,2048)
  // Every panel has a UV rectangle in this atlas. Lettering stays legible up close.
  function draw(id,x,y,w,h,ink,title,small,style=0){
    const ctx=sheet
    ctx.save();ctx.translate(x,y)
    ctx.beginPath();ctx.rect(0,0,w,h);ctx.clip()
    const v=h>w, logo=style===3
    ctx.fillStyle='#070b20';ctx.fillRect(0,0,w,h)
    ctx.fillStyle=ink;ctx.globalAlpha=style===2?.9:.084
    ctx.fillRect(6,6,w-12,h-12);ctx.globalAlpha=1
    const fg=style===2?'#091227':ink
    ctx.strokeStyle=fg;ctx.lineWidth=style===1?4:2
    ctx.strokeRect(11,11,w-22,h-22)
    if(style===1)ctx.strokeRect(18,18,w-36,h-36)
    function label(str,px,py,size,width,color,family=font,outline=false){
      ctx.font='900 '+size+'px '+family
      ctx.textAlign='center';ctx.textBaseline='middle'
      ctx.fillStyle=color;ctx.strokeStyle=color
      ctx.shadowColor=ink;ctx.shadowBlur=style===2?0:12
      if(outline){
        ctx.lineWidth=4;ctx.strokeText(str,px,py,width)
      } else {
        ctx.fillText(str,px,py,width)
        if(style!==2){
          ctx.shadowBlur=3;ctx.fillStyle='#ffffff75';ctx.fillText(str,px,py,width)
        }
      }
      ctx.shadowBlur=0
    }
    if(v){
      const d=Math.min(w*.86,(h-108)/title.length)
      ctx.fillStyle=fg
      for(let n=0;n<5;n++)ctx.fillRect(28+n*(w-54)/5,31,(w-54)/5-5,6)
      Array.from(title).forEach((l,i)=>label(l,w/2,(h-14)/2+(i-(title.length-1)/2)*d,d*.87|0,w*.79,fg,font,style===1))
      label(small,w/2,h-42,24,w*.72,fg,mono)
    } else if(logo) {
      ctx.save();ctx.translate(96,95);ctx.rotate(-.24)
      for (let i=0;i<5;i++){
        ctx.strokeStyle=ink;ctx.lineWidth=5
        ctx.beginPath();ctx.ellipse(0,0,70,15+11*i,.34*i,0,Math.PI*2);ctx.stroke()
      }
      ctx.restore()
      label(title,338,87,76,267,fg,'Arial, sans-serif')
      label(small,331,145,20,264,'#bffcff',mono)
    } else {
      label(title,w/2,h*.45,h*.56|0,w*.84,fg,font,style===1)
      label(small,w/2,h*.804,h*.128|0,w*.83,fg,mono)
    }
    ctx.restore()
    map.set(id,{u:(x+3)/2048,v:1-(y+h-3)/2048,w:(w-6)/2048,h:(h-6)/2048,ink})
  }
  const vertical=[
    [cyan,'星港電機','S T A R P O R T',1],[pink,'不夜城','NIGHT CITY',0],
    [coral,'深夜食堂','OPEN 24H',0],[gold,'光速快递','EXPRESS',2],
    [blue,'空中旅店','H O T E L',0],[pink,'极乐电玩','ARCADE',1],
    [ice,'義体工房','BIONIC',2],[violet,'银河剧场','GALAXY',0],
    [pink,'梦境制造','SOMNIA',0],[cyan,'未来通信','N E T',0],
    [coral,'雲上酒吧','SKY BAR',0]]
  vertical.forEach((e,i)=>draw(i===10?34:i,i*186,0,186,800,...e))
  const wide=[
    [cyan,'NOVA','O R B I T A L   L I N E',3],[pink,'霓 光 舞 厅','N E O N   D A N C E',1],
    [gold,'拉 麺','OPEN • 24 HOURS',2],[blue,'第 九 区','S E C T O R   0 9'],
    [coral,'居 酒 屋','夜  食    /    SAKE   &   GRILL'],[ice,'中央车站','C E N T R A L   S T A T I O N',2],
    [violet,'ECHO','D R E A M   S Y S T E M S',3],[pink,'K I R A','S Y N T H E T I C   L A B S'],
    [cyan,'光 年 速 运','L I G H T   Y E A R',0],[gold,'天 台 市 场','R O O F   M A R K E T'],
    [cyan,'凌 云 大 道','L I N G Y U N    A V E .    ↑',0],[coral,'禁止驶入','N O   E N T R Y',2],
    [pink,'P U L S E','M U S I C   /   2 0 8 9',3],[blue,'深 空 科 技','D E E P   S P A C E'],
    [ice,'夜 间 便 利','M I D N I G H T   M A R T'],[coral,'ZENITH','B E Y O N D   L I M I T S',3],
    [pink,'NITE  FM','N I G H T   R A D I O'],[ice,'雲 海 温 泉','O N S E N',1],
    [gold,'F A S T','S K Y   C A B   /   0 1'],[cyan,'東 方 薬 局','P H A R M A C Y',1],
    [blue,'空 港 线','S K Y L I N K   →',2],[gold,'夜 市','S T R E E T   F O O D'],
    [pink,'星 际 旅 行','S T A R   T R A V E L'],[cyan,'ZERO','A I R  /  S Y S T E M S',3]]
  wide.forEach((e,i)=>draw(10+i,(i%4)*512,800+(i>>2)*208,512,208,...e))
  return {map,tex:texture(sheet,false)}
}
