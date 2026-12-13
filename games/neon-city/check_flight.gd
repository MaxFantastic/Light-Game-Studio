extends SceneTree
# Deterministic, headless integration tests against the actual loaded district.
var game
var pilot
var failures=0
var count=0

func _initialize():
	call_deferred("run")

func check(label,condition):
	count+=1
	print("PASS " if condition else "FAIL ",label,"  ",pilot.position,"  ",pilot.last_hit)
	if not condition:failures+=1

func sweep(start,motion):
	pilot.teleport(start)
	game.fly(motion)
	return pilot.position

func run():
	game=load("res://city.tscn").instantiate()
	game.sandbox_only=true
	root.add_child(game)
	pilot=game.pilot
	game.hud.panel.show()
	await physics_frame
	await physics_frame
	var p=sweep(Vector3(0,5,30),Vector3(0,0,-28))
	check("open lane",p.distance_to(Vector3(0,5,2))<.01)
	p=sweep(Vector3(0,4,31),Vector3(0,-25,0))
	check("ground clearance",is_equal_approx(p.y,1.68))
	p=sweep(Vector3(0,8,-56),Vector3(0,23,0))
	check("viaduct underside",pilot.last_hit=="Street" and p.y>8.1 and p.y<9.05)
	p=sweep(Vector3(0,9.6,-52),Vector3(1.1,0,-4))
	check("sliding along viaduct",pilot.last_hit=="Street" and p.x>1.02 and p.z>-54.)
	p=sweep(Vector3(0,9.6,-44),Vector3(4,0,-30))
	check("long oblique sweep stops at bridge trim",pilot.last_hit=="Street" and p.x>1.5 and p.z>-54.)
	p=sweep(Vector3(-12.6,12,15),Vector3(0,0,-11))
	check("sign panel at speed",pilot.last_hit=="Street" and p.z>11.6 and p.z<13.5)
	p=sweep(Vector3(0,23,10),Vector3(-60,0,0))
	check("tower facade",pilot.last_hit=="Street" and p.x>-25. and p.x<-8.)
	p=sweep(Vector3(-8.5,2.25,17),Vector3(-6,0,0))
	check("market",pilot.last_hit=="Street" and p.x>-13.)
	p=sweep(Vector3(-6.86,1.68,23),Vector3(0,0,-23))
	check("parked vehicle",pilot.last_hit=="Hovercar1" and p.z>17.)
	pilot.teleport(Vector3(-6.86,1.85,23))
	var clearance=true
	for step in 90:
		pilot.advance(Vector3(0,0,-67.2/240.),1./240.)
		var local=pilot.position-pilot.traffic[0].position
		if absf(local.z)<2.8 and local.y<1.02:clearance=false
	check("boost movement clears vehicle without entering hull",clearance and pilot.last_hit=="Hovercar1")
	p=sweep(Vector3(-7.5,11.65,-52.6),Vector3(0,0,-20))
	check("moving train",pilot.last_hit=="Train27" and p.z>-55.)
	var car=pilot.traffic[4]
	var start=car.position+Vector3(0,.39,-5)
	pilot.teleport(start)
	var min_gap=100.
	for step in 100:
		await physics_frame
		min_gap=minf(min_gap,car.position.z-pilot.position.z)
	check("incoming vehicle pushes stationary pilot",pilot.last_hit=="Hovercar5" and pilot.position.z<start.z-1. and min_gap>2.5)
	pilot.teleport(Vector3(0,5,32))
	game.wheel=Vector3(0,0,-2.2)
	await physics_frame
	check("wheel translation",is_equal_approx(pilot.position.z,29.8))
	game.goto_spot(0)
	check("reset clears impulse",pilot.impulse.is_zero_approx() and game.cam.position.is_equal_approx(Vector3(0,5.2,32)))
	print("Flight checks ",count-failures,"/",count)
	quit(0 if failures==0 else 1)
