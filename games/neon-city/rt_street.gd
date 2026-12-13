extends RefCounted

# One shader layout shared by the three Vulkan RT stages.
const HEADER="""#version 460
#extension GL_EXT_ray_tracing : require
struct Payload {uvec2 id; vec2 bary; float dist; vec3 axisX; vec3 axisY;};
layout(set=0,binding=0) uniform accelerationStructureEXT city;
layout(set=0,binding=1,rgba8) uniform writeonly image2D result;
layout(set=0,binding=2,std430) readonly buffer Mesh { uint words[]; };
layout(set=0,binding=3,std430) readonly buffer Sections { uvec4 section[]; };
layout(set=0,binding=4) uniform sampler2D wall;
layout(set=0,binding=5) uniform sampler2D sign_tex;
layout(set=0,binding=6) uniform sampler2D poster;
layout(set=0,binding=8,rgba8) uniform writeonly image2D paint;
layout(set=0,binding=7,std140) uniform Camera { vec4 eye,dx,dy,forward; };
"""
const RAYGEN="""
layout(location=0) rayPayloadEXT Payload hit;
vec2 read_uv(uint base,uint i){return uintBitsToFloat(uvec2(words[base+i*2],words[base+i*2+1]));}
vec3 read_rgb(uint base,uint i){return uintBitsToFloat(uvec3(words[base+i*4],words[base+i*4+1],words[base+i*4+2]));}
vec3 read_n(uint base,uint i){return uintBitsToFloat(uvec3(words[base+i*3],words[base+i*3+1],words[base+i*3+2]));}
vec3 shade(uvec2 hit,vec2 bary,float dist,vec3 ray){
	if(hit.x==0xffffffffu)return mix(vec3(.066,.195,.355),vec3(.04,.056,.15),ray.y);
	uvec4 info=section[hit.x];
	uint tri=info.x+hit.y*3;
	uint i=words[tri],j=words[tri+1],k=words[tri+2];
	vec3 rgb=read_rgb(info.y,i);

	uint kind=info.w;
	if(kind>1u){
		vec2 uv=read_uv(info.z,i)*(1.-bary.x-bary.y)+read_uv(info.z,j)*bary.x+read_uv(info.z,k)*bary.y;
		float lod=clamp(log2(max(.5,dist*.14)),.2,5.);
		if(kind==2u)rgb*=textureLod(wall,uv,lod).rgb;
		if(kind==3u)rgb*=textureLod(sign_tex,uv,lod).rgb*1.42;
		if(kind==4u)rgb*=textureLod(poster,uv,lod).rgb*vec3(1.26,.83,1.14);
	}else if(kind==0u)rgb=rgb*.54+vec3(.012,.017,.037);
	else rgb*=1.42;
	return mix(rgb,vec3(.06,.132,.224),smoothstep(34.,231.,dist)*.86);
}

void main(){
	ivec2 pixel=ivec2(gl_LaunchIDEXT.xy);
	vec2 p=(vec2(pixel)+.5)/vec2(gl_LaunchSizeEXT.xy)*2.-1.;
	// Inverted image Y matches the raster mirror's UV convention.
	vec3 view=normalize(forward.xyz+dx.xyz*p.x+dy.xyz*p.y);
	float dist=eye.y/max(-view.y,.0001);
	vec3 origin=eye.xyz+view*dist;
	vec3 tint=vec3(.068,.14,.245);
	if(dist<240. && abs(origin.x)<18.){
		origin.y=.012;
		vec3 ray=view*vec3(1,-1,1);
		traceRayEXT(city,gl_RayFlagsOpaqueEXT,255,0,0,0,origin,.01,ray,240.,0);
		tint=shade(hit.id,hit.bary,hit.dist,ray);
	}
	imageStore(result,pixel,vec4(tint,1.));
	// A second primary ray tests vehicle instances only. Recover smooth normals
	// at the intersection, then trace one glossy bounce into the entire city.
	vec4 polished=vec4(0);
	traceRayEXT(city,gl_RayFlagsOpaqueEXT,2,0,0,0,eye.xyz,.12,view,44.,0);
	if(hit.id.x!=0xffffffffu){
		uvec4 info=section[hit.id.x];
		uint tri=info.x+hit.id.y*3;
		uint i=words[tri],j=words[tri+1],k=words[tri+2];
		vec2 finish=read_uv(info.z,i);
		if(info.w==0u && finish.x>1.5 && finish.y>.4){
			// Per vertex: two UV floats followed in a separate array by three normal floats.
			uint offset=info.z+2u*((section[hit.id.x+1u].x-info.z)/5u);
			vec3 n=read_n(offset,i)*(1.-hit.bary.x-hit.bary.y)+read_n(offset,j)*hit.bary.x+read_n(offset,k)*hit.bary.y;
			n=normalize(mat3(hit.axisX,hit.axisY,cross(hit.axisX,hit.axisY))*n);
			vec3 bounce=reflect(view,n);
			vec3 start=eye.xyz+view*hit.dist;
			float weight=1.-smoothstep(29.,44.,hit.dist);
			traceRayEXT(city,gl_RayFlagsOpaqueEXT,255,0,0,0,start,.036,bounce,190.,0);
			vec3 light=shade(hit.id,hit.bary,hit.dist,bounce);
			if(bounce.y<0. && (hit.id.x==0xffffffffu || hit.dist*(-bounce.y)>start.y)){
				light=vec3(.024,.048,.09);
			}
			polished=vec4(light,weight);
		}
	}
	imageStore(paint,pixel,polished);
}
"""
const MISS="""
layout(location=0) rayPayloadInEXT Payload hit;
void main(){hit.id.x=0xffffffffu;}
"""
const HIT="""
layout(location=0) rayPayloadInEXT Payload hit;
hitAttributeEXT vec2 bary;
void main(){
	hit.id=uvec2(gl_InstanceCustomIndexEXT+gl_GeometryIndexEXT,gl_PrimitiveID);
	hit.bary=bary;
	hit.dist=gl_HitTEXT;
	hit.axisX=normalize(gl_ObjectToWorldEXT[0].xyz);
	hit.axisY=normalize(gl_ObjectToWorldEXT[1].xyz);
}
"""
var rd:RenderingDevice
var owned:Array[RID]=[]
var uniforms_camera:RID
var accel:RID
var pipeline:RID
var sbt:RID
var bindings:RID
var output:RID
var glossy:RID
var instances:Array[RDAccelerationStructureInstance]=[]
var maps=[preload("res://assets/wall.png"),preload("res://assets/sign.png"),preload("res://assets/poster.png")]
var size=Vector2i(1920,1080)
var ready=false
var failed=false
var traced_frames=0

func own(r:RID)->RID:
	if r.is_valid():owned.append(r)
	return r

func binding(i,kind,ids):
	var u=RDUniform.new()
	u.binding=i
	u.uniform_type=kind
	for k in ids:u.add_id(k)
	return u

func init(mesh_data,ids):
	rd=RenderingServer.get_rendering_device()
	if not rd or not rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE):
		failed=true
		return
	var src=RDShaderSource.new()
	src.set_stage_source(RenderingDevice.SHADER_STAGE_RAYGEN,HEADER+RAYGEN)
	src.set_stage_source(RenderingDevice.SHADER_STAGE_CLOSEST_HIT,HEADER+HIT)
	src.set_stage_source(RenderingDevice.SHADER_STAGE_MISS,HEADER+MISS)
	var spv=rd.shader_compile_spirv_from_source(src)
	for stage in [RenderingDevice.SHADER_STAGE_RAYGEN,RenderingDevice.SHADER_STAGE_CLOSEST_HIT,RenderingDevice.SHADER_STAGE_MISS]:
		var err=spv.get_stage_compile_error(stage)
		if err!="":
			push_error(err)
			failed=true
			return
	var program=RDPipelineShader.new()
	program.shader=own(rd.shader_create_from_spirv(spv))
	if not program.shader.is_valid():
		failed=true
		return
	var group=RDHitGroup.new()
	group.closest_hit_shader=program
	pipeline=own(rd.raytracing_pipeline_create([program],[program],[group],1))
	if not pipeline.is_valid() or not rd.raytracing_pipeline_is_valid(pipeline):
		failed=true
		return
	sbt=own(rd.hit_sbt_create(pipeline,1))
	var slot=rd.hit_sbt_range_alloc(sbt,1)
	if rd.hit_sbt_range_update(sbt,slot,0,[0])!=OK:
		failed=true
		return
	var roots=[]
	var data=PackedByteArray()
	var chunks=PackedInt32Array()
	var structures=[]
	var flags=RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT|RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT
	for model in mesh_data:
		roots.append(chunks.size()/4)
		var geom:Array[RDAccelerationStructureGeometry]=[]
		for part in model:
			var v=RDAccelerationStructureGeometry.new()
			v.flags=RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
			v.vertex_buffer=own(rd.vertex_buffer_create(part.pos.size(),part.pos,flags))
			v.vertex_stride=12
			v.vertex_count=part.pos.size()/12
			v.vertex_format=RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
			v.index_count=part.idx.size()/4
			v.index_buffer=own(rd.index_buffer_create(v.index_count,RenderingDevice.INDEX_BUFFER_FORMAT_UINT32,part.idx,false,flags))
			geom.append(v)
			chunks.append(data.size()/4)
			data.append_array(part.idx)
			chunks.append(data.size()/4)
			data.append_array(part.color)
			chunks.append(data.size()/4)
			data.append_array(part.uv)
			chunks.append(part.kind)
			# First section of each vehicle is solid, followed by light.
			# Store normals immediately before the light indices.
			if part.has("normal"):data.append_array(part.normal)
		var b=own(rd.blas_create(geom,RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT))
		if not b.is_valid() or rd.blas_build(b)!=OK:
			failed=true
			return
		structures.append(b)
	for id in ids:
		var inst=RDAccelerationStructureInstance.new()
		inst.id=roots[id]
		inst.mask=1 if id==0 else 2
		inst.blas=structures[id]
		inst.hit_sbt_range=slot
		instances.append(inst)
	accel=own(rd.tlas_create(ids.size(),RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_BUILD_BIT))
	var fmt=RDTextureFormat.new()
	fmt.width=size.x
	fmt.height=size.y
	fmt.format=RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	fmt.usage_bits=RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	output=own(rd.texture_create(fmt,RDTextureView.new()))
	glossy=own(rd.texture_create(fmt,RDTextureView.new()))
	var buf=own(rd.storage_buffer_create(data.size(),data))
	var sections=own(rd.storage_buffer_create(chunks.size()*4,chunks.to_byte_array()))
	var state=RDSamplerState.new()
	state.mag_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	state.min_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	state.mip_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	state.repeat_u=RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	state.repeat_v=RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	var smp=own(rd.sampler_create(state))
	var uniforms:Array[RDUniform]=[
		binding(0,RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE,[accel]),
		binding(1,RenderingDevice.UNIFORM_TYPE_IMAGE,[output]),
		binding(2,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,[buf]),
		binding(3,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,[sections])]
	for i in 3:
		uniforms.append(binding(4+i,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,[smp,RenderingServer.texture_get_rd_texture(maps[i].get_rid(),false)]))
	uniforms_camera=own(rd.uniform_buffer_create(64))
	uniforms.append(binding(7,RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER,[uniforms_camera]))
	uniforms.append(binding(8,RenderingDevice.UNIFORM_TYPE_IMAGE,[glossy]))
	bindings=own(rd.uniform_set_create(uniforms,program.shader,0))
	if not bindings.is_valid():
		failed=true
		return
	print("Vulkan RT pipeline ready: ",structures.size()," BLAS / ",instances.size()," instances / ",size)
	ready=true

func prepare(models,parts):
	var mesh_data=[]
	for mid in 7:
		var mesh=models[mid]
		var model=[]
		for j in mesh.get_surface_count():
			var kind=["solid","light","wall","sign","poster"].find(mesh.surface_get_name(j))
			if kind<0:continue
			var a=mesh.surface_get_arrays(j)
			model.append({"kind":kind,"pos":a[Mesh.ARRAY_VERTEX].to_byte_array(),"idx":a[Mesh.ARRAY_INDEX].to_byte_array(),"color":a[Mesh.ARRAY_COLOR].to_byte_array(),"uv":a[Mesh.ARRAY_TEX_UV].to_byte_array()})
		mesh_data.append(model)
		if mid>0:
			assert(model[0].kind==0 and model[1].kind==1)
			model[0].normal=mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL].to_byte_array()
	var ids=parts.map(func(part):return int(part.model))
	RenderingServer.call_on_render_thread(init.bind(mesh_data,ids))

func update(camera,district):
	var t=camera.global_transform
	var aspect=camera.get_viewport().get_visible_rect().size.aspect()
	var r=tan(deg_to_rad(camera.fov)*.5)
	var pc=PackedFloat32Array()
	for v in [t.origin,t.basis.x*r*aspect,t.basis.y*r,-t.basis.z]:
		pc.append_array(PackedFloat32Array([v.x,v.y,v.z,0.]))
	var transforms=[]
	for item in district.get_children():transforms.append(item.global_transform)
	RenderingServer.call_on_render_thread(draw.bind(pc.to_byte_array(),transforms))

func draw(pc,transforms):
	if not ready or failed:return
	for i in instances.size():instances[i].transform=transforms[i]
	if rd.tlas_build(accel,instances)!=OK:
		failed=true
		return
	rd.buffer_update(uniforms_camera,0,pc.size(),pc)
	var cmd=rd.raytracing_list_begin()
	rd.raytracing_list_bind_raytracing_pipeline(cmd,pipeline)
	rd.raytracing_list_bind_uniform_set(cmd,bindings,0)

	rd.raytracing_list_trace_rays(cmd,0,sbt,size.x,size.y,1)
	rd.raytracing_list_end()
	traced_frames+=1

func release():
	ready=false
	owned.reverse()
	for rid in owned:rd.free_rid(rid)
	owned.clear()
