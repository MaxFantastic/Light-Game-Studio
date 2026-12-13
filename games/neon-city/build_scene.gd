extends SceneTree

func _initialize():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/scene.json"))
	var district=Node3D.new()
	district.name="District"
	var mats={}
	for kind in ["wall","solid","light","sign","poster","glow"]:
		var mat=ShaderMaterial.new()
		mat.resource_name=kind
		if kind=="glow":
			mat.shader=load("res://shaders/glow.gdshader")
		else:
			mat.shader=load("res://shaders/architecture.gdshader")
			mat.set_shader_parameter("lit",kind in ["light","sign","poster"])
			mat.set_shader_parameter("display",kind=="poster")
			if kind in ["sign","wall","poster"]:
				mat.set_shader_parameter("textured",true)
				mat.set_shader_parameter("artwork",load("res://assets/%s.png"%kind))
		mats[kind]=mat
	for i in data.parts.size():
		var part=data.parts[i]
		var m=MeshInstance3D.new()
		m.mesh=load("res://assets/model%d.res"%int(part.model))
		m.name="Architecture" if i==0 else ("Train%02d"%i if part.model==6 else "Cab%02d"%i)
		district.add_child(m)
		m.owner=district
		m.position=Vector3(part.p[0],part.p[1],part.p[2])
		m.rotation.y=part.yaw
		m.scale=Vector3.ONE*part.scale
		m.extra_cull_margin=3.
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in m.mesh.get_surface_count():
			m.set_surface_override_material(j,mats[m.mesh.surface_get_name(j)])
	var scene=PackedScene.new()
	scene.pack(district)
	var err=ResourceSaver.save(scene,"res://district.tscn")
	district.free()
	quit(err)
