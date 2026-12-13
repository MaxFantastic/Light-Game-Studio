import * as T from 'three'
import {Builder,scale,rgb} from './geometry.js'
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
export {scale}
export const PI=Math.PI, TAU=PI*2
export const power=(x,n)=>Math.sign(x)*Math.abs(x)**n
const vec=p=>new T.Vector3(...p)
const cache=new Map()

// The batch UV set doubles as a roughness and material mask on untextured meshes.
// UV.x > 1 flags a polished surface and UV.y stores reflectance.
export class Model extends Builder {
  add(geom,p,color,finish=.3,axis='y',angle=0){
    const batch=this.batch(finish<0?'light':'solid'), base=batch.positions.length/3
    const c=rgb(color), a=geom.attributes.position, cos=Math.cos(angle),sin=Math.sin(angle)
    for(let i=0;i<a.count;i++){
      let x=a.getX(i), y=a.getY(i), z=a.getZ(i)
      if(axis==='x')[y,z]=[y*cos-z*sin,z*cos+y*sin]
      if(axis==='y')[x,z]=[x*cos+z*sin,z*cos-x*sin]
      if(axis==='z')[x,y]=[x*cos-y*sin,y*cos+x*sin]
      batch.positions.push(...this.point(p[0]+x,p[1]+y,p[2]+z))
      batch.colors.push(...c)
      batch.tex.push(2,1-finish)
    }
    if(geom.index)for(const i of geom.index.array)batch.idx.push(base+i)
    else for(let i=0;i<a.count;i++)batch.idx.push(base+i)
  }
  round(p,size,r,color,finish=.33,axis='y',angle=0){
    const key=[...size,r].join('/')
    if(!cache.has(key))cache.set(key,new RoundedBoxGeometry(...size,1,r))
    this.add(cache.get(key),p,color,finish,axis,angle)
  }
  cyl(p,r,h,col,axis='y',finish=.3,segs=16,rt=r){
    const key=['c',rt,r,h,segs].join('/')
    if(!cache.has(key))cache.set(key,new T.CylinderGeometry(rt,r,h,segs))
    this.add(cache.get(key),p,col,finish,axis==='x'?'z':'x',axis==='y'?0:PI/2)
  }
  pipe(nodes,r,c,finish=.3,div=12,sides=6,closed=false){
    const path=new T.CatmullRomCurve3(nodes.map(vec),closed)
    this.add(new T.TubeGeometry(path,div,r,sides,closed),[0,0,0],c,finish)
  }
  torus(p,r,t,col,axis='z',finish=.3,count=32){
    const k=['t',r,t,count].join('/')
    if(!cache.has(k))cache.set(k,new T.TorusGeometry(r,t,6,count))
    this.add(cache.get(k),p,col,finish,axis==='x'?'y':'x',axis==='z'?0:PI/2)
  }
  grid(n,m,fn,color,finish=.32,flip=false,loop=true){
    const b=this.batch(finish<0?'light':'solid'), base=b.positions.length/3, c=rgb(color)
    const stride=loop?n:n+1
    for(let j=0;j<=m;j++)for(let i=0;i<stride;i++){
      b.positions.push(...this.point(...fn(i/n,j/m,j)))
      b.colors.push(...c);b.tex.push(2,1-finish)
    }
    for(let j=0;j<m;j++)for(let i=0;i<n;i++){
      const a=base+j*stride+i, d=base+j*stride+(i+1)%stride
      if(flip)b.idx.push(a,a+stride,d,d,a+stride,d+stride)
      else b.idx.push(a,d,a+stride,d,d+stride,a+stride)
    }
  }
  // Cross sections are [longitudinal station, half width, belt line, half height].
  hull(sections,n,exponent,col,finish=.52,offset=0,bulge=0){
    this.grid(n,sections.length-1,(u,v,k)=>{
      const [z,x,y,h]=sections[k], a=u*TAU
      const t=power(Math.sin(a),exponent)
      return [offset+x*power(Math.cos(a),exponent)*(1-bulge*t),y+h*t,z]
    },col,finish)
  }
}
