extends SceneTree
# Bake once, never extract triangles from the GPU during gameplay.
func _initialize():
	var mesh:Mesh=load("res://assets/model0.res")
	var faces=PackedVector3Array()
	for surface in mesh.get_surface_count():
		if mesh.surface_get_name(surface)=="glow":continue
		var arrays=mesh.surface_get_arrays(surface)
		var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for i in range(0,idx.size(),3):
			var a=pos[idx[i]]
			var b=pos[idx[i+1]]
			var c=pos[idx[i+2]]
			if minf(minf(a.x,b.x),c.x)>101 or maxf(maxf(a.x,b.x),c.x)<-101:continue
			if minf(minf(a.z,b.z),c.z)>133 or maxf(maxf(a.z,b.z),c.z)<-133:continue
			if minf(minf(a.y,b.y),c.y)>127 or maxf(maxf(a.y,b.y),c.y)<.38:continue
			# Skip degenerate faces and tiny decorative trim.
			if (b-a).cross(c-a).length_squared()<.000016:continue
			faces.append(a)
			faces.append(b)
			faces.append(c)
	var geometry=ConcavePolygonShape3D.new()
	geometry.backface_collision=true
	geometry.set_faces(faces)
	print("Baked ",faces.size()/3," static triangles")
	quit(ResourceSaver.save(geometry,"res://assets/district_collision.res",ResourceSaver.FLAG_COMPRESS))
