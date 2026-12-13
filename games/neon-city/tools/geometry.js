import * as T from 'three'
import {random} from './art.js'

const cache=new Map()
export function rgb(value){
  if(typeof value!=='string')return value
  if(!cache.has(value)){
    const n=parseInt(value.slice(1),16)
    cache.set(value,[(n>>16)/255,((n>>8)&255)/255,(n&255)/255])
  }
  return cache.get(value)
}
export const scale=(color,k)=>rgb(color).map(v=>v*k)
const unit={u:0,v:0,w:1,h:1}
class Batch{
  constructor(){this.positions=[];this.colors=[];this.tex=[];this.idx=[]}
  quad(a,b,c,d,color,uv=unit){
    const n=this.positions.length/3
    this.positions.push(...a,...b,...c,...d)
    const s=rgb(color)
    this.colors.push(...s,...s,...s,...s)
    const {u,v,w,h}=uv
    this.tex.push(u,v,u+w,v,u+w,v+h,u,v+h)
    this.idx.push(n,n+1,n+2,n+2,n+3,n)
  }
  mesh(mat,kind){
    // Draw inner streets first so the depth buffer rejects distant facades.
    if(kind==='wall'){
      const quads=[]
      for(let i=0;i<this.idx.length;i+=6){
        const k=this.idx[i]*3, p=this.positions
        const x=(p[k]+p[k+6])*.5, z=(p[k+2]+p[k+8])*.5
        quads.push({i,order:x*x+.18*z*z})
      }
      quads.sort((a,b)=>a.order-b.order)
      const source=this.idx
      this.idx=[]
      for(const {i} of quads)this.idx.push(...source.slice(i,i+6))
    }
    const g=new T.BufferGeometry()
    g.setAttribute('position',new T.Float32BufferAttribute(this.positions,3))
    g.setAttribute('shade',new T.Float32BufferAttribute(this.colors,3))
    g.setAttribute('uv',new T.Float32BufferAttribute(this.tex,2))
    g.setIndex(this.idx)
    return new T.Mesh(g,mat)
  }
}

// Static mesh batches keep the draw count independent of the number of windows.
export class Builder{
  constructor(){
    this.batches={}
    this.glows=[]
    this.origin=[0,0,0];this.rot=0;this.cos=1;this.sin=0
  }
  local(x,y,z,angle,fn){
    const prev=this.origin, rot=this.rot
    this.origin=this.point(x,y,z)
    this.rot+=angle; this.cos=Math.cos(this.rot);this.sin=Math.sin(this.rot)
    fn()
    this.origin=prev;this.rot=rot;this.cos=Math.cos(rot);this.sin=Math.sin(rot)
  }
  point(x,y,z){
    const [ox,oy,oz]=this.origin
    return [ox+x*this.cos+z*this.sin,oy+y,oz-x*this.sin+z*this.cos]
  }
  batch(kind){return this.batches[kind]??=new Batch()}
  plane(x,y,z,w,h,col,kind='solid',uv=unit){
    const l=x-w*.5,r=l+w,b=y-h*.5,t=b+h
    this.batch(kind).quad(this.point(l,b,z),this.point(r,b,z),this.point(r,t,z),this.point(l,t,z),col,uv)
  }
  // Chamfered vehicles and tapered tower tiers share this frustum primitive.
  box(x,y,z,w,h,d,col,kind='solid',topW=w,topD=d,shift=0){
    const l=x-w/2,r=x+w/2,b=y-h/2,t=y+h/2,f=z+d/2,k=z-d/2
    const L=x-topW/2,R=x+topW/2,F=z+topD/2+shift,K=z-topD/2+shift
    const a=this.point(l,b,f),m=this.point(r,b,f),c=this.point(r,b,k),e=this.point(l,b,k)
    const A=this.point(L,t,F),M=this.point(R,t,F),C=this.point(R,t,K),E=this.point(L,t,K)
    const s=this.batch(kind)
    const glow=kind==='light', wall=kind==='wall'
    const u=wall?random():0, v=wall?random():0
    const uv=width=>wall?{u,v,w:width/108,h:h/122}:unit
    s.quad(a,m,M,A,col,uv(w))
    s.quad(c,e,E,C,glow?col:scale(col,.8),uv(w))
    const side=glow?col:scale(col,.69)
    s.quad(m,c,C,M,side,uv(d))
    s.quad(e,a,A,E,side,uv(d))
    const end=wall?this.batch('solid'):s
    end.quad(A,M,C,E,wall?'#1b2540':glow?col:scale(col,1.35))
    end.quad(e,c,m,a,wall?'#060b18':glow?col:scale(col,.38))
  }
  strip(x,y,z,w,h,d,col){this.box(x,y,z,w,h,d,col,'light')}
  tube(a,b,r,color,kind='solid',steps=6,r2=r){
    const dir=new T.Vector3().fromArray(b).sub(new T.Vector3().fromArray(a)).normalize()
    const u=new T.Vector3(0,1,0)
    if(Math.abs(dir.y)>.96)u.set(0,0,1)
    u.cross(dir).normalize()
    const v=new T.Vector3().crossVectors(dir,u)
    let p,q
    for(let i=0;i<=steps;i++){
      const theta=i*2*Math.PI/steps
      const vec=u.clone().multiplyScalar(Math.cos(theta)).addScaledVector(v,Math.sin(theta))
      const m=this.point(a[0]+r*vec.x,a[1]+r*vec.y,a[2]+r*vec.z)
      const n=this.point(b[0]+r2*vec.x,b[1]+r2*vec.y,b[2]+r2*vec.z)
      if(i)this.batch(kind).quad(p,m,n,q,kind==='light'?color:scale(color,.8+.3*vec.y+.25*vec.z))
      p=m;q=n
    }
  }
  ring(x,y,z,r,thickness,col,tilt=0){
    const pt=t=>[x+Math.cos(t)*r,y+Math.cos(t)*r*tilt,z+Math.sin(t)*r]
    for(let i=0;i<80;i++)this.tube(pt(i*Math.PI/40),pt((i+1)*Math.PI/40),thickness,col,'light',4)
  }
  glow(x,y,z,w,h,color,power=.5){
    this.glows.push([...this.point(x,y,z),w,h,...scale(color,power)])
  }
  build(materials){
    const group=new T.Group()
    for(const [kind,batch] of Object.entries(this.batches)){
      if(batch.idx.length)group.add(batch.mesh(materials[kind],kind))
    }
    if(this.glows.length){
      const g=new T.InstancedBufferGeometry().copy(new T.PlaneGeometry())
      const attrib=(n,i,size)=>g.setAttribute(n,new T.InstancedBufferAttribute(
        new Float32Array(this.glows.flatMap(row=>row.slice(i,i+size))),size))
      attrib('offset',0,3);attrib('extent',3,2);attrib('shade',5,3)
      g.instanceCount=this.glows.length
      // Instance offsets are added by the shader, so include them in the bounds.
      const bounds=new T.Sphere(), orb=new T.Sphere()
      for(const [x,y,z,w,h] of this.glows){
        orb.center.set(x,y,z)
        orb.radius=.5*Math.hypot(w,h)
        bounds.union(orb)
      }
      g.boundingSphere=bounds
      const halos=new T.Mesh(g,materials.glow)
      halos.renderOrder=3;group.add(halos)
    }
    return group
  }
}
