extends "res://ward.gd"
# The city and the interior share the player, input and physics world.
# Only the active room uses the indoor camera layer. Meshes are reused on revisits.
const METAL="3a455c"
const WHITE="bac5cd"
const BLACK="0c1321"
const BLUE="7bcfff"
const PINK="ff6491"
var plot
var bays={}
var marquees=[]
var screens={}
var bay:Node3D
var ink:String
var contrast:String

func init_rooms(controller):
	plot=controller
	position=Vector3(1300,0,0)
	hide()
	var outside=plot.s.world
	for i in 7:
		var pos=plot.point(i)
		var sign_x=signf(pos.x)
		pos.x=sign_x*(37.64 if i>=5 else 10.13)
		if i==3:pos=Vector3(-6.8,0,-129.5)
		var door=outside.model("entrance"+str(i),pos,portal.bind(outside,plot.TINT[i]))
		outside.solid(pos+Vector3.UP*1.45,Vector3(2.65,2.9,.26) if i==3 else Vector3(.26,2.9,2.65))
		door.rotation.y=0. if i==3 else -sign_x*PI/2.
		letter(door,plot.TITLES[i],Vector3(0,2.77,.255),.35,"fff6df",0.,1)
		marquees.append(letter(door,"",Vector3(0,1.55,.22),.185,plot.TINT[i],0.,1))

func refresh():
	var captions=["巡检机待修","末班车停运","电网离线","未获授权","夜班值守","备用电源","退件待领"]
	if plot.stage[5]==2:captions[2]="电力已恢复"
	if plot.stage[4]==2 and plot.stage[6]==2:captions[1]="档案已解锁"
	if plot.s.items[3]:captions[3]="准许登塔"
	var after=["阿岚在线","原始录像已恢复","地下信道在线","已签署","伤员已转运","西岸已送电","运单已核验"]
	for i in 7:
		var done=plot.stage[i]==2
		var txt=after[i] if done else captions[i]
		var col=Color(CYAN if done else plot.TINT[i])
		marquees[i].text=txt
		marquees[i].modulate=col
		if screens.has(i):
			screens[i].text=txt
			screens[i].modulate=col

func portal(w,c):
	w.box(Vector3(0,1.52,0),Vector3(2.65,3.04,.26),BLACK)
	for side in [-1,1]:
		w.box(Vector3(side*.569,1.26,.145),Vector3(1.092,2.4,.068),METAL)
		w.box(Vector3(side*.58,1.7,.19),Vector3(1.07,.67,.04),BLACK)
		w.box(Vector3(side*1.22,1.38,.142),Vector3(.095,2.71,.15),c)
		w.box(Vector3(side*.089,.87,.195),Vector3(.037,.68,.046),c)
	w.box(Vector3(0,2.79,.19),Vector3(2.72,.56,.105),DARK)
	w.box(Vector3(0,3.12,.28),Vector3(2.88,.095,.96),c)
	w.box(Vector3(0,.038,.49),Vector3(2.3,.066,.055),c)

func letter(parent,caption,p,h,col,angle=0.,layer=4):
	var l=Label3D.new()
	l.text=caption
	l.font=plot.s.game.hud.bold
	l.font_size=72
	l.pixel_size=h/72.
	l.outline_size=6
	l.outline_modulate=Color("030914")
	l.modulate=Color(col)
	l.position=p
	l.rotation.y=angle
	l.layers=layer
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(l)
	return l

func block(p,size,c):
	box(p,size,c)
	var body=StaticBody3D.new()
	var cs=CollisionShape3D.new()
	cs.shape=BoxShape3D.new()
	cs.shape.size=size
	body.add_child(cs)
	body.position=p
	bay.add_child(body)

func show_room(i):
	if not bays.has(i):
		bay=Node3D.new()
		add_child(bay)
		bays[i]=bay
		ink=plot.TINT[i]
		contrast=[CYAN,GOLD,"50fff2",BLUE,"649cff",CYAN,GOLD][i]
		material=ShaderMaterial.new()
		material.shader=preload("res://shaders/interior.gdshader")
		material.set_shader_parameter("accent",Color(ink))
		material.set_shader_parameter("secondary",Color(contrast))
		var mesh=model("room"+str(i),Vector3.ZERO,build_room.bind(i),bay)
		mesh.layers=4
		if i==0:
			var drone=model("repair_drone",Vector3(-3.82,1.77,-.65),sentry,bay)
			drone.layers=4
	for j in bays:
		var b=bays[j]
		b.visible=j==i
		for child in b.get_children():
			if child is StaticBody3D:child.collision_layer=1 if j==i else 0
	bay=bays[i]
	refresh()
	show()

func slab(x,y,z,w,h,d,c):
	box(Vector3(x,y,z),Vector3(w,h,d),c)

func lightbox(x,y,z,w,h,c,txt,size):
	slab(x,y,z,w+.18,h+.18,.18,METAL)
	slab(x,y,z+.116,w,h,.069,BLACK)
	slab(x,y+h*.5,z+.16,w,.04,.036,c)
	letter(bay,txt,Vector3(x,y,z+.17),size,c)

func monitor(x,y,z,w,h,c):
	slab(x,y,z,w+.075,h+.085,.083,DARK)
	slab(x,y,z+.055,w,h,.04,"0c2439")
	slab(x,y+h*.4,z+.082,w*.92,h*.065,.024,c)
	for k in 8:
		var l=(.3+.17*sin(k*13.))*w
		slab(x-w*.43+l*.5,y+(.26-k*.075)*h,z+.081,l,h*.025,.022,c)
		var bars=(.19+.11*sin(k*4.))*h
		slab(x+w*(.116+k*.042),y-h*.24+bars*.5,z+.083,.022*w,bars,.02,contrast)

func desk(x,z,wide,c):
	block(Vector3(x,.54,z),Vector3(wide,1.08,1.),METAL)
	slab(x,1.1,z,wide+.1,.1,1.12,BLACK)
	for j in [-1,1]:
		slab(x+j*(wide*.5-.095),.48,z+.54,.064,.92,.08,c)
	slab(x,.78,z+.514,wide*.9,.05,.08,c)
	for j in 10:slab(x+(j-4.5)*.1,.28,z+.52,.054,.34,.041,DARK)

func console(x,z):
	desk(x,z,3.,contrast)
	monitor(x,1.78,z-.19,2.18,1.12,contrast)
	for j in [-1,1]:
		drum(Vector3(x+j*1.26,1.23,z),.104,.13,contrast)
	for j in 12:
		slab(x+(j-5.5)*.102,1.16,z+.29,.085,.027,.19,ink if j%3==0 else TRIM)
	band(Vector3(x,.03,z+1.51),.71,.026,contrast)

func bench(x,z,c):
	block(Vector3(x,.32,z),Vector3(3.46,.64,.94),BLACK)
	for k in 3:
		var px=x+(k-1)*1.13
		slab(px,.65,z,1.05,.12,.9,c)
		box(Vector3(px,1.03,z-.4),Vector3(1.05,.81,.14),c,Vector3(-.12,0,0))
		slab(px,1.35,z-.37,.82,.042,.065,ink)

func crate_stack(x,z,levels):
	block(Vector3(x,levels*.59,z),Vector3(2.82,levels*1.18,1.6),DARK)
	for j in levels:
		var y=j*1.18+.55
		slab(x,y,z+.825,2.64,1.04,.058,"784053" if j%2 else "996039")
		for k in range(-5,6):slab(x+k*.22,y,z+.86,.077,.88,.05,METAL)
		for side in [-1,1]:
			slab(x+side*1.21,y,z+.9,.075,.96,.042,WHITE)
			slab(x,y+side*.48,z+.88,2.68,.051,.08,ink)
		slab(x+.56,y+.11,z+.93,.78,.34,.027,BLACK)
		letter(bay,"R  /  417",Vector3(x+.56,y+.12,z+.96),.135,contrast)

func machinery(x,z,h,c):
	block(Vector3(x,.26,z),Vector3(2.3,.52,2.3),BLACK)
	drum(Vector3(x,h*.5,z),1.04,h,STEEL,1.,24)
	for j in 15:
		var phi=TAU*j/15.
		var at=Vector3(sin(phi)*1.02,h*.5,cos(phi)*1.02+z)
		at.x+=x
		drum(at,.076,h*.85,c if j%3==0 else TRIM)
	for k in [0.12,.22,.71,.89,.95]:
		band(Vector3(x,h*k,z),1.084,.086,c if k==.71 else METAL)
	drum(Vector3(x,h,z),1.16,.32,TRIM,.74)

func server(x,z,c):
	block(Vector3(x,1.94,z),Vector3(1.5,3.88,1.38),DARK)
	for k in 18:
		var y=.27+k*.194
		slab(x,y,z+.714,1.44,.155,.062,METAL)
		slab(x-.14,y,z+.757,.92,.091,.043,BLACK)
		for j in 3:slab(x-.51+j*.117,y,z+.78,.071,.042,.015,c if (j+k)%4 else GOLD)
		slab(x+.48,y,z+.76,.21,.045,.03,c)

func hospital_bed(x,z):
	block(Vector3(x,.41,z),Vector3(2.65,.79,1.43),TRIM)
	slab(x,.86,z,2.72,.2,1.46,WHITE)
	slab(x+.41,.991,z,1.76,.085,1.46,"398596")
	slab(x-.88,1.08,z,.58,.21,1.2,WHITE)
	for j in [-1,1]:
		slab(x,.62,z+j*.73,2.63,.039,.059,ink)
		slab(x+1.27,.61,z+j*.64,.08,.99,.06,WHITE)
	monitor(x-.85,1.77,z-.44,1.04,.78,ink)

func panorama():
	var pane=MeshInstance3D.new()
	var pane_mat=ShaderMaterial.new()
	pane_mat.shader=preload("res://shaders/district_window.gdshader")
	pane_mat.set_shader_parameter("accent",Color(ink))
	pane.mesh=QuadMesh.new()
	pane.mesh.size=Vector2(14.33,3.08)
	pane.material_override=pane_mat
	pane.layers=4
	pane.position=Vector3(0,1.85,-10.01)
	bay.add_child(pane)
	for j in range(-3,4):slab(j*2.31,1.85,-9.96,.085,3.22,.14,TRIM)
	slab(0,.29,-9.93,14.41,.089,.37,ink)

func partition(i,side):
	var x=side*4.92
	if i==3:
		# Paired fluted bronze pylons frame the model of the old city.
		x=side*3.67
		block(Vector3(x,.29,-3.69),Vector3(1.56,.58,1.56),BLACK)
		drum(Vector3(x,2.91,-3.69),.69,5.27,TRIM,.49,16)
		for k in 12:
			var a=TAU*k/12.
			drum(Vector3(x+.63*cos(a),2.93,-3.69+.63*sin(a)),.048,5.36,ink if k%3==0 else BLACK)
		for h in [.6,.81,4.51,4.77]:band(Vector3(x,h,-3.69),.73,.052,ink)
		return
	if i==1:
		# A long open platform and freestanding gate pylons.
		block(Vector3(side*2.22,2.55,-3.84),Vector3(.44,5.1,.52),METAL)
		slab(side*2.22,2.62,-3.55,.103,4.44,.07,ink)
		lightbox(x,3.32,-3.83,4.73,1.36,GOLD,"←   07    南港" if side<0 else "北区   03   →",.44)
		return
	if i==4:
		block(Vector3(x,1.64,-3.86),Vector3(5.62,3.28,.29),"4f8491")
		for k in 31:
			slab(x+(k-15)*.175,1.8,-3.67,.078,2.89,.086,"336176")
		slab(side*2.02,1.79,-3.75,.157,3.56,.33,WHITE)
		slab(x,3.26,-3.71,5.8,.078,.31,contrast)
		return
	if i==6:
		crate_stack(x,-3.92,3)
		return
	block(Vector3(x,1.85,-3.86),Vector3(5.62,3.7,.29),STEEL)
	slab(side*2.1,2.46,-3.84,.27,4.92,.63,METAL)
	slab(side*1.94,2.18,-3.61,.065,4.36,.12,contrast)
	slab(x,2.04,-3.67,5.05,2.68,.085,BLACK)
	slab(x,.38,-3.58,5.2,.066,.045,ink)
	if i==0:
		for k in 4:
			slab(x,1.3+k*.6,-3.5,4.4,.069,.57,TRIM)
			for j in 8:
				drum(Vector3(x+(j-3.5)*.516,1.55+k*.6,-3.46),.154,.39,[contrast,TRIM,ink,METAL][(j+k*3)%4])
	elif i==2:
		for k in 29:
			var h=.25+1.75*absf(sin(k*.44)*sin(k*.117))
			slab(x+.14*(k-14),2.1,-3.57,.087,h,.039,contrast if side==-1 else ink)
	else:
		for k in 6:
			slab(x+side*(k*.21+1.25),2.06,-3.59,.085,2.25,.07,ink if k==1 else METAL)
		letter(bay,"03",Vector3(x,2.1,-3.52),1.2,ink)

func build_room(i):
	var floor_color="243448" if i!=4 else "537380"
	slab(0,-.14,-1.7,16.,.28,17.2,floor_color)
	slab(0,5.78,-1.7,16.,.22,17.2,BLACK)
	for side in [-1,1]:
		var x=side*7.92
		slab(x,2.81,-1.7,.25,5.73,17.2,METAL)
		for k in 8:
			var z=5.55-2.08*k
			slab(x-side*.16,2.57,z,.17,4.43,1.94,STEEL if i!=4 else "809ba5")
			slab(x-side*.28,2.61,z+.98,.29,5.23,.092,BLACK)
			slab(x-side*.44,3.43,z+.98,.033,2.91,.097,ink)
		for k in 6:
			drum(Vector3(side*(4.25+k*.38),5.13,-1.7),.144,16.9,TRIM if k%3 else METAL,-1.,12,Vector3(PI/2.,0,0))
		slab(side*2.75,5.49,-1.7,.49,.21,16.8,METAL)
		slab(side*2.75,5.36,-1.7,.19,.055,16.8,ink)
		slab(side*1.45,.016,-1.7,.057,.019,16.88,contrast)
		slab(side*1.62,.016,-1.7,.018,.022,16.88,TRIM)
		slab(side*7.44,.29,-1.7,.07,.106,16.8,ink)
		for j in 19:
			slab(side*1.24,.022,6.3-j*.88,.168,.017,.34,ink if j%2 else TRIM)
	for k in 6:
		var z=5.8-3.*k
		slab(0,5.28,z,15.6,.24,.2,METAL)
		slab(0,5.14,z,3.4,.046,.15,contrast)
	slab(0,2.82,-10.21,16.,5.68,.2,BLACK)
	slab(0,2.82,6.82,16.,5.68,.21,STEEL)
	for side in [-1,1]:
		slab(side*.86,1.7,6.62,1.67,3.42,.18,TRIM)
		slab(side*1.78,1.78,6.45,.104,3.54,.15,CYAN)
		slab(side*.06,1.7,6.51,.059,3.4,.036,BLACK)
		slab(side*4.86,1.9,6.52,5.86,3.84,.2,BLACK)
		slab(side*4.86,1.3,6.36,5.37,.09,.045,ink)
	letter(bay,"返回街道   /   EXIT",Vector3(0,3.77,6.32),.36,CYAN,PI)
	if i in [0,1,3,4]:panorama()
	for side in [-1,1]:partition(i,side)
	if i in [0,2,5]:slab(0,4.6,-3.85,15.6,1.8,.45,BLACK)
	else:
		for x in [-3.25,3.25]:drum(Vector3(x,5.,-3.46),.038,1.49,TRIM)
	lightbox(0,4.28,-3.45,7.35,1.22,ink,plot.SIGNS[i],.53)
	lightbox(0,3.94,-9.98,11.35,1.08,contrast,["夜班维修  /  受理中","07    地下线    LAST TRAIN","31   /   等待信号","市政公证处    2089","急诊转运    /    07","03    /    备用电网","B 09    /    转运仓"][i],.54)
	console(3.2,-8.24)
	screens[i]=letter(bay,"",Vector3(3.2,2.68,-8.28),.24,contrast)
	desk(5.86,2.4,2.62,ink)
	slab(5.86,1.18,2.45,.75,.046,.51,"ffedb0")
	letter(bay,"便笺",Vector3(5.86,1.55,2.44),.22,"ffe3a7")
	band(Vector3(-3.82,.035,.83),.81,.026,ink)
	match i:
		0:
			desk(-3.82,-.55,3.45,ink)
			for k in 6:
				var p=Vector3(-6.54+k*2.59,4.13,1.78)
				drum(p,.34,.88,"ff6844",.39,12)
				for h in [-.41,-.23,0.,.23,.41]:band(p+Vector3.UP*h,.373,.026,DARK)
				drum(p+Vector3.UP*.84,.032,.87,TRIM)
			for j in 4:
				desk(-5.9+j*1.48,-8.91,1.41,ink)
				for k in 4:
					slab(-5.9+j*1.48,1.3+k*.55,-9.1,1.4,.085,.7,TRIM)
					for n in 4:slab(-6.4+j*1.48+n*.33,1.57+k*.55,-9.13,.27,.4,.55,ink if n==k else METAL)
			bench(4.55,-1.77,"924336")
		1:
			desk(-3.82,-.55,2.5,ink)
			monitor(-3.82,1.57,-.71,1.94,.77,ink)
			for k in 3:
				bench(-4.32,-5.47-1.45*k,"3f70a1")
				var x=2.72+1.45*k
				block(Vector3(x,.62,-.9),Vector3(.52,1.24,2.19),TRIM)
				slab(x,1.27,-.9,.48,.064,2.01,ink)
				slab(x,.77,.21,.29,.21,.035,contrast)
			lightbox(-3.8,2.41,-9.8,5.45,1.14,ink,"23:17    南港    停运",.38)
		2:
			desk(-3.82,-.55,3.,ink)
			monitor(-3.82,1.96,-1.03,2.72,1.5,ink)
			for x in [-6,-4.3,-2.6,5.94]:server(x,-8.7,contrast)
			for x in [3.15,5.04,6.92]:server(x,-1.72,ink)
			for j in range(-5,6):slab(-3.82+j*.19,1.62,-.62,.084,.18+.49*absf(cos(j)),.1,contrast)
		3:
			desk(-3.82,-.55,3.14,ink)
			monitor(-3.82,1.87,-.89,2.76,1.28,ink)
			for x in [-6.1,6.1]:
				for z in [-6.8,-1.87]:machinery(x,z,5.14,ink)
			block(Vector3(-2.68,.47,-7.4),Vector3(3.61,.94,3.),BLACK)
			for j in 7:
				for k in 5:
					var h=.45+absf(sin(j*2.14+k*5.1))*1.1
					if j==3 and k==2:h=2.49
					slab(-4.12+j*.48,.99+h*.5,-8.6+k*.57,.35,h,.41,"436eb2" if h<2 else ink)
					slab(-4.12+j*.48,1.+h,-8.6+k*.57,.36,.031,.42,BLUE)
			band(Vector3(-2.68,.99,-7.4),1.81,.044,ink)
		4:
			hospital_bed(-3.82,-.55)
			hospital_bed(4.25,-1.52)
			for j in 2:hospital_bed(-4.44,-8.75+j*2.28)
			for j in [-1,1]:
				slab(j*4.55,2.08,-3.44,1.67,.45,.15,ink)
				slab(j*4.55,2.08,-3.42,.45,1.69,.15,ink)
		5:
			desk(-3.82,-.55,2.74,ink)
			monitor(-3.82,1.64,-.88,1.45,.86,ink)
			for x in [-6.25,-3.45]:machinery(x,-7.85,4.56,ink)
			for x in [3.32,6.08]:machinery(x,-1.,4.8,ink)
			for j in 3:drum(Vector3(-4.77+j*.94,1.29,-.21),.16,.21,contrast if j==2 else RED)
		6:
			crate_stack(-3.82,-.55,1)
			crate_stack(4.,-1.19,2)
			crate_stack(-4.55,-8.7,3)
			crate_stack(-3.37,-6.24,1)
			for k in 5:
				slab(0,.079,-8.3+k*2.19,2.02,.095,.21,GOLD)
			letter(bay,"B09",Vector3(4.,2.82,-1.13),.63,ink)
