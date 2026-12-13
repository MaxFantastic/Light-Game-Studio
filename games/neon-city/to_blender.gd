extends SceneTree
# Read back Godot's native mesh data and the transforms from the playable scene.
func _initialize():
	var root_path=ProjectSettings.globalize_path("res://").path_join("artifacts/")
	var bin=FileAccess.open(root_path+"godot.bin",FileAccess.WRITE)
	var world=load("res://district.tscn").instantiate()
	var state=load("res://city.tscn").get_state()
	var cam=Camera3D.new()
	for i in state.get_node_count():
		if state.get_node_name(i)==&"Navigator":
			for j in state.get_node_property_count(i):
				var key=state.get_node_property_name(i,j)
				if key==&"transform" or key==&"fov":
					cam.set(key,state.get_node_property_value(i,j))
	var scene={"parts":[],"meshes":{},"fov":cam.fov,"camera":[]}
	for col in [cam.basis.x,cam.basis.y,cam.basis.z,cam.position]:
		scene.camera.append([col.x,col.y,col.z])
	for obj in world.get_children():
		var id=obj.mesh.resource_path.get_file().get_basename()
		var p=obj.position
		var part={"name":obj.name,"id":id,"p":[p.x,p.y,p.z],"yaw":obj.rotation.y,"size":obj.scale.x}
		scene.parts.append(part)
		if id in scene.meshes:continue
		var surfaces=[]
		for i in obj.mesh.get_surface_count():
			var kind=obj.mesh.surface_get_name(i)
			# Keep halo billboards for the offline renderer.
			var a=obj.mesh.surface_get_arrays(i)
			var record={"kind":kind}
			for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
				var chunk=a[k].to_byte_array()
				record[str(k)]=[bin.get_position(),chunk.size()]
				bin.store_buffer(chunk)
			surfaces.append(record)
		scene.meshes[id]=surfaces
	bin.close()
	var file=FileAccess.open(root_path+"godot.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(scene))
	file.close()
	print("Exported ",scene.parts.size()," scene nodes for Blender")
	cam.free()
	world.free()
	quit()
