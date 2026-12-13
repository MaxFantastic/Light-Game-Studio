extends Node3D

# Shared low-poly props. Bake each design into a single mesh with vertex colors.
const CYAN="55ffea"
const GOLD="ffc65c"
const RED="ff3056"
const STEEL="273547"
const TRIM="57617c"
const DARK="091321"
const ROOF=144.
const TONES=["67efff","fac557","d3a2ff"]
var library={}
var surface:SurfaceTool
var material=ShaderMaterial.new()
var lift:Node3D
var ship:Node3D
var projector:Node3D
var guard_nodes=[]
var beams=[]
var caches=[]
var stations=[]

func geometry(m:PrimitiveMesh,at:Vector3,color:String,rot=Vector3.ZERO):
	var a=m.surface_get_arrays(0)
	var idx=a[Mesh.ARRAY_INDEX]
	var pts=a[Mesh.ARRAY_VERTEX]
	var normals=a[Mesh.ARRAY_NORMAL]
	var xform=Transform3D(Basis.from_euler(rot),at)
	var ink=Color(color)
	for i in idx:
		surface.set_color(ink)
		surface.set_normal(xform.basis*normals[i])
		surface.add_vertex(xform*pts[i])

func box(at,size,c,rot=Vector3.ZERO):
	var b=BoxMesh.new()
	b.size=size
	geometry(b,at,c,rot)

func drum(at,r,h,c,top=-1.,sides=16,rot=Vector3.ZERO):
	var m=CylinderMesh.new()
	m.height=h
	m.bottom_radius=r
	m.top_radius=r if top<0 else top
	m.radial_segments=sides
	m.rings=0
	geometry(m,at,c,rot)

func band(at,r,thick,c):
	var m=TorusMesh.new()
	m.inner_radius=r-thick
	m.outer_radius=r+thick
	m.rings=48
	m.ring_segments=5
	geometry(m,at,c)

func model(key,at,build,parent=self):
	if not library.has(key):
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material)
		build.call()
		library[key]=surface.commit()
		surface=null
	var node=MeshInstance3D.new()
	node.mesh=library[key]
	node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func crate(ink):
	drum(Vector3(0,.07,0),.53,.14,DARK,.45,8)
	band(Vector3(0,.12,0),.49,.015,ink)
	box(Vector3(0,.41,0),Vector3(.82,.61,.56),STEEL)
	for side in [-1,1]:
		box(Vector3(.345*side,.42,0),Vector3(.09,.62,.62),DARK)
		box(Vector3(0,.41,.284*side),Vector3(.37,.27,.08),DARK)
		box(Vector3(0,.41,.33*side),Vector3(.24,.055,.02),ink)
		box(Vector3(0,.41,.33*side),Vector3(.056,.21,.021),ink)
		box(Vector3(.42*side,.42,0),Vector3(.02,.06,.53),ink)
	box(Vector3(0,.73,0),Vector3(.85,.08,.61),TRIM)
	for k in range(-2,3):
		box(Vector3(k*.09,.778,0),Vector3(.045,.018,.26),ink)

func kiosk(ink):
	drum(Vector3(0,.12,0),.57,.24,DARK,.45,8)
	drum(Vector3(0,.66,0),.36,1.,STEEL,.26,8)
	for k in 5:band(Vector3(0,.31+k*.098,0),.36-k*.01,.019,DARK)
	box(Vector3(0,1.33,0),Vector3(.99,1.13,.43),DARK)
	box(Vector3(0,1.88,0),Vector3(1.04,.077,.49),ink)
	for side in [-1,1]:
		box(Vector3(.49*side,1.32,0),Vector3(.055,1.09,.47),TRIM)
		box(Vector3(.524*side,1.5,0),Vector3(.02,.33,.21),ink)
		box(Vector3(0,1.36,side*.22),Vector3(.83,.83,.01),"0e3541")
		for i in 6:
			box(Vector3(-.06,1.2+i*.067,side*.24),Vector3(.46+.12*sin(i*7.3),.018,.015),ink)
		box(Vector3(0,1.68,side*.241),Vector3(.68,.06,.014),ink)
		box(Vector3(0,.91,side*.28),Vector3(.82,.092,.26),STEEL)
		for k in 3:box(Vector3(-.27+k*.095,.966,side*.311),Vector3(.065,.014,.059),ink)

func sentry():
	# Patrol craft faces local -Z.
	drum(Vector3.ZERO,.48,.42,STEEL,.72,8)
	drum(Vector3(0,.23,0),.73,.22,"8791aa",.45,8)
	drum(Vector3(0,-.28,0),.34,.21,DARK,.47,8)
	band(Vector3(0,-.34,0),.35,.045,RED)
	box(Vector3(0,.044,-.56),Vector3(.83,.25,.23),DARK)
	box(Vector3(0,.045,-.69),Vector3(.67,.083,.04),RED)
	box(Vector3(0,.045,-.715),Vector3(.2,.056,.02),"fff0dc")
	for s in [-1,1]:
		box(Vector3(.72*s,.12,.087),Vector3(.67,.13,.37),DARK)
		drum(Vector3(1.04*s,.142,.1),.41,.234,TRIM,.46,12)
		drum(Vector3(1.04*s,.264,.1),.34,.055,DARK)
		band(Vector3(1.04*s,.038,.1),.428,.037,RED)
		band(Vector3(1.04*s,.29,.1),.33,.019,GOLD)
		box(Vector3(.47*s,.43,.28),Vector3(.043,.51,.041),TRIM)
		box(Vector3(.47*s,.7,.28),Vector3(.063,.092,.062),RED)

func barrier():
	box(Vector3(0,.99,0),Vector3(2.92,1.97,1.52),DARK)
	for s in [-1,1]:
		box(Vector3(0,1,.774*s),Vector3(2.66,1.66,.04),STEEL)
		for k in 9:
			box(Vector3((k-4)*.294,1,.812*s),Vector3(.135,1.51,.06),"131d2c")
		for k in [-1,1]:
			box(Vector3(k*1.1,.39,.85*s),Vector3(.4,.118,.037),GOLD)
			for j in 3:
				box(Vector3(k*1.1+(j-1)*.11,.39,.876*s),Vector3(.049,.143,.023),DARK,Vector3(0,0,.39))
			box(Vector3(k*1.282,1,.84*s),Vector3(.046,1.4,.059),TRIM)
		box(Vector3(0,1.67,.846*s),Vector3(2.6,.064,.021),CYAN)
		box(Vector3(1.438*s,1.,0),Vector3(.12,2.07,1.62),TRIM)
		for k in 4:box(Vector3(1.51*s,1.67,k*.25-.36),Vector3(.031,.088,.14),GOLD)
		box(Vector3(0,1+s*.962,0),Vector3(3.08,.129,1.71),TRIM)

func tower():
	# The existing skyline spire stands at (-5,-144). The elevator runs up its front.
	drum(Vector3(0,110,0),5.,55.,"10192b",3.1,12)
	for k in 12:
		var v=Vector3(sin(k*PI/6.),0,cos(k*PI/6.))
		box(v*4.9+Vector3.UP*112,Vector3(.22,58,.22),STEEL)
		box(v*5.06+Vector3.UP*112,Vector3(.094,58,.094),CYAN if k%3==0 else "4479bf")
	for y in [96,110,127,134,137]:
		drum(Vector3.UP*y,6.,.57,STEEL,5.6)
		band(Vector3.UP*y,5.9,.082,CYAN)
	drum(Vector3(0,140,0),5.4,6.,STEEL,14.,16)
	band(Vector3(0,142.94,0),14.1,.12,GOLD)
	box(Vector3(0,143.52,7),Vector3(27,.96,30),STEEL)
	for k in range(-8,9):
		box(Vector3(k*1.53,144.008,7),Vector3(.027,.013,30),DARK)
		box(Vector3(0,144.01,7+k*1.72),Vector3(27,.012,.034),DARK)
	for s in [-1,1]:
		for j in range(-3,12):
			box(Vector3(s*13.11,144.45,j*2),Vector3(.18,.9,.18),TRIM)
		box(Vector3(s*13.11,144.9,7),Vector3(.091,.072,30),CYAN)
		box(Vector3(0,144.36,7+s*14.61),Vector3(26.4,.7,.43),DARK)
		box(Vector3(0,144.75,7+s*14.61),Vector3(26.4,.062,.43),GOLD)
		for k in 9:
			box(Vector3(2.34*s,144.04,7+k*1.41),Vector3(.14,.025,.75),CYAN)
		for k in range(7):
			drum(Vector3(10*s,145,2*k+1),.86,1.9,TRIM,.75)
			for h in [144.13,144.38,145.67]:band(Vector3(10*s,h,2*k+1),.844,.042,DARK)
			drum(Vector3(10*s,146,2*k+1),.69,.16,STEEL,.53)
			band(Vector3(10*s,145.8,2*k+1),.792,.04,GOLD)
		box(Vector3(s*2.26,72,15),Vector3(.55,144,.68),DARK)
		box(Vector3(s*2.26,72,15.39),Vector3(.1,144,.07),CYAN)
		for y in range(0,144,6):
			box(Vector3(0,y,14.5),Vector3(5,.41,.51),STEEL)
			box(Vector3(2.28*s,y,15.4),Vector3(.49,.31,.127),GOLD)
	drum(Vector3(0,144.04,0),5.4,.075,DARK,5.4,48)
	for r in [3.9,4.87,5.23]:band(Vector3(0,144.106,0),r,.046,CYAN)
	for s in [-1,1]:box(Vector3(1.42*s,144.104,0),Vector3(.56,.02,4.3),GOLD)
	box(Vector3(0,144.104,0),Vector3(3,.025,.54),GOLD)

func elevator():
	box(Vector3(0,-.18,0),Vector3(4.5,.4,4.5),DARK)
	for s in [-1,1]:
		box(Vector3(2.2*s,.9,0),Vector3(.071,.09,4.3),GOLD)
		for j in [-1,1]:
			box(Vector3(2.2*s,1.77,2.1*j),Vector3(.16,3.54,.16),STEEL)
			box(Vector3(2.2*s,1.77,1.99*j),Vector3(.071,3.29,.072),CYAN)
		box(Vector3(s*2.14,3.53,0),Vector3(.25,.29,4.3),GOLD)
		box(Vector3(0,3.53,2.11*s),Vector3(4.33,.29,.25),STEEL)

func shuttle():
	drum(Vector3.ZERO,2.2,1.48,STEEL,3.35,10)
	drum(Vector3.UP*.88,3.35,.41,TRIM,2.97,10)
	drum(Vector3.UP*1.51,2.35,1.1,DARK,1.36,10)
	band(Vector3.UP*.95,3.23,.07,CYAN)
	band(Vector3.DOWN*.66,2.39,.13,GOLD)
	for s in [-1,1]:
		box(Vector3(s*3.5,.29,0),Vector3(3.22,.54,2.09),DARK)
		for j in [-1,1]:
			var v=Vector3(s*4.1,.14,j*1.71)
			drum(v,1.03,1.41,TRIM,1.26)
			band(v+Vector3.DOWN*.632,1.03,.13,CYAN)
			drum(v+Vector3.DOWN*.76,.84,.18,"b9ffff")

func solid(at,size):
	var body=StaticBody3D.new()
	var node=CollisionShape3D.new()
	node.shape=BoxShape3D.new()
	node.shape.size=size
	body.add_child(node)
	body.position=at
	add_child(body)

func guide_lights(alleys):
	for path in alleys:
		for j in range(1,path.size()):
			var a=path[j-1]
			var b=path[j]
			var dir=a.direction_to(b)
			var steps=ceili(a.distance_to(b)/3.)
			var rot=Vector3(0,atan2(dir.x,dir.z),0)
			for k in steps:
				var at=a.lerp(b,float(k)/steps)
				at.y=.24 if absf(at.x)>9.9 and absf(at.x)<15. else .035
				box(at,Vector3(.22,.06,.98),DARK,rot)
				box(at+Vector3.UP*.033,Vector3(.09,.012,.74),CYAN,rot)
	for v in [Vector3(-36,0,70),Vector3(-36,0,22),Vector3(-36,0,-60),Vector3(36,0,-28),Vector3(36,0,-60)]:
		band(v+Vector3.UP*.055,.65,.052,CYAN)

func setup(drops,places,cover,alleys):
	material.shader=preload("res://shaders/ward.gdshader")
	for p in drops:
		var c=TONES[p.type] if p.type<3 else "fa6bb4"
		caches.append(model("supply"+str(p.type),p.pos,crate.bind(c)))
	for p in places:
		stations.append(model("kiosk",p,kiosk.bind(GOLD)))
	for p in cover:
		model("baffle",p,barrier)
		solid(p+Vector3.UP,Vector3(3,2,1.65))
	model("service",Vector3.ZERO,guide_lights.bind(alleys))
	model("tower",Vector3(-5,0,-144),tower)
	lift=model("lift",Vector3(-5,0,-127),elevator)
	ship=model("shuttle",Vector3(-5,159,-144),shuttle)
	projector=model("echo",Vector3.ZERO,kiosk.bind(CYAN))
	projector.hide()
	for x in [-15,5]:solid(Vector3(x,145,-137),Vector3(1.8,2.,14.))
	for z in [-139,-133]:
		var x=-8 if z==-139 else -2
		var p=Vector3(x,144,z)
		model("baffle",p,barrier)
		solid(p+Vector3.UP,Vector3(3,2,1.65))

func add_guard():
	var g=model("warden",Vector3.ZERO,sentry)
	guard_nodes.append(g)
	var fan=MeshInstance3D.new()
	var mesh=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for j in 28:
		var a0=-.62+j*1.24/28.
		var a1=a0+1.24/28.
		var a=Vector3(sin(a0),0,-cos(a0))
		var b=Vector3(sin(a1),0,-cos(a1))
		for v in [Vector3.ZERO,a,b,Vector3.UP,a,b,a*.98,a,b,b,b*.98,a*.98]:
			var alpha=.06 if v==Vector3.ZERO else .02 if v==Vector3.UP else .32 if v.length()<.99 else .12
			mesh.surface_set_color(Color(1,.035,.067,alpha))
			mesh.surface_add_vertex(v)
	mesh.surface_end()
	fan.mesh=mesh
	fan.layers=2
	fan.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fan)
	beams.append(fan)
