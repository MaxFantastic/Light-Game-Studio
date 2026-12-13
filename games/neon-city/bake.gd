extends SceneTree
# Rebuild native ArrayMeshes from the geometry cache in artifacts.
var bin: FileAccess

func chunk(desc: Array) -> PackedByteArray:
	bin.seek(int(desc[0]))
	return bin.get_buffer(int(desc[1]))

func surface(piece: Dictionary) -> Array:
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var c := chunk(piece.color).to_float32_array()
	if piece.kind == "glow":
		var pos := chunk(piece.offset).to_float32_array()
		var size := chunk(piece.extent).to_float32_array()
		for i in range(pos.size()/3):
			var j = i*3
			var k = i*4
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				vertices.append(Vector3(pos[j],pos[j+1],pos[j+2]))
				colors.append(Color(c[j],c[j+1],c[j+2]))
				uv.append(corner*Vector2(size[i*2],size[i*2+1])*0.5)
			idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	else:
		var v := chunk(piece.pos).to_float32_array()
		var t := chunk(piece.uv).to_float32_array()
		var normals := chunk(piece.normal).to_float32_array()
		var packed := PackedVector3Array()
		packed.resize(normals.size()/3)
		for n in packed.size():
			var vec=Vector3(normals[3*n],normals[3*n+1],normals[3*n+2])
			packed[n]=vec if vec.length_squared()>0.01 else Vector3.UP
		a[Mesh.ARRAY_NORMAL]=packed
		for i in range(v.size()/3):
			var j = i*3
			vertices.append(Vector3(v[j],v[j+1],v[j+2]))
			colors.append(Color(c[j],c[j+1],c[j+2]))
			uv.append(Vector2(t[2*i],1.0-t[2*i+1]))
		idx = chunk(piece.index).to_int32_array()
		for i in range(0,idx.size(),3):
			var x = idx[i+1]
			idx[i+1]=idx[i+2]
			idx[i+2]=x
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=idx
	return a

func _initialize():
	var path = ProjectSettings.globalize_path("res://").path_join("artifacts/")
	bin = FileAccess.open(path+"mesh.bin",FileAccess.READ)
	var models = JSON.parse_string(FileAccess.get_file_as_string(path+"mesh.json"))
	for i in models.size():
		var mesh = ArrayMesh.new()
		for piece in models[i]:
			var arrays=surface(piece)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_name(mesh.get_surface_count()-1,piece.kind)
		var err=ResourceSaver.save(mesh,"res://assets/model%d.res"%i,ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			quit(1)
			return
		print("Baked model ",i,"  ",mesh.get_surface_count()," surfaces")
	quit()
