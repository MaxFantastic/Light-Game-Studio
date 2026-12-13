"""Blender 4.5 background build and Cycles rendering of the Godot snapshot."""
import bpy, sys, json, math
from pathlib import Path
import numpy as np
from mathutils import Vector
from math import pi, radians
root=Path(__file__).resolve().parents[1]
preview='--preview' in sys.argv
out=root/'artifacts/render'
out.mkdir(exist_ok=True)
scene_data=json.loads((root/'artifacts/godot.json').read_text())
world_data=json.loads((root/'assets/scene.json').read_text())
binary=(root/'artifacts/godot.bin').read_bytes()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name='Neon City 2089'
scene.render.engine='CYCLES'
prefs=bpy.context.preferences.addons['cycles'].preferences
for backend in ['OPTIX','CUDA']:
    try:
        prefs.compute_device_type=backend
        prefs.get_devices()
        if any(d.type==backend for d in prefs.devices):
            for d in prefs.devices:
                d.use=d.type==backend
                if d.use: print('Using',d.name,d.type,flush=True)
            scene.cycles.device='GPU'
            break
    except Exception as e:print(e)
scene.cycles.samples=6 if preview else 64
scene.cycles.use_denoising=True
scene.cycles.max_bounces=3
scene.cycles.transparent_max_bounces=64
scene.cycles.glossy_bounces=2
scene.cycles.diffuse_bounces=1
scene.cycles.sample_clamp_indirect=4
scene.render.resolution_x,scene.render.resolution_y=(1088,612) if preview else (2560,1440)
scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGB'
scene.render.filepath=str(out/('test.png' if preview else 'Neon-City.png'))
scene.world=bpy.data.worlds.new('Blue hour')
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.045,.135,.36,1)
def collection(name):
    c=bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c
arch=collection('01 • District')
fleet=collection('02 • Transit')
street=collection('03 • Avenue')
cameras=collection('04 • Cameras')
def obj(name,data,c):
    o=bpy.data.objects.new(name,data)
    c.objects.link(o)
    return o
def convert(p):return (p[0],-p[2],p[1])
def cam(name,pos,pitch,yaw):
    c=obj(name,bpy.data.cameras.new(name),cameras)
    c.location=convert(pos)
    c.rotation_euler=(pi/2+pitch,0,yaw)
    c.data.sensor_fit='VERTICAL'
    c.data.lens=c.data.sensor_height*.5/math.tan(radians(scene_data['fov'])*.5)
    c.data.clip_end=1000
    return c
pose=scene_data['camera']
scene.camera=cam('01 | Lingyun Avenue',pose[3],math.asin(pose[2][1]),math.atan2(pose[2][0],pose[2][2]))
for spot,title in zip(world_data['spots'][1:],['02 | Midnight market','03 | Skytrain','04 | Skyline']):
    cam(title,spot[1:4],spot[4],spot[5])
def mat(name):
    global tree
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.cycles.emission_sampling='NONE'
    tree=m.node_tree
    tree.nodes.clear()
    return m
def node(kind,x,y=0):
    n=tree.nodes.new('ShaderNode'+kind)
    n.location=(x,y)
    return n
def plug(n,k,v):
    if isinstance(v,bpy.types.NodeSocket):tree.links.new(v,n.inputs[k])
    else:n.inputs[k].default_value=v
def rgb(op,a,b,x,y=0,f=1.):
    n=node('MixRGB',x,y)
    n.blend_type=op
    plug(n,0,f);plug(n,1,a);plug(n,2,b)
    return n.outputs[0]
def img(name,x,y):
    tex=node('TexImage',x,y)
    tex.image=bpy.data.images.load(str(root/'assets'/name),check_existing=True)
    tex.image.colorspace_settings.name='Non-Color'
    return tex
def emission(col,power,x,y=0):
    n=node('Emission',x,y)
    plug(n,0,col);plug(n,1,power)
    return n.outputs[0]
def output(shader,x):
    plug(node('OutputMaterial',x),0,shader)
def add_shader(a,b,x):
    n=node('AddShader',x)
    plug(n,0,a);plug(n,1,b)
    return n.outputs[0]
def attribute(name,x,y):
    n=node('Attribute',x,y)
    n.attribute_name=name
    return n.outputs['Color']
# Horizon light falls away to a cloudy indigo zenith.
tree=scene.world.node_tree
world_bg=tree.nodes.get('Background')
world_bg.location=(0,0)
direction=node('TexCoord',-1390,0).outputs['Generated']
dist=node('VectorMath',-1120,230)
dist.operation='DISTANCE'
plug(dist,0,direction);plug(dist,1,(-.024,.956,.295))
gradient=node('ValToRGB',-842,230)
plug(gradient,0,dist.outputs[1])
r=gradient.color_ramp
r.elements[0].color=(.10,.62,1.4,1)
r.elements[1].color=(.017,.008,.072,1)
r.elements[1].position=.73
r.elements.new(.185).color=(.055,.27,.84,1)
r.elements.new(.32).color=(.039,.052,.245,1)
clouds=node('TexNoise',-1080,-180)
plug(clouds,'Vector',direction)
plug(clouds,'Scale',11.);plug(clouds,'Detail',7.)
plug(clouds,'Roughness',.62)
cloud=node('MapRange',-750,-220)
for j,value in enumerate([clouds.outputs[0],.24,.74,.23,1.52]):plug(cloud,j,value)
plug(world_bg,0,rgb('MULTIPLY',gradient.outputs[0],cloud.outputs[0],-380,60))
mats={}
halo=mat('Glow • atmospheric scatter')
uv_node=node('TexCoord',-1040,100)
rad=node('VectorMath',-790,140);rad.operation='DISTANCE'
plug(rad,0,uv_node.outputs['UV']);plug(rad,1,(.5,.5,0.))
curve=node('MapRange',-570,140)
for j,value in enumerate([rad.outputs[1],0.,.5,1.,0.]):plug(curve,j,value)
falloff=node('Math',-330,60);falloff.operation='POWER'
plug(falloff,0,curve.outputs[0]);plug(falloff,1,3.25)
glow_col=attribute('Pigment',-385,320)
trans=node('BsdfTransparent',-30,-100)
output(add_shader(emission(glow_col,falloff.outputs[0],-30,235),trans.outputs[0],170),421)
mats['glow']=halo
for kind,power in [('light',2.75),('wall',1.13),('sign',1.66),('solid',1.12),('poster',1.14)]:
    mats[kind]=mat('City • '+kind)
    col=attribute('Pigment',-1080,360)
    if kind in ('wall','poster','sign'):
        col=rgb('MULTIPLY',col,img(kind+'.png',-1150,50).outputs[0],-770,350)
    col=rgb('ADD',col,attribute('Air',-820,-180),-520,330)
    gamma=node('Gamma',-300,250)
    plug(gamma,0,col);plug(gamma,1,2.17)
    core=emission(gamma.outputs[0],power,-70,280)
    if kind=='solid':
        gloss=node('BsdfAnisotropic',-50,-60)
        plug(gloss,'Color',(.046,.064,.087,1));plug(gloss,'Roughness',.36)
        core=add_shader(core,gloss.outputs[0],180)
    output(core,405)
def array(s,k,n,fmt='<f4'):
    start,count=s[str(k)]
    return np.frombuffer(binary,dtype=fmt,count=count//4,offset=start).reshape(-1,n)
def attr(mesh,name,c):
    v=mesh.color_attributes.new(name,'FLOAT_COLOR','POINT')
    v.data.foreach_set('color',np.column_stack((c,np.ones(len(c)))).astype('f').ravel())
def bake(v,c,kind):
    # Atmospheric perspective and bounced light from the two rows of signs.
    p=v[:,:3].copy()
    if kind=='poster':c=c*np.array([1.01,.88,1.03])
    lit=kind in ['sign','light','poster']
    delta=p-np.array(pose[3])
    distance=np.linalg.norm(delta,axis=1)[:,None]
    f=1-np.exp(-(np.maximum(0,distance-4)*.0049)**1.48)
    if lit:f=f**1.5
    ray=delta/np.maximum(distance,1)
    u=np.clip((ray[:,0:1]+.19*ray[:,2:3]+.26)/.74,0,1)
    u=u*u*(3-2*u)
    fog=np.array([.10,.44,.73])*(1-u)+np.array([.57,.16,.49])*u
    fog+=np.exp(-abs(ray[:,0:1]+.01)*4)*np.array([.03,.16,.22])
    fog*=1-np.clip((ray[:,1:2]-.09)*1.26,0,.77)
    fog*=.74+.26*np.clip(p[:,1:2]/18,0,1)
    spill=np.zeros_like(p)
    if not lit:
        t=np.exp(-.05*abs(p[:,1:2]-10)-.098*abs(abs(p[:,0:1])-11))
        spill=t*np.where(p[:,0:1]<0,[.01,.255,.49],[.48,.018,.25])*(.22+.12*np.sin(p[:,2:3]*.27))
    return c*(1-f),fog*f+spill*(1-f)
cache={}
for part in scene_data['parts']:
    model=part['id']
    container=obj(part['name'],None,arch if model=='model0' else fleet)
    container.location=convert(part['p'])
    container.rotation_euler.z=part['yaw']
    container.scale=(part['size'],)*3
    for s in scene_data['meshes'][model]:
        kind=s['kind']
        key=model+' • '+kind
        if key not in cache:
            v=array(s,0,3)
            coords=v[:,[0,2,1]].copy()
            coords[:,1]*=-1
            faces=array(s,12,3,'<i4')[:,[0,2,1]].copy()
            uv=array(s,4,2).copy()
            uv[:,1]=1.-uv[:,1]
            color=array(s,3,4)[:,:3]
            if kind=='glow':
                # Camera-facing discs with radial additive falloff.
                extent=array(s,4,2)
                coords[:,0]+=extent[:,0]
                coords[:,2]+=extent[:,1]
                uv=(np.sign(extent)+1)*.5
            m=bpy.data.meshes.new(key)
            m.vertices.add(len(v));m.vertices.foreach_set('co',coords.ravel())
            m.loops.add(faces.size);m.loops.foreach_set('vertex_index',faces.ravel())
            m.polygons.add(len(faces));m.polygons.foreach_set('loop_start',np.arange(0,faces.size,3,dtype='i'))
            m.update()
            m.uv_layers.new().data.foreach_set('uv',uv[faces].ravel())
            tint,air=bake(v,color,kind) if model=='model0' else (color,np.zeros_like(color))
            if kind=='glow':
                tint=(color**1.6)*.94
                air=np.zeros_like(color)
            attr(m,'Pigment',tint);attr(m,'Air',air)
            m.materials.append(mats[kind])
            cache[key]=m
        child=obj(key,cache[key],arch if model=='model0' else fleet)
        child.parent=container
        if kind=='glow':
            child.visible_glossy=False
            child.visible_shadow=False
            child.visible_diffuse=False
# Wet tarmac with reflected neon and broken puddles.
ground=mat('Rain • puddle microstructure')
pos=node('NewGeometry',-1550).outputs['Position']
def road_noise(scale,y):
    mult=node('VectorMath',-1320,y)
    mult.operation='MULTIPLY'
    plug(mult,0,pos);plug(mult,1,scale)
    n=img('noise.png',-1090,y)
    plug(n,0,mult.outputs[0])
    return node_separate(n.outputs[0],-770,y)
def node_separate(socket,x,y):
    n=node('SeparateXYZ',x,y)
    plug(n,0,socket)
    return n.outputs
a=road_noise((.09,.14,.1),0)
b=road_noise((.024,.104,.1),-490)
ramp=node('MapRange',-450,-360)
for i,x in enumerate([a[0],.18,.86,.035,.235]):plug(ramp,i,x)
bump=node('Bump',-335,130)
plug(bump,'Distance',.011);plug(bump,'Strength',.74)
plug(bump,'Height',rgb('MIX',b[1],a[2],-539,230,.16))
g=node('BsdfAnisotropic',-82,300)
plug(g,'Roughness',ramp.outputs[0]);plug(g,'Color',(.45,.48,.53,1));plug(g,'Normal',bump.outputs[0])
asphalt=add_shader(emission((.003,.005,.013,1),1.,-100,-120),g.outputs[0],155)
output(asphalt,383)
def plane(name,x,y,w,d,z,material):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),(x-w/2,y+d/2,z)],[],[(0,1,2,3)])
    mesh.materials.append(material)
    return obj(name,mesh,street)
plane('Asphalt',0,0,840,840,0,ground)
for name,col in [('Ivory',(.14,.19,.26,1)),('Amber',(.24,.094,.024,1))]:
    paint=mat('Markings • '+name)
    g=node('BsdfAnisotropic',-210,250)
    plug(g,'Roughness',.23);plug(g,'Color',(.24,.27,.29,1))
    output(add_shader(emission(col,.75,-180),g.outputs[0],50),280)
    for side in [-1,1]:
        x=side*.17
        if name=='Amber':
            plane('Median',x,0,.072,268,.003,paint)
        else:
            for i in range(-16,17):plane('Lane',side*4.84,i*8-2,.127,3.3,.006,paint)
            for x in [9.,9.29]:plane('Edge',side*x,0,.099,268,.005,paint)
            for y in range(-120,127,44):
                for x in range(1,10):plane('Crossing',side*x,y,.55,2.8,.008,paint)
# Fine illuminated droplets seen against the dark storefronts.
rain=mat('Rain • silver')
output(emission((.19,.38,.71,1),.85,-200),15)
rng=np.random.default_rng(2089)
verts=[];faces=[]
for x,y,z in rng.uniform([-24,-29,.4],[24,27,30],(3250,3)):
    h=rng.uniform(.07,.35)
    i=len(verts)
    verts.extend([(x,y,z),(x+.004,y,z),(x+.004+.12*h,y,z+h),(x+.12*h,y,z+h)])
    faces.append((i,i+1,i+2,i+3))
mesh=bpy.data.meshes.new('Rain streaks')
mesh.from_pydata(verts,[],faces)
mesh.materials.append(rain)
obj('Rain',mesh,street)
scene.use_nodes=True
comp=scene.node_tree
comp.nodes.clear()
layer=comp.nodes.new('CompositorNodeRLayers')
layer.location=(-450,0)
glow=comp.nodes.new('CompositorNodeGlare')
glow.location=(-130,0)
glow.glare_type='FOG_GLOW'
glow.quality='HIGH'
for key,value in [('Threshold',.58),('Strength',.92),('Size',.58)]:
    sock=glow.inputs.get(key)
    if sock:sock.default_value=value
composite=comp.nodes.new('CompositorNodeComposite')
composite.location=(200,0)
comp.links.new(layer.outputs['Image'],glow.inputs['Image'])
comp.links.new(glow.outputs['Image'],composite.inputs['Image'])
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.overlay.show_overlays=False
            area.spaces.active.shading.color_type='MATERIAL'
            area.spaces.active.clip_end=1000
if not preview:
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Neon-City.blend'))
bpy.ops.render.render(write_still=True)
if not preview:
    scene.cycles.samples=32
    scene.render.resolution_percentage=75
    for camera,file in zip(list(cameras.objects)[1:],['Market','Station','Skyline']):
        scene.camera=camera
        scene.render.filepath=str(out/(file+'.png'))
        bpy.ops.render.render(write_still=True)
