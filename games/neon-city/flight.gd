extends CharacterBody3D
# The pilot position is eye height. Extend the collider down to 39 cm so it
# reaches rails, bollards and low props while clearing the 36 cm kerb.
const RADIUS=.46
const HEIGHT=1.75
var lower=Vector3(-100,1.68,-132)
var upper=Vector3(100,126,132)
var traffic:Array[AnimatableBody3D]=[]
var impulse=Vector3.ZERO
var last_hit=""
var contacts=0

func attach(body,shape,center=Vector3.ZERO):
	var node=CollisionShape3D.new()
	node.shape=shape
	node.position=center
	body.add_child(node)

func box(body,center,extent,scale):
	var shape=BoxShape3D.new()
	shape.size=extent*scale
	attach(body,shape,center*scale)

func set_deck(rooftop):
	lower=Vector3(-17.5,145.68,-150.6) if rooftop else Vector3(-100,1.68,-132)
	upper=Vector3(7.5,145.68,-123.46) if rooftop else Vector3(100,126,132)

func setup(parts):
	motion_mode=MOTION_MODE_FLOATING
	collision_layer=4
	collision_mask=3
	var capsule=CapsuleShape3D.new()
	capsule.radius=RADIUS
	capsule.height=HEIGHT
	attach(self,capsule,Vector3.DOWN*(HEIGHT*.5-RADIUS))
	var city=StaticBody3D.new()
	city.name="Street"
	city.collision_layer=1
	city.collision_mask=0
	attach(city,preload("res://assets/district_collision.res"))
	get_parent().add_child(city)
	for i in range(1,parts.size()):
		var p=parts[i]
		var body=AnimatableBody3D.new()
		body.sync_to_physics=false
		body.collision_layer=2
		body.collision_mask=0
		body.position=Vector3(p.p[0],p.p[1],p.p[2])
		body.rotation.y=p.yaw
		body.name=("Train" if p.model==6 else "Hovercar")+str(i)
		if p.model==6:
			box(body,Vector3(0,1.98,0),Vector3(54.64,2.55,3.06),1.)
		else:
			box(body,Vector3(0,.049,-.03),Vector3(3.17,1.05,5.31),p.scale)
			box(body,Vector3(0,.53,.32),Vector3(2.04,.69+(.29 if p.model in [2,5] else 0.),2.76),p.scale)
		get_parent().add_child(body)
		traffic.append(body)

func sync_vehicle(i,at,angles,initial):
	var body=traffic[i-1]
	var step=at-body.position
	body.position=at
	body.rotation=angles
	# Mode switches change the altitude without imparting an impulse.
	body.constant_linear_velocity=step*Engine.physics_ticks_per_second if not initial and step.length_squared()<1. else Vector3.ZERO

func teleport(target):
	position=target.clamp(lower,upper)
	impulse=Vector3.ZERO
	last_hit=""

func sweep(offset):
	# Bound the length of a projected slide on rounded corners for wheel bursts.
	var path=(position+offset).clamp(lower,upper)-position
	var steps=maxi(1,ceili(path.length()/.45))
	for j in steps:
		var start=position
		step_slide(path/steps)
		if position.distance_squared_to(start)<.00000001:break

func step_slide(motion:Vector3):
	for slide in 5:
		var hit=move_and_collide(motion,false,.006,true,4)
		if not hit:break
		var normal=hit.get_normal()
		var other=hit.get_collider()
		if not other or normal.length_squared()<.5:break
		last_hit=other.name
		contacts+=1
		if other is AnimatableBody3D:
			var push=other.constant_linear_velocity.dot(normal)
			if push>1.:
				# A passing vehicle carries a stationary camera clear of the hull.
				impulse=normal*(push+1.8)+Vector3.UP*3.2
		if impulse.dot(normal)<0.:impulse=impulse.slide(normal)
		var rest=hit.get_remainder()
		motion=rest.slide(normal) if rest.dot(normal)<0. else rest
		motion=(position+motion).clamp(lower,upper)-position
		if motion.length_squared()<.0000001:break
	position=position.clamp(lower,upper)

func advance(motion,dt):
	sweep(motion+impulse*dt)
	impulse=impulse.move_toward(Vector3.ZERO,dt*30.)
