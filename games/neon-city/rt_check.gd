extends SceneTree
# Run with --rendering-method forward_plus --rendering-driver vulkan --script res://rt_check.gd
func _initialize():
	var rd=RenderingServer.get_rendering_device()
	if rd==null:
		print("RenderingDevice unavailable. Use a graphics session with Vulkan.")
		quit(1)
		return
	var supported=rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)
	print(rd.get_device_name())
	print("RT pipeline: ",supported)
	print("Ray query: ",rd.has_feature(RenderingDevice.SUPPORTS_RAY_QUERY))
	print("Display refresh rate: ",DisplayServer.screen_get_refresh_rate()," Hz")
	quit(0 if supported else 1)
