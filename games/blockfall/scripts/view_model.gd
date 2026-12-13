class_name ViewModel
extends CanvasLayer
## First person weapons rendered in their own viewport so they never clip into walls.
## All three guns are built once and toggled; the active one gets the procedural
## layer (sway/bob/kick), the keyframed reload and the inspection flourish.

const SWAY_POS := 0.028
const SWAY_ROT := 0.050
const KICK_RECOVERY := 17.0

const CASING_LIFETIME := 1.0
const CASING_LIMIT := 14

## Per-gun rest pose and the bits the animation needs to know about.
const GUN_SETUP := {
	"rifle": {
		"pos": Vector3(0.206, -0.196, -0.430),
		"rot": Vector3(0.0, -0.070, 0.0),
		"scale": 0.90,
		"muzzle": Vector3(0.0, 0.004, -0.520),
		"eject": Vector3(0.048, 0.020, 0.030),
		"inspect_pos": 1.0,
		"inspect_scale": 1.0,
	},
	"p45": {
		"pos": Vector3(0.132, -0.146, -0.372),
		"rot": Vector3(0.0, -0.040, 0.0),
		"scale": 1.00,
		"muzzle": Vector3(0.0, 0.012, -0.208),
		"eject": Vector3(0.020, 0.012, -0.060),
		"inspect_pos": 0.52,
		"inspect_scale": 0.55,
	},
	"s12": {
		"pos": Vector3(0.198, -0.192, -0.436),
		"rot": Vector3(0.0, -0.062, 0.0),
		"scale": 0.88,
		"muzzle": Vector3(0.0, 0.028, -0.596),
		"eject": Vector3(0.040, 0.016, 0.010),
		"inspect_pos": 1.05,
		"inspect_scale": 0.95,
	},
	"knife": {
		"pos": Vector3(0.185, -0.165, -0.400),
		"rot": Vector3(-0.1396, 0.8727, -0.1745),
		"scale": 1.05,
		"muzzle": Vector3(0.0, 0.0, -0.300),
		"eject": Vector3(0.0, 0.0, 0.0),
		"inspect_pos": 0.70,
		"inspect_scale": 0.62,
	},
	"grenade": {
		"pos": Vector3(0.152, -0.152, -0.372),
		"rot": Vector3(0.0, -0.2793, 0.0698),
		"scale": 1.02,
		"muzzle": Vector3(0.0, 0.0, -0.200),
		"eject": Vector3(0.0, 0.0, 0.0),
		"inspect_pos": 0.70,
		"inspect_scale": 0.60,
	},
	"m240": {
		"pos": Vector3(0.196, -0.186, -0.452),
		"rot": Vector3(0.0, -0.070, 0.0),
		"scale": 0.86,
		"muzzle": Vector3(0.0, 0.006, -0.640),
		"eject": Vector3(0.052, 0.024, 0.036),
		"inspect_pos": 1.05,
		"inspect_scale": 0.95,
	},
	"molotov": {
		"pos": Vector3(0.176, -0.190, -0.480),
		"rot": Vector3(0.0, -0.2618, 0.0524),
		"scale": 0.86,
		"muzzle": Vector3(0.0, 0.0, -0.200),
		"eject": Vector3(0.0, 0.0, 0.0),
		"inspect_pos": 0.70,
		"inspect_scale": 0.62,
	},
	"sniper": {
		"pos": Vector3(0.196, -0.142, -0.448),
		"rot": Vector3(0.0, -0.062, 0.0),
		"scale": 0.88,
		"muzzle": Vector3(0.0, 0.010, -0.660),
		"eject": Vector3(0.042, 0.018, 0.020),
		"inspect_pos": 1.02,
		"inspect_scale": 0.94,
	},
}

## Inspect flourish as a small keyframe table: fraction of the animation -> offset.
## Deliberately showy: the gun is pulled to the middle, shrunk, spun and rolled.
const INSPECT_KEYS := [
	{"t": 0.00, "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 1.0},
	{"t": 0.10, "pos": Vector3(-0.092, 0.050, 0.062), "rot": Vector3(-6.0, 10.0, 12.0), "scale": 0.88},
	{"t": 0.26, "pos": Vector3(-0.180, 0.092, 0.122), "rot": Vector3(-4.0, 46.0, 60.0), "scale": 0.62},
	{"t": 0.42, "pos": Vector3(-0.184, 0.104, 0.122), "rot": Vector3(-6.0, -36.0, -54.0), "scale": 0.62},
	{"t": 0.58, "pos": Vector3(-0.172, 0.124, 0.112), "rot": Vector3(-38.0, 20.0, 12.0), "scale": 0.62},
	{"t": 0.72, "pos": Vector3(-0.152, 0.058, 0.124), "rot": Vector3(12.0, -10.0, -16.0), "scale": 0.68},
	{"t": 0.88, "pos": Vector3(-0.062, 0.030, 0.052), "rot": Vector3(-7.0, 9.0, 9.0), "scale": 0.86},
	{"t": 1.00, "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 1.0},
]

var gun_root: Node3D
var mag_node: Node3D
var bolt_node: Node3D
var bolt_base := 0.0
var charge_node: Node3D
var left_arm_root: Node3D

var _weapon: Weapon
var _player: FpsPlayer
var _effects: Effects
var _casing_root: Node3D
var _viewport: SubViewport
var _guns: Dictionary = {}
var _active_id := ""
var _setup: Dictionary = {}

var _flash := 0.0
var _flash_mesh: MeshInstance3D
var _flash_light: OmniLight3D

var _kick_pos := Vector3.ZERO
var _kick_rot := Vector3.ZERO
var _sway := Vector2.ZERO
var _walk_t := 0.0
var _time := 0.0
var _pump_left := 0.0
var _slide_lower := 0.0
var _lean := 0.0

var _reload_from_empty := false
var _reload_prev := -1.0
var _inspect_pos := Vector3.ZERO
var _inspect_rot := Vector3.ZERO
var _inspect_scale := 1.0
var _switch_lower := 0.0
var _casings: Array = []

var _mat: Dictionary = {}


func setup(weapon: Weapon, player: FpsPlayer, effects: Effects) -> void:
	_weapon = weapon
	_player = player
	_effects = effects
	weapon.fired.connect(_on_fired)
	weapon.reload_started.connect(_on_reload_started)
	weapon.weapon_changed.connect(_on_weapon_changed)
	player.landed.connect(_on_landed)
	player.slide_started.connect(_on_slide_started)
	if weapon.data != null:
		_activate(weapon.data.id)


func _ready() -> void:
	layer = 2

	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)

	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.handle_input_locally = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_viewport = viewport

	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.near = 0.01
	cam.far = 6.0
	cam.current = true
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_CLEAR_COLOR
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.620, 0.660, 0.740)
	cam_env.ambient_light_energy = 0.78
	cam_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	cam_env.tonemap_exposure = 1.0
	cam_env.glow_enabled = true
	cam_env.glow_intensity = 0.55
	cam_env.glow_bloom = 0.12
	cam_env.glow_hdr_threshold = 0.95
	cam.environment = cam_env
	viewport.add_child(cam)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	key_light.light_energy = 2.35
	key_light.light_color = Color(1.0, 0.955, 0.880)
	viewport.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-14.0, 200.0, 0.0)
	rim_light.light_energy = 0.38
	rim_light.light_color = Color(0.580, 0.680, 0.900)
	viewport.add_child(rim_light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.26, 0.24, 0.16)
	fill.light_energy = 1.30
	fill.omni_range = 1.6
	fill.light_color = Color(0.960, 0.940, 0.900)
	viewport.add_child(fill)

	_casing_root = Node3D.new()
	_casing_root.name = "Casings"
	viewport.add_child(_casing_root)

	_build_materials()
	_build_rifle()
	_build_pistol()
	_build_shotgun()
	_build_knife()
	_build_grenade()
	_build_lmg()
	_build_molotov()
	_build_sniper()
	if _weapon != null and _weapon.data != null:
		_activate(_weapon.data.id)
	else:
		_activate("rifle")


func _build_materials() -> void:
	_mat["steel"] = _gm(Color(0.286, 0.284, 0.272), 0.50, 0.24, "metal", 6.0)
	_mat["dark"] = _gm(Color(0.142, 0.140, 0.134), 0.62, 0.16, "metal", 7.0)
	_mat["tan"] = _gm(Color(0.508, 0.408, 0.286), 0.78, 0.02, "grit", 5.0)
	_mat["accent"] = _gm(Color(0.726, 0.442, 0.150), 0.58, 0.10, "metal", 8.0)
	_mat["glove"] = _gm(Color(0.176, 0.160, 0.132), 0.92, 0.0, "grit", 6.0)
	_mat["sleeve"] = _gm(Color(0.264, 0.290, 0.228), 0.95, 0.0, "grit", 5.0)
	_mat["camo"] = _gm(Color(0.372, 0.386, 0.302), 0.88, 0.0, "camo", 9.0)
	_mat["blued"] = _gm(Color(0.196, 0.202, 0.216), 0.42, 0.40, "metal", 8.0)
	_mat["slide"] = _gm(Color(0.330, 0.334, 0.342), 0.40, 0.38, "metal", 8.0)
	_mat["wood"] = _gm(Color(0.372, 0.246, 0.150), 0.80, 0.0, "planks", 4.0)
	_mat["sand"] = _gm(Color(0.560, 0.470, 0.330), 0.86, 0.0, "grit", 5.0)
	_mat["mask"] = _gm(Color(0.108, 0.112, 0.120), 0.85, 0.0, "grit", 8.0)
	_mat["brass"] = _gm(Color(0.800, 0.600, 0.240), 0.34, 0.55, "metal", 14.0)
	_mat["shell"] = _gm(Color(0.560, 0.120, 0.110), 0.62, 0.05, "grit", 9.0)
	_mat["blade_edge"] = _gm(Color(0.268, 0.276, 0.290), 0.50, 0.12, "metal", 12.0)
	_mat["bottle"] = _gm(Color(0.150, 0.220, 0.140), 0.34, 0.04, "grit", 10.0)
	_mat["edge_shine"] = _gm(Color(0.320, 0.328, 0.342), 0.44, 0.16, "metal", 16.0)
	_mat["handle_wrap"] = _gm(Color(0.176, 0.166, 0.150), 0.94, 0.0, "grit", 10.0)
	_mat["grenade_body"] = _gm(Color(0.206, 0.238, 0.156), 0.80, 0.04, "grit", 8.0)

	var lens_warm := StandardMaterial3D.new()
	lens_warm.albedo_color = Color(0.320, 0.300, 0.240)
	lens_warm.emission_enabled = true
	lens_warm.emission = Color(1.0, 0.92, 0.70)
	lens_warm.emission_energy_multiplier = 1.6
	_mat["lens_warm"] = lens_warm

	var stencil := StandardMaterial3D.new()
	stencil.albedo_texture = ProcTex.stencil_texture()
	stencil.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stencil.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat["stencil"] = stencil

	var lens_red := StandardMaterial3D.new()
	lens_red.albedo_color = Color(0.120, 0.180, 0.220)
	lens_red.emission_enabled = true
	lens_red.emission = Color(1.0, 0.22, 0.16)
	lens_red.emission_energy_multiplier = 2.4
	_mat["lens_red"] = lens_red


func _make_root(gun_id: String) -> Node3D:
	var setup: Dictionary = GUN_SETUP[gun_id]
	var root := Node3D.new()
	root.name = "Gun_" + gun_id
	root.position = setup["pos"]
	root.rotation = setup["rot"]
	root.scale = Vector3.ONE * float(setup["scale"])
	_viewport.add_child(root)

	var flash := MeshInstance3D.new()
	var flash_quad := QuadMesh.new()
	flash_quad.size = Vector2(0.16, 0.16)
	flash.mesh = flash_quad
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_texture = ProcTex.flash_texture()
	flash_mat.albedo_color = Color(1.0, 0.96, 0.86, 1.0)
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.80, 0.42)
	flash_mat.emission_energy_multiplier = 4.0
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flash_mat.disable_receive_shadows = true
	flash.material_override = flash_mat
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.position = setup["muzzle"]
	flash.visible = false
	root.add_child(flash)

	var flash_light := OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.82, 0.5)
	flash_light.light_energy = 4.0
	flash_light.omni_range = 3.0
	flash_light.position = setup["muzzle"]
	flash_light.visible = false
	root.add_child(flash_light)

	_guns[gun_id] = {
		"root": root,
		"flash": flash,
		"flash_light": flash_light,
		"setup": setup,
		"mag": null,
		"bolt": null,
		"charge": null,
		"left_arm": null,
		"shell": null,
	}
	return root


func _activate(gun_id: String) -> void:
	# Models are registered under the weapon id, except where the id differs from
	# the view kind ("sr9" -> "sniper"), so fall back to view_kind before giving up.
	var key_id := gun_id
	if not _guns.has(key_id) and _weapon != null and _weapon.data != null:
		key_id = _weapon.data.view_kind
	if not _guns.has(key_id):
		push_warning("[view] no model for %s (tried %s)" % [gun_id, key_id])
		return
	gun_id = key_id
	if gun_id == _active_id:
		return
	for key: String in _guns.keys():
		var entry: Dictionary = _guns[key]
		(entry["root"] as Node3D).visible = (key == gun_id)
	_active_id = gun_id
	var active: Dictionary = _guns[gun_id]
	_setup = active["setup"]
	gun_root = active["root"]
	mag_node = active["mag"]
	bolt_node = active["bolt"]
	bolt_base = float(active.get("bolt_base", 0.0))
	charge_node = active["charge"]
	left_arm_root = active["left_arm"]
	_flash_mesh = active["flash"]
	_flash_light = active["flash_light"]
	_kick_pos = Vector3.ZERO
	_kick_rot = Vector3.ZERO
	_flash = 0.0
	_inspect_pos = Vector3.ZERO
	_inspect_rot = Vector3.ZERO
	_inspect_scale = 1.0
	_reload_prev = -1.0
	_pump_left = 0.0


# ============================================================================
#  RIFLE
# ============================================================================
func _build_rifle() -> void:
	var root := _make_root("rifle")
	var steel: Material = _mat["steel"]
	var dark: Material = _mat["dark"]
	var tan: Material = _mat["tan"]
	var accent: Material = _mat["accent"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]
	var camo: Material = _mat["camo"]
	var mask: Material = _mat["mask"]

	# --- receiver -----------------------------------------------------------
	_box(root, "Receiver", Vector3(0.056, 0.074, 0.245), Vector3(0, 0.002, 0.020), steel)
	_box(root, "LowerReceiver", Vector3(0.050, 0.034, 0.190), Vector3(0, -0.032, 0.016), tan)
	_box(root, "EjectPort", Vector3(0.006, 0.026, 0.062), Vector3(0.029, 0.016, 0.030), mask)
	_box(root, "Selector", Vector3(0.012, 0.012, 0.020), Vector3(0.030, -0.020, 0.062), accent)
	_box(root, "MagRelease", Vector3(0.014, 0.016, 0.018), Vector3(0.030, -0.036, 0.040), accent)

	# --- handguard / barrel -------------------------------------------------
	_box(root, "Handguard", Vector3(0.052, 0.060, 0.250), Vector3(0, 0.004, -0.240), tan)
	_box(root, "HandguardCap", Vector3(0.056, 0.064, 0.016), Vector3(0, 0.004, -0.362), dark)
	_box(root, "Barrel", Vector3(0.018, 0.018, 0.140), Vector3(0, 0.004, -0.418), steel)
	_box(root, "MuzzleBrake", Vector3(0.032, 0.032, 0.058), Vector3(0, 0.004, -0.498), dark)
	_box(root, "BrakeSlotTop", Vector3(0.034, 0.006, 0.012), Vector3(0, 0.019, -0.498), accent)
	_box(root, "BrakeSlotBottom", Vector3(0.034, 0.006, 0.012), Vector3(0, -0.011, -0.498), accent)

	# --- rail, sights, optic ------------------------------------------------
	_box(root, "TopRail", Vector3(0.026, 0.014, 0.360), Vector3(0, 0.044, -0.130), steel)
	for i in 9:
		_box(root, "RailTooth%d" % i, Vector3(0.030, 0.008, 0.014), Vector3(0, 0.053, -0.296 + i * 0.042), steel)
	_box(root, "RearSightBase", Vector3(0.030, 0.010, 0.016), Vector3(0, 0.056, 0.086), dark)
	_box(root, "RearSightL", Vector3(0.006, 0.018, 0.012), Vector3(-0.013, 0.068, 0.086), dark)
	_box(root, "RearSightR", Vector3(0.006, 0.018, 0.012), Vector3(0.013, 0.068, 0.086), dark)
	_box(root, "RearSightTop", Vector3(0.030, 0.006, 0.012), Vector3(0, 0.075, 0.086), dark)
	_box(root, "OpticMount", Vector3(0.026, 0.016, 0.072), Vector3(0, 0.058, 0.018), dark)
	_box(root, "OpticBody", Vector3(0.040, 0.040, 0.082), Vector3(0, 0.084, 0.008), dark)
	_box(root, "OpticHood", Vector3(0.044, 0.044, 0.014), Vector3(0, 0.084, -0.030), steel)
	_box(root, "OpticLens", Vector3(0.030, 0.030, 0.004), Vector3(0, 0.084, -0.024), _mat["lens_red"])
	_box(root, "OpticDial", Vector3(0.010, 0.010, 0.024), Vector3(0.024, 0.084, 0.012), accent)

	# Surface detail so the silhouette is not a bare slab from the player's angle.
	_box(root, "FrontSight", Vector3(0.012, 0.034, 0.012), Vector3(0, 0.060, -0.330), dark)
	_box(root, "FrontSightPost", Vector3(0.004, 0.016, 0.004), Vector3(0, 0.072, -0.330), dark)
	_box(root, "FrontSightWingL", Vector3(0.004, 0.030, 0.010), Vector3(-0.011, 0.064, -0.330), dark)
	_box(root, "FrontSightWingR", Vector3(0.004, 0.030, 0.010), Vector3(0.011, 0.064, -0.330), dark)
	for i in 3:
		_box(root, "Mlok%d" % i, Vector3(0.006, 0.020, 0.044), Vector3(-0.029, 0.002, -0.168 - i * 0.072), mask)
	for i in 3:
		_box(root, "VentR%d" % i, Vector3(0.006, 0.016, 0.036), Vector3(0.029, 0.004, -0.180 - i * 0.070), mask)
	_box(root, "SideBoltCatch", Vector3(0.008, 0.014, 0.026), Vector3(-0.030, -0.012, 0.070), steel)
	_box(root, "SerialPlate", Vector3(0.026, 0.006, 0.054), Vector3(-0.006, 0.040, -0.014), mask)
	_box(root, "TanPanel", Vector3(0.020, 0.008, 0.086), Vector3(-0.020, 0.041, 0.052), tan)
	_box(root, "BrassDeflector", Vector3(0.016, 0.010, 0.024), Vector3(0.024, 0.034, 0.062), steel)

	# --- extra hardware: grip, light, loops, hinges, markings ----------------
	_box(root, "AngledGrip", Vector3(0.026, 0.072, 0.030), Vector3(0, -0.050, -0.300), dark, Vector3(26, 0, 0))
	_box(root, "AngledGripCap", Vector3(0.020, 0.010, 0.024), Vector3(0, -0.086, -0.318), accent, Vector3(26, 0, 0))
	_box(root, "LightBody", Vector3(0.026, 0.026, 0.064), Vector3(0.034, 0.012, -0.232), dark)
	_box(root, "LightMount", Vector3(0.020, 0.014, 0.018), Vector3(0.020, 0.012, -0.212), steel)
	_box(root, "LightLens", Vector3(0.019, 0.019, 0.005), Vector3(0.034, 0.012, -0.265), _mat["lens_warm"])
	_box(root, "SlingLoopFront", Vector3(0.006, 0.020, 0.006), Vector3(-0.028, -0.014, -0.344), steel)
	_box(root, "SlingLoopFrontBar", Vector3(0.006, 0.006, 0.020), Vector3(-0.028, -0.024, -0.336), steel)
	_box(root, "DustCover", Vector3(0.007, 0.030, 0.064), Vector3(0.030, 0.016, 0.030), dark)
	_box(root, "DustHinge", Vector3(0.008, 0.006, 0.008), Vector3(0.030, 0.000, 0.062), steel)
	_box(root, "ForwardAssist", Vector3(0.014, 0.014, 0.020), Vector3(0.029, 0.026, 0.078), steel, Vector3(0, 0, 18))
	_box(root, "ReceiverPinFront", Vector3(0.005, 0.009, 0.009), Vector3(-0.029, -0.014, -0.020), steel)
	_box(root, "ReceiverPinRear", Vector3(0.005, 0.009, 0.009), Vector3(-0.029, -0.014, 0.062), steel)
	_quad(root, "StencilPlate", Vector2(0.056, 0.014), Vector3(-0.0288, 0.018, 0.010), _mat["stencil"], Vector3(0, -90, 0))
	_box(root, "CheekStitch", Vector3(0.028, 0.004, 0.076), Vector3(0, 0.042, 0.232), accent)
	for i in 3:
		_box(root, "ButtRib%d" % i, Vector3(0.044, 0.008, 0.004), Vector3(0, -0.036 + i * 0.022, 0.331), steel)
	_box(root, "StockLever", Vector3(0.014, 0.014, 0.020), Vector3(0.022, -0.030, 0.210), accent)
	_box(root, "SlingLoopRear", Vector3(0.006, 0.020, 0.006), Vector3(0.024, -0.026, 0.300), steel)

	# --- stock --------------------------------------------------------------
	_box(root, "BufferTube", Vector3(0.032, 0.032, 0.072), Vector3(0, 0.026, 0.168), steel)
	_box(root, "Stock", Vector3(0.044, 0.062, 0.160), Vector3(0, -0.006, 0.238), camo)
	_box(root, "CheekRiser", Vector3(0.030, 0.020, 0.100), Vector3(0, 0.032, 0.232), tan)
	_box(root, "ButtPad", Vector3(0.048, 0.074, 0.022), Vector3(0, -0.008, 0.322), dark)

	# --- grip / trigger -----------------------------------------------------
	_box(root, "PistolGrip", Vector3(0.036, 0.108, 0.050), Vector3(0, -0.080, 0.126), dark, Vector3(18, 0, 0))
	_box(root, "TriggerGuard", Vector3(0.020, 0.008, 0.078), Vector3(0, -0.052, 0.062), steel)
	_box(root, "Trigger", Vector3(0.008, 0.024, 0.012), Vector3(0, -0.043, 0.058), accent)
	_box(root, "MagWell", Vector3(0.054, 0.046, 0.078), Vector3(0, -0.040, 0.004), tan)

	# --- moving parts -------------------------------------------------------
	var bolt := Node3D.new()
	bolt.name = "Bolt"
	bolt.position = Vector3(0.030, 0.014, 0.032)
	root.add_child(bolt)
	_box(bolt, "BoltBody", Vector3(0.008, 0.018, 0.034), Vector3.ZERO, steel)

	var charge := Node3D.new()
	charge.name = "ChargingHandle"
	charge.position = Vector3(-0.030, 0.034, 0.112)
	root.add_child(charge)
	_box(charge, "ChargeGrip", Vector3(0.010, 0.012, 0.048), Vector3.ZERO, steel)

	var mag := Node3D.new()
	mag.name = "Magazine"
	mag.position = Vector3(0.0, -0.100, 0.006)
	root.add_child(mag)
	_build_rifle_mag(mag, tan, accent)

	# --- hands --------------------------------------------------------------
	_box(root, "RightHand", Vector3(0.064, 0.096, 0.090), Vector3(0.002, -0.078, 0.128), glove, Vector3(16, 0, 0))
	_box(root, "RightThumb", Vector3(0.022, 0.028, 0.052), Vector3(-0.018, -0.052, 0.104), glove, Vector3(10, -12, 0))
	_box(root, "RightForearm", Vector3(0.088, 0.088, 0.320), Vector3(-0.034, -0.196, 0.334), sleeve, Vector3(-18, 12, 8))
	var left := Node3D.new()
	left.name = "LeftArm"
	root.add_child(left)
	_box(left, "LeftHand", Vector3(0.078, 0.076, 0.104), Vector3(-0.002, -0.048, -0.212), glove, Vector3(0, 0, -4))
	_box(left, "LeftThumb", Vector3(0.020, 0.024, 0.044), Vector3(0.026, -0.030, -0.196), glove, Vector3(0, 8, 0))
	_box(left, "LeftForearm", Vector3(0.086, 0.086, 0.330), Vector3(-0.168, -0.210, -0.042), sleeve, Vector3(14, -46, 12))

	_guns["rifle"]["mag"] = mag
	_guns["rifle"]["bolt"] = bolt
	_guns["rifle"]["charge"] = charge
	_guns["rifle"]["left_arm"] = left


func _build_rifle_mag(parent: Node3D, tan: Material, accent: Material) -> void:
	for i in 5:
		_box(
			parent,
			"MagSeg%d" % i,
			Vector3(0.036, 0.034, 0.056),
			Vector3(0, -i * 0.030, i * 0.006),
			tan,
			Vector3(-6.0 - i * 4.0, 0, 0)
		)
	_box(parent, "MagBase", Vector3(0.040, 0.016, 0.058), Vector3(0, -0.150, 0.038), accent, Vector3(-26, 0, 0))


# ============================================================================
#  P45 PISTOL
# ============================================================================
func _build_pistol() -> void:
	var root := _make_root("p45")
	var blued: Material = _mat["blued"]
	var dark: Material = _mat["dark"]
	var sand: Material = _mat["sand"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]
	var mask: Material = _mat["mask"]
	var accent: Material = _mat["accent"]

	# Slide rides the frame; it is the moving part on this gun.
	var slide := Node3D.new()
	slide.name = "Slide"
	slide.position = Vector3(0, 0.024, -0.010)
	root.add_child(slide)
	_box(slide, "SlideBody", Vector3(0.030, 0.036, 0.196), Vector3(0, 0, -0.062), _mat["slide"])
	_box(slide, "SlideRearCocking", Vector3(0.032, 0.014, 0.016), Vector3(0, 0.006, 0.024), dark)
	for i in 4:
		_box(slide, "SlideSerration%d" % i, Vector3(0.032, 0.020, 0.005), Vector3(0, 0.002, 0.006 + i * 0.012), mask)
	_box(slide, "SlideFrontSerration", Vector3(0.031, 0.014, 0.004), Vector3(0, 0.002, -0.138), mask)
	_box(slide, "RearSightL", Vector3(0.007, 0.012, 0.010), Vector3(-0.010, 0.022, 0.020), dark)
	_box(slide, "RearSightR", Vector3(0.007, 0.012, 0.010), Vector3(0.010, 0.022, 0.020), dark)
	_box(slide, "FrontSight", Vector3(0.005, 0.011, 0.008), Vector3(0, 0.022, -0.146), dark)
	_box(slide, "FrontSightDot", Vector3(0.004, 0.004, 0.003), Vector3(0, 0.024, -0.150), _mat["lens_warm"])
	_box(slide, "EjectPort", Vector3(0.006, 0.014, 0.038), Vector3(0.014, 0.004, -0.030), mask)
	_box(slide, "Muzzle", Vector3(0.020, 0.020, 0.016), Vector3(0, 0.001, -0.168), dark)
	_box(slide, "Barrel", Vector3(0.013, 0.013, 0.026), Vector3(0, 0.001, -0.182), blued)

	# Frame + grip.
	_box(root, "Frame", Vector3(0.026, 0.028, 0.150), Vector3(0, -0.014, -0.048), sand)
	_box(root, "AccessoryRail", Vector3(0.020, 0.010, 0.062), Vector3(0, -0.030, -0.086), dark)
	for i in 3:
		_box(root, "RailTooth%d" % i, Vector3(0.022, 0.006, 0.006), Vector3(0, -0.035, -0.062 - i * 0.020), blued)
	_box(root, "TriggerGuard", Vector3(0.014, 0.007, 0.060), Vector3(0, -0.036, -0.008), sand)
	_box(root, "Trigger", Vector3(0.007, 0.020, 0.010), Vector3(0, -0.026, -0.014), blued)
	_box(root, "Grip", Vector3(0.030, 0.104, 0.050), Vector3(0, -0.084, 0.026), sand, Vector3(14, 0, 0))
	_box(root, "GripPanel", Vector3(0.032, 0.060, 0.040), Vector3(0, -0.086, 0.030), dark, Vector3(14, 0, 0))
	_box(root, "GripPanelDot", Vector3(0.033, 0.008, 0.008), Vector3(0, -0.070, 0.026), accent, Vector3(14, 0, 0))
	_box(root, "GripPanelDot2", Vector3(0.033, 0.008, 0.008), Vector3(0, -0.092, 0.032), accent, Vector3(14, 0, 0))
	_box(root, "MagRelease", Vector3(0.012, 0.012, 0.012), Vector3(-0.016, -0.040, 0.014), blued)
	_box(root, "SlideStop", Vector3(0.010, 0.008, 0.030), Vector3(-0.014, -0.010, -0.030), blued)
	_box(root, "TakeDownLever", Vector3(0.012, 0.010, 0.014), Vector3(-0.014, -0.008, -0.070), dark)
	_box(root, "Hammer", Vector3(0.014, 0.020, 0.012), Vector3(0, 0.010, 0.032), dark, Vector3(-16, 0, 0))
	_box(root, "SearPin", Vector3(0.016, 0.005, 0.005), Vector3(0, -0.004, 0.006), blued)
	_box(root, "Safety", Vector3(0.008, 0.014, 0.018), Vector3(0, 0.012, 0.020), accent)

	# Magazine drops out of the grip on reload.
	var mag := Node3D.new()
	mag.name = "Magazine"
	mag.position = Vector3(0, -0.104, 0.020)
	root.add_child(mag)
	_box(mag, "MagBody", Vector3(0.024, 0.100, 0.042), Vector3(0, 0, 0), dark, Vector3(14, 0, 0))
	_box(mag, "MagFloor", Vector3(0.030, 0.014, 0.050), Vector3(0, -0.056, 0.008), blued, Vector3(14, 0, 0))
	_box(mag, "MagCartridge", Vector3(0.020, 0.006, 0.030), Vector3(0, 0.052, -0.004), accent, Vector3(14, 0, 0))

	# Both hands wrap the grip.
	_box(root, "RightHand", Vector3(0.058, 0.090, 0.086), Vector3(0.004, -0.086, 0.034), glove, Vector3(16, 0, 0))
	_box(root, "RightThumb", Vector3(0.020, 0.026, 0.048), Vector3(-0.020, -0.058, 0.006), glove, Vector3(8, -14, 0))
	_box(root, "RightForearm", Vector3(0.086, 0.086, 0.320), Vector3(-0.030, -0.200, 0.256), sleeve, Vector3(-20, 14, 6))
	var left := Node3D.new()
	left.name = "LeftArm"
	root.add_child(left)
	_box(left, "LeftHand", Vector3(0.062, 0.082, 0.078), Vector3(-0.030, -0.116, 0.046), glove, Vector3(20, 18, 10))
	_box(left, "LeftThumb", Vector3(0.018, 0.022, 0.040), Vector3(-0.012, -0.070, 0.060), glove, Vector3(0, 20, 0))
	_box(left, "LeftForearm", Vector3(0.084, 0.084, 0.300), Vector3(-0.148, -0.230, 0.232), sleeve, Vector3(-16, 40, 12))

	_guns["p45"]["mag"] = mag
	_guns["p45"]["bolt"] = slide
	_guns["p45"]["left_arm"] = left


# ============================================================================
#  S12 SHOTGUN
# ============================================================================
func _build_shotgun() -> void:
	var root := _make_root("s12")
	var steel: Material = _mat["steel"]
	var dark: Material = _mat["dark"]
	var wood: Material = _mat["wood"]
	var accent: Material = _mat["accent"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]
	var mask: Material = _mat["mask"]
	var shell: Material = _mat["shell"]

	# Receiver and barrel group.
	_box(root, "Receiver", Vector3(0.062, 0.084, 0.240), Vector3(0, 0.002, 0.006), dark)
	_box(root, "ReceiverTop", Vector3(0.048, 0.012, 0.200), Vector3(0, 0.048, -0.004), steel)
	_box(root, "EjectPort", Vector3(0.008, 0.030, 0.086), Vector3(0.032, 0.012, -0.010), mask)
	_box(root, "Barrel", Vector3(0.030, 0.030, 0.470), Vector3(0, 0.028, -0.320), steel)
	_box(root, "BarrelRib", Vector3(0.010, 0.008, 0.420), Vector3(0, 0.046, -0.300), dark)
	_box(root, "MagTube", Vector3(0.026, 0.026, 0.430), Vector3(0, -0.022, -0.300), dark)
	_box(root, "TubeCap", Vector3(0.030, 0.030, 0.026), Vector3(0, -0.022, -0.516), steel)
	_box(root, "Muzzle", Vector3(0.038, 0.038, 0.040), Vector3(0, 0.028, -0.572), dark)
	_box(root, "BeadSight", Vector3(0.007, 0.007, 0.007), Vector3(0, 0.052, -0.556), _mat["lens_warm"])
	_box(root, "BarrelBand", Vector3(0.042, 0.070, 0.014), Vector3(0, 0.004, -0.216), dark)
	_box(root, "HeatShield", Vector3(0.040, 0.042, 0.130), Vector3(0, 0.028, -0.400), dark)
	for i in 4:
		_box(root, "ShieldSlot%d" % i, Vector3(0.042, 0.020, 0.010), Vector3(0, 0.028, -0.352 - i * 0.030), mask)

	# Pump / forend is the moving part: it racks after every shot.
	var pump := Node3D.new()
	pump.name = "Pump"
	pump.position = Vector3(0, -0.006, -0.286)
	root.add_child(pump)
	_box(pump, "PumpBody", Vector3(0.052, 0.050, 0.132), Vector3(0, 0, 0), wood)
	for i in 5:
		_box(pump, "PumpGrip%d" % i, Vector3(0.054, 0.008, 0.008), Vector3(0, -0.024, -0.048 + i * 0.024), dark)
	_box(pump, "PumpFront", Vector3(0.048, 0.044, 0.012), Vector3(0, 0.002, -0.070), dark)

	# Stock / grip.
	_box(root, "StockWrist", Vector3(0.044, 0.062, 0.090), Vector3(0, -0.010, 0.160), wood)
	_box(root, "Stock", Vector3(0.050, 0.078, 0.150), Vector3(0, -0.016, 0.268), wood)
	_box(root, "StockComb", Vector3(0.044, 0.014, 0.120), Vector3(0, 0.024, 0.262), dark)
	_box(root, "ButtPad", Vector3(0.052, 0.086, 0.022), Vector3(0, -0.018, 0.348), dark)
	_box(root, "Grip", Vector3(0.036, 0.100, 0.050), Vector3(0, -0.084, 0.126), dark, Vector3(16, 0, 0))
	_box(root, "TriggerGuard", Vector3(0.022, 0.008, 0.076), Vector3(0, -0.056, 0.062), steel)
	_box(root, "Trigger", Vector3(0.008, 0.024, 0.012), Vector3(0, -0.046, 0.058), accent)
	_box(root, "LoadingPort", Vector3(0.008, 0.022, 0.062), Vector3(-0.032, -0.014, -0.020), mask)
	_box(root, "ShellLatch", Vector3(0.014, 0.012, 0.020), Vector3(-0.032, -0.036, 0.010), steel)

	# Side saddle: four spare shells, the signature silhouette of this gun.
	for i in 4:
		_box(root, "SaddleShell%d" % i, Vector3(0.014, 0.014, 0.052), Vector3(-0.038, 0.012 - i * 0.017, 0.030), shell)
		_box(root, "SaddleBrass%d" % i, Vector3(0.012, 0.012, 0.010), Vector3(-0.038, 0.012 - i * 0.017, 0.062), _mat["brass"])

	# Shell that gets pushed into the loading port during reloads.
	var shell_node := Node3D.new()
	shell_node.name = "LoadingShell"
	shell_node.position = Vector3(-0.070, -0.120, -0.020)
	root.add_child(shell_node)
	_box(shell_node, "ShellCase", Vector3(0.016, 0.016, 0.040), Vector3.ZERO, shell)
	_box(shell_node, "ShellBrass", Vector3(0.014, 0.014, 0.010), Vector3(0, 0, 0.024), _mat["brass"])
	shell_node.visible = false

	# Hands: right on the grip, left on the pump.
	_box(root, "RightHand", Vector3(0.064, 0.094, 0.090), Vector3(0.002, -0.082, 0.128), glove, Vector3(16, 0, 0))
	_box(root, "RightThumb", Vector3(0.022, 0.028, 0.052), Vector3(-0.018, -0.056, 0.100), glove, Vector3(10, -12, 0))
	_box(root, "RightForearm", Vector3(0.088, 0.088, 0.320), Vector3(-0.034, -0.198, 0.332), sleeve, Vector3(-18, 12, 8))
	var left := Node3D.new()
	left.name = "LeftArm"
	root.add_child(left)
	_box(left, "LeftHand", Vector3(0.080, 0.078, 0.106), Vector3(-0.002, -0.050, -0.286), glove, Vector3(0, 0, -4))
	_box(left, "LeftThumb", Vector3(0.020, 0.024, 0.044), Vector3(0.026, -0.032, -0.270), glove, Vector3(0, 8, 0))
	_box(left, "LeftForearm", Vector3(0.086, 0.086, 0.330), Vector3(-0.164, -0.212, -0.116), sleeve, Vector3(14, -46, 12))

	_guns["s12"]["bolt"] = pump
	_guns["s12"]["charge"] = pump
	_guns["s12"]["left_arm"] = left
	_guns["s12"]["shell"] = shell_node


# ============================================================================
#  KNIFE
# ============================================================================
func _build_knife() -> void:
	var root := _make_root("knife")
	var steel: Material = _mat["steel"]
	var dark: Material = _mat["dark"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]

	var blade: Material = _mat["blade_edge"]
	var spine: Material = _mat["dark"]

	# Tapered drop-point blade built from three shrinking slabs plus a highlighted edge.
	_box(root, "BladeRoot", Vector3(0.024, 0.062, 0.130), Vector3(0.0, 0.010, -0.104), blade)
	_box(root, "BladeMid", Vector3(0.022, 0.050, 0.090), Vector3(0.0, 0.017, -0.196), blade, Vector3(-2, 0, 0))
	_box(root, "BladeTip", Vector3(0.018, 0.030, 0.062), Vector3(0.0, 0.026, -0.258), blade, Vector3(-6, 0, 0))
	_box(root, "Spine", Vector3(0.026, 0.014, 0.226), Vector3(0.0, 0.034, -0.150), spine)
	_box(root, "EdgeHighlight", Vector3(0.008, 0.009, 0.240), Vector3(0.0, -0.016, -0.148), _mat["edge_shine"])
	_box(root, "Fuller", Vector3(0.014, 0.008, 0.130), Vector3(0.0, 0.004, -0.120), dark)

	_box(root, "Guard", Vector3(0.052, 0.016, 0.028), Vector3(0.0, -0.004, -0.018), dark, Vector3(0, 0, 0))
	_box(root, "GuardLower", Vector3(0.026, 0.030, 0.024), Vector3(0.0, -0.020, -0.018), dark)
	_box(root, "Handle", Vector3(0.030, 0.040, 0.116), Vector3(0.0, -0.004, 0.050), _mat["handle_wrap"])
	_box(root, "Pommel", Vector3(0.034, 0.044, 0.020), Vector3(0.0, -0.004, 0.112), dark)
	for i in 4:
		_box(root, "Wrap%d" % i, Vector3(0.032, 0.040, 0.010), Vector3(0.0, -0.004, 0.014 + float(i) * 0.024), _mat["mask"])

	# Right hand only: a knife needs no support hand, so no left arm is built.
	_box(root, "RightHand", Vector3(0.064, 0.098, 0.092), Vector3(0.0, -0.010, 0.052), glove, Vector3(-6, 0, 0))
	_box(root, "RightThumb", Vector3(0.022, 0.026, 0.056), Vector3(-0.020, 0.014, 0.040), glove, Vector3(4, -10, 0))
	# A hanging forearm: it reads as an arm entering frame from below instead of a
	# slab shoved at the near plane.
	_box(root, "RightForearm", Vector3(0.088, 0.290, 0.088), Vector3(0.012, -0.198, 0.048), sleeve, Vector3(-6, 0, -7))

	_guns["knife"]["left_arm"] = null


# ============================================================================
#  GRENADE
# ============================================================================
func _build_grenade() -> void:
	var root := _make_root("grenade")
	var body_mat: Material = _mat["grenade_body"]
	var dark: Material = _mat["dark"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]

	_box(root, "Body", Vector3(0.118, 0.150, 0.118), Vector3(0.0, 0.0, 0.0), body_mat)
	_box(root, "FragBand", Vector3(0.124, 0.020, 0.124), Vector3(0.0, 0.030, 0.0), _mat["accent"])
	_box(root, "FragBandLow", Vector3(0.124, 0.020, 0.124), Vector3(0.0, -0.030, 0.0), dark)
	_box(root, "Neck", Vector3(0.058, 0.024, 0.058), Vector3(0.0, 0.082, 0.0), dark)
	_box(root, "Fuze", Vector3(0.036, 0.034, 0.036), Vector3(0.0, 0.106, 0.0), _mat["steel"])

	var spoon := Node3D.new()
	spoon.name = "Spoon"
	spoon.position = Vector3(0.046, 0.066, 0.0)
	spoon.rotation = Vector3(0.0, 0.0, deg_to_rad(6.0))
	root.add_child(spoon)
	_box(spoon, "SpoonArm", Vector3(0.014, 0.108, 0.012), Vector3(0.0, -0.046, 0.0), _mat["steel"])
	_box(spoon, "SpoonGrip", Vector3(0.022, 0.032, 0.018), Vector3(-0.004, -0.104, 0.0), dark)

	var pin := Node3D.new()
	pin.name = "Pin"
	pin.position = Vector3(-0.020, 0.112, 0.0)
	root.add_child(pin)
	_box(pin, "PinRing", Vector3(0.032, 0.032, 0.008), Vector3(0.0, 0.010, 0.0), _mat["steel"])

	_box(root, "RightHand", Vector3(0.070, 0.104, 0.098), Vector3(0.006, -0.030, 0.014), glove, Vector3(-10, -6, 0))
	_box(root, "RightThumb", Vector3(0.024, 0.030, 0.050), Vector3(-0.024, 0.030, -0.010), glove, Vector3(8, -14, 0))
	_box(root, "RightForearm", Vector3(0.092, 0.240, 0.092), Vector3(-0.002, -0.330, 0.046), sleeve, Vector3(-4, 0, 7))

	_guns["grenade"]["left_arm"] = null
	_guns["grenade"]["spoon"] = spoon
	_guns["grenade"]["pin"] = pin


# ============================================================================
#  LMG  (belt fed: fat receiver, boxy ammo bag, bipod, carry handle)
# ============================================================================
func _build_lmg() -> void:
	var root := _make_root("m240")
	var steel: Material = _mat["steel"]
	var dark: Material = _mat["dark"]
	var tan: Material = _mat["tan"]
	var camo: Material = _mat["camo"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]
	var accent: Material = _mat["accent"]

	# Receiver: taller and longer than the rifle, with a flat top cover.
	_box(root, "Receiver", Vector3(0.092, 0.104, 0.300), Vector3(0.0, 0.0, 0.0), camo)
	_box(root, "ReceiverSide", Vector3(0.006, 0.070, 0.190), Vector3(0.048, -0.006, -0.020), tan)
	_box(root, "TopCover", Vector3(0.088, 0.020, 0.230), Vector3(0.0, 0.060, -0.008), steel)
	_box(root, "FeedTray", Vector3(0.070, 0.026, 0.090), Vector3(-0.014, 0.024, 0.040), dark)
	_box(root, "ChargeHandle", Vector3(0.026, 0.020, 0.030), Vector3(-0.056, 0.030, 0.060), accent)
	_box(root, "SerialPlate", Vector3(0.004, 0.018, 0.048), Vector3(0.047, 0.004, -0.040), dark)

	# Barrel group: quick change barrel with a long shroud.
	_box(root, "BarrelNut", Vector3(0.070, 0.070, 0.040), Vector3(0.0, 0.010, -0.170), dark)
	_box(root, "Barrel", Vector3(0.036, 0.036, 0.360), Vector3(0.0, 0.010, -0.370), steel)
	_box(root, "Shroud", Vector3(0.058, 0.058, 0.180), Vector3(0.0, 0.010, -0.300), dark)
	for i in 4:
		_box(root, "ShroudVent%d" % i, Vector3(0.062, 0.014, 0.018), Vector3(0.0, 0.010, -0.238 - float(i) * 0.040), steel)
	_box(root, "MuzzleBrake", Vector3(0.050, 0.050, 0.070), Vector3(0.0, 0.010, -0.570), steel)
	_box(root, "FrontSightBase", Vector3(0.030, 0.034, 0.024), Vector3(0.0, 0.052, -0.500), dark)
	_box(root, "FrontSightPost", Vector3(0.008, 0.024, 0.008), Vector3(0.0, 0.078, -0.500), steel)

	# Bipod folded under the shroud.
	for side in [-1.0, 1.0]:
		_box(root, "BipodLeg%d" % int(side), Vector3(0.014, 0.014, 0.150), Vector3(0.030 * side, -0.040, -0.350), dark, Vector3(0, -12.0 * side, 0))
	_box(root, "BipodHinge", Vector3(0.048, 0.020, 0.026), Vector3(0.0, -0.026, -0.286), steel)

	# Carry handle over the receiver.
	var handle := Node3D.new()
	handle.name = "CarryHandle"
	handle.position = Vector3(0.0, 0.112, 0.010)
	root.add_child(handle)
	_box(handle, "HandleBar", Vector3(0.030, 0.016, 0.150), Vector3(0.0, 0.0, 0.0), dark)
	_box(handle, "HandlePostA", Vector3(0.018, 0.034, 0.018), Vector3(0.0, -0.024, -0.062), dark)
	_box(handle, "HandlePostB", Vector3(0.018, 0.034, 0.018), Vector3(0.0, -0.024, 0.062), dark)

	# Ammo bag hanging on the left side of the feed tray.
	var bag := Node3D.new()
	bag.name = "AmmoBag"
	bag.position = Vector3(-0.086, -0.070, 0.010)
	root.add_child(bag)
	_box(bag, "BagBody", Vector3(0.086, 0.110, 0.130), Vector3(0.0, 0.0, 0.0), camo)
	_box(bag, "BagLid", Vector3(0.090, 0.016, 0.134), Vector3(0.0, 0.058, 0.0), tan)
	for i in 3:
		_box(bag, "BeltLink%d" % i, Vector3(0.016, 0.012, 0.014), Vector3(0.040, 0.040 + float(i) * 0.014, 0.052 - float(i) * 0.010), accent)

	# Stock: straight comb with a rubber butt pad.
	_box(root, "BufferTube", Vector3(0.058, 0.058, 0.120), Vector3(0.0, 0.014, 0.200), dark)
	_box(root, "Stock", Vector3(0.070, 0.096, 0.180), Vector3(0.0, 0.010, 0.330), camo)
	_box(root, "StockComb", Vector3(0.062, 0.022, 0.150), Vector3(0.0, 0.062, 0.330), tan)
	_box(root, "ButtPad", Vector3(0.074, 0.104, 0.022), Vector3(0.0, 0.010, 0.424), dark)

	# Pistol grip and trigger guard.
	_box(root, "Grip", Vector3(0.048, 0.120, 0.058), Vector3(0.0, -0.086, 0.090), dark, Vector3(-14, 0, 0))
	_box(root, "TriggerGuard", Vector3(0.020, 0.038, 0.058), Vector3(0.0, -0.052, 0.020), dark)
	_box(root, "Trigger", Vector3(0.010, 0.022, 0.010), Vector3(0.0, -0.048, 0.012), steel)

	# Optic: a big red dot tube, reads instantly as "this one is heavy".
	_box(root, "OpticMount", Vector3(0.048, 0.026, 0.080), Vector3(0.0, 0.086, -0.030), dark)
	_box(root, "OpticBody", Vector3(0.062, 0.062, 0.098), Vector3(0.0, 0.126, -0.030), steel)
	_box(root, "OpticHood", Vector3(0.068, 0.014, 0.024), Vector3(0.0, 0.152, -0.064), dark)
	var lens := StandardMaterial3D.new()
	lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.albedo_color = Color(0.520, 0.960, 0.560)
	lens.emission_enabled = true
	lens.emission = Color(0.320, 0.900, 0.400)
	lens.emission_energy_multiplier = 1.4
	_box(root, "OpticLens", Vector3(0.040, 0.040, 0.004), Vector3(0.0, 0.126, -0.080), lens)

	# Hands: right on the grip, left supporting the ammo bag.
	_box(root, "RightHand", Vector3(0.070, 0.100, 0.096), Vector3(0.006, -0.084, 0.086), glove, Vector3(-12, -6, 0))
	_box(root, "RightThumb", Vector3(0.024, 0.028, 0.048), Vector3(-0.028, -0.058, 0.072), glove, Vector3(6, -12, 0))
	_box(root, "RightForearm", Vector3(0.094, 0.094, 0.300), Vector3(-0.020, -0.180, 0.256), sleeve)

	var left_arm := Node3D.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector3(-0.100, -0.076, -0.060)
	root.add_child(left_arm)
	_box(left_arm, "LeftHand", Vector3(0.076, 0.086, 0.106), Vector3(0.0, 0.0, 0.0), glove, Vector3(0, 8, 0))
	_box(left_arm, "LeftForearm", Vector3(0.088, 0.088, 0.280), Vector3(-0.070, -0.096, 0.126), sleeve)

	_guns["m240"]["left_arm"] = left_arm


# ============================================================================
#  MOLOTOV
# ============================================================================
func _build_molotov() -> void:
	var root := _make_root("molotov")
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]
	var dark: Material = _mat["dark"]

	_box(root, "Bottle", Vector3(0.104, 0.230, 0.104), Vector3(0.0, 0.0, 0.0), _mat["bottle"])
	_box(root, "Neck", Vector3(0.052, 0.086, 0.052), Vector3(0.0, 0.156, 0.0), _mat["bottle"])
	_box(root, "Label", Vector3(0.108, 0.070, 0.108), Vector3(0.0, -0.030, 0.0), _mat["sand"])

	# Burning rag: an emissive tip the light can catch.
	var rag := StandardMaterial3D.new()
	rag.albedo_color = Color(0.700, 0.330, 0.110)
	rag.emission_enabled = true
	rag.emission = Color(0.900, 0.420, 0.120)
	rag.emission_energy_multiplier = 1.15
	rag.roughness = 0.9
	rag.albedo_texture = ProcTex.get_texture("grit")
	rag.uv1_triplanar = true
	rag.uv1_scale = Vector3(9.0, 9.0, 9.0)
	rag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var rag_node := Node3D.new()
	rag_node.name = "Rag"
	rag_node.position = Vector3(0.0, 0.236, 0.0)
	root.add_child(rag_node)
	_box(rag_node, "RagCloth", Vector3(0.036, 0.110, 0.036), Vector3(0.0, 0.040, 0.0), rag, Vector3(6, 0, -8))
	_box(rag_node, "RagTip", Vector3(0.026, 0.030, 0.026), Vector3(0.002, 0.100, 0.0), rag, Vector3(0, 20, 0))

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.60, 0.24)
	glow.light_energy = 0.85
	glow.omni_range = 0.9
	glow.shadow_enabled = false
	glow.position = Vector3(0.0, 0.290, 0.0)
	rag_node.add_child(glow)

	_box(root, "RightHand", Vector3(0.072, 0.104, 0.098), Vector3(0.004, -0.070, 0.010), glove, Vector3(-8, -6, 0))
	_box(root, "RightThumb", Vector3(0.024, 0.030, 0.050), Vector3(-0.026, -0.030, -0.006), glove, Vector3(8, -12, 0))
	_box(root, "RightForearm", Vector3(0.092, 0.240, 0.092), Vector3(-0.002, -0.330, 0.046), sleeve, Vector3(-4, 0, 7))

	_guns["molotov"]["left_arm"] = null
	_guns["molotov"]["rag"] = rag_node


# ============================================================================
#  SNIPER
# ============================================================================
func _build_sniper() -> void:
	var root := _make_root("sniper")
	var steel: Material = _mat["steel"]
	var dark: Material = _mat["dark"]
	var tan: Material = _mat["tan"]
	var camo: Material = _mat["camo"]
	var accent: Material = _mat["accent"]
	var glove: Material = _mat["glove"]
	var sleeve: Material = _mat["sleeve"]
	var mask: Material = _mat["mask"]

	# --- receiver / chassis -------------------------------------------------
	_box(root, "Receiver", Vector3(0.058, 0.072, 0.300), Vector3(0.0, 0.004, 0.010), steel)
	_box(root, "ChassisRail", Vector3(0.062, 0.014, 0.330), Vector3(0.0, -0.034, -0.030), camo)
	_box(root, "LowerChassis", Vector3(0.050, 0.038, 0.220), Vector3(0.0, -0.052, 0.020), tan)
	_box(root, "EjectPort", Vector3(0.006, 0.028, 0.070), Vector3(0.030, 0.020, 0.040), mask)
	_box(root, "Stencil", Vector3(0.004, 0.016, 0.052), Vector3(-0.030, 0.012, 0.030), _mat["stencil"])
	_box(root, "ChassisBolt1", Vector3(0.010, 0.010, 0.010), Vector3(0.030, -0.040, -0.060), accent)
	_box(root, "ChassisBolt2", Vector3(0.010, 0.010, 0.010), Vector3(0.030, -0.040, 0.070), accent)

	# --- barrel -------------------------------------------------------------
	_box(root, "BarrelShroud", Vector3(0.034, 0.034, 0.150), Vector3(0.0, 0.006, -0.270), dark)
	for i in 4:
		_box(root, "ShroudVent%d" % i, Vector3(0.038, 0.008, 0.014), Vector3(0.0, 0.006, -0.226 - i * 0.030), accent)
	_box(root, "Barrel", Vector3(0.020, 0.020, 0.320), Vector3(0.0, 0.008, -0.440), steel)
	_box(root, "MuzzleBrake", Vector3(0.038, 0.038, 0.076), Vector3(0.0, 0.008, -0.622), dark)
	_box(root, "BrakeSlotL", Vector3(0.008, 0.040, 0.014), Vector3(-0.021, 0.008, -0.622), steel)
	_box(root, "BrakeSlotR", Vector3(0.008, 0.040, 0.014), Vector3(0.021, 0.008, -0.622), steel)

	# --- folded bipod -------------------------------------------------------
	_box(root, "BipodMount", Vector3(0.030, 0.022, 0.036), Vector3(0.0, -0.034, -0.240), dark)
	_box(root, "BipodLegL", Vector3(0.010, 0.010, 0.190), Vector3(-0.030, -0.030, -0.300), steel, Vector3(0, 4, 0))
	_box(root, "BipodLegR", Vector3(0.010, 0.010, 0.190), Vector3(0.030, -0.030, -0.300), steel, Vector3(0, -4, 0))

	# --- stock --------------------------------------------------------------
	_box(root, "BufferTube", Vector3(0.040, 0.040, 0.070), Vector3(0.0, 0.008, 0.180), steel)
	_box(root, "Stock", Vector3(0.056, 0.100, 0.230), Vector3(0.0, -0.010, 0.300), camo)
	_box(root, "CheekRiser", Vector3(0.050, 0.026, 0.150), Vector3(0.0, 0.052, 0.300), tan)
	_box(root, "ButtPad", Vector3(0.058, 0.106, 0.020), Vector3(0.0, -0.010, 0.420), dark)
	_box(root, "StockCheekStitch", Vector3(0.052, 0.006, 0.120), Vector3(0.0, 0.038, 0.320), accent)
	_box(root, "SlingLoopRear", Vector3(0.030, 0.010, 0.008), Vector3(0.0, -0.062, 0.370), steel)

	# --- grip / trigger / magazine -----------------------------------------
	_box(root, "PistolGrip", Vector3(0.042, 0.104, 0.062), Vector3(0.0, -0.104, 0.110), dark, Vector3(9, 0, 0))
	_box(root, "GripCap", Vector3(0.044, 0.012, 0.064), Vector3(0.0, -0.158, 0.118), steel)
	_box(root, "TriggerGuard", Vector3(0.010, 0.010, 0.070), Vector3(0.0, -0.086, 0.048), dark)
	_box(root, "Trigger", Vector3(0.008, 0.024, 0.008), Vector3(0.0, -0.070, 0.040), accent)
	_box(root, "MagWell", Vector3(0.052, 0.030, 0.086), Vector3(0.0, -0.062, -0.040), dark)
	var mag_node := Node3D.new()
	mag_node.name = "Mag"
	mag_node.position = Vector3(0.0, -0.076, -0.040)
	root.add_child(mag_node)
	_box(mag_node, "MagBody", Vector3(0.044, 0.098, 0.074), Vector3(0.0, -0.048, 0.0), steel)
	_box(mag_node, "MagFloor", Vector3(0.050, 0.012, 0.080), Vector3(0.0, -0.100, 0.0), dark)

	# --- bolt handle (cycles after every shot) -----------------------------
	var bolt_node := Node3D.new()
	bolt_node.name = "Bolt"
	bolt_node.position = Vector3(0.036, 0.024, 0.070)
	root.add_child(bolt_node)
	_box(bolt_node, "BoltArm", Vector3(0.062, 0.012, 0.016), Vector3(0.030, 0.0, 0.0), steel)
	_box(bolt_node, "BoltKnob", Vector3(0.022, 0.022, 0.022), Vector3(0.062, 0.0, 0.0), dark)

	# --- scope --------------------------------------------------------------
	_box(root, "PicatinnyRail", Vector3(0.028, 0.010, 0.300), Vector3(0.0, 0.048, 0.020), dark)
	for i in 7:
		_box(root, "RailTooth%d" % i, Vector3(0.032, 0.006, 0.012), Vector3(0.0, 0.056, -0.100 + i * 0.040), dark)
	_box(root, "ScopeRingFront", Vector3(0.048, 0.048, 0.020), Vector3(0.0, 0.092, -0.088), dark)
	_box(root, "ScopeRingRear", Vector3(0.048, 0.048, 0.020), Vector3(0.0, 0.092, 0.116), dark)
	_box(root, "ScopeTube", Vector3(0.042, 0.042, 0.230), Vector3(0.0, 0.092, 0.014), dark)
	_box(root, "ScopeObjective", Vector3(0.060, 0.060, 0.070), Vector3(0.0, 0.092, -0.130), dark)
	_box(root, "ScopeOcular", Vector3(0.052, 0.052, 0.054), Vector3(0.0, 0.092, 0.150), dark)
	_box(root, "ScopeEyecup", Vector3(0.058, 0.058, 0.012), Vector3(0.0, 0.092, 0.180), mask)
	_box(root, "ScopeLens", Vector3(0.044, 0.044, 0.004), Vector3(0.0, 0.092, 0.176), _mat["lens_warm"])
	_box(root, "TurretTop", Vector3(0.024, 0.024, 0.026), Vector3(0.0, 0.126, 0.014), steel)
	_box(root, "TurretSide", Vector3(0.024, 0.024, 0.024), Vector3(0.032, 0.092, 0.014), steel)
	_box(root, "ScopeBubble", Vector3(0.014, 0.006, 0.020), Vector3(-0.026, 0.114, 0.060), accent)
	_box(root, "Sunshade", Vector3(0.054, 0.054, 0.040), Vector3(0.0, 0.092, -0.176), mask)

	# --- hands --------------------------------------------------------------
	_box(root, "RightHand", Vector3(0.070, 0.096, 0.092), Vector3(0.0, -0.092, 0.106), glove, Vector3(-6, 0, 0))
	_box(root, "RightThumb", Vector3(0.024, 0.028, 0.044), Vector3(-0.030, -0.070, 0.096), glove, Vector3(10, -8, 0))
	_box(root, "RightForearm", Vector3(0.092, 0.290, 0.092), Vector3(0.004, -0.250, 0.130), sleeve, Vector3(-6, 0, 6))

	var left_arm := Node3D.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector3.ZERO
	root.add_child(left_arm)
	_box(left_arm, "LeftHand", Vector3(0.078, 0.078, 0.100), Vector3(-0.012, -0.062, -0.230), glove, Vector3(0, 8, 0))
	_box(left_arm, "LeftForearm", Vector3(0.092, 0.092, 0.300), Vector3(-0.040, -0.120, -0.120), sleeve, Vector3(14, -10, 0))

	_guns["sniper"]["mag"] = mag_node
	_guns["sniper"]["bolt"] = bolt_node
	_guns["sniper"]["bolt_base"] = 0.070
	_guns["sniper"]["left_arm"] = left_arm


# ============================================================================
#  helpers
# ============================================================================
func _gm(color: Color, roughness: float, metallic: float, kind: String, uv: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = ProcTex.get_texture(kind)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(uv, uv, uv)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.45
	return m


func _box(parent: Node, node_name: String, size: Vector3, pos: Vector3, material: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	# Crisp boxes: the chunky silhouette is the point, detail comes from the number
	# of small parts rather than from soft edges.
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _quad(parent: Node, node_name: String, size: Vector2, pos: Vector3, material: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ============================================================================
#  animation
# ============================================================================
func _on_weapon_changed(gun_id: String, _display: String) -> void:
	_activate(gun_id)


func _on_fired(shot_index: int, gun_id: String) -> void:
	if _weapon == null or gun_id != _weapon.data.id:
		return
	var kick := _weapon.data.view_kick
	_kick_pos.z = minf(0.11, _kick_pos.z + kick * 0.022)
	_kick_pos.y += kick * 0.006
	_kick_rot.x = minf(deg_to_rad(13.0), _kick_rot.x + deg_to_rad(3.2 * kick))
	_kick_rot.z += deg_to_rad(0.8 if shot_index % 2 == 0 else -0.8)
	_flash = 0.042
	if _active_id == "rifle" and bolt_node != null:
		bolt_node.position.z = 0.046
	if _active_id == "p45" and bolt_node != null:
		bolt_node.position.z = 0.030
	if _active_id == "s12":
		_pump_left = 0.40
		_spawn_shell_throw()
	else:
		_spawn_casing()
	if _effects != null and _player != null:
		var muzzle_world := _player.camera.global_position - _player.camera.global_transform.basis.z * 0.55
		_effects.muzzle_world_flash(muzzle_world)


func _on_reload_started(_duration: float, from_empty: bool) -> void:
	_reload_from_empty = from_empty
	_reload_prev = -1.0
	_kick_rot.x -= deg_to_rad(0.6)


func _on_landed(impact: float) -> void:
	_kick_pos.y -= clampf(impact, 0.0, 12.0) * 0.0004


func _on_slide_started() -> void:
	_kick_pos.y -= 0.004
	_kick_rot.z -= deg_to_rad(1.0)


func _process(delta: float) -> void:
	if gun_root == null:
		return
	_time += delta
	if _flash_mesh != null:
		_flash_mesh.visible = _flash > 0.0
	if _flash_light != null:
		_flash_light.visible = _flash > 0.0
	_flash = maxf(0.0, _flash - delta)
	_update_casings(delta)

	_pump_left = maxf(0.0, _pump_left - delta)
	_switch_lower = lerpf(_switch_lower, 0.0 if _weapon == null else _weapon.switch_offset(), 1.0 - exp(-18.0 * delta))
	_slide_lower = lerpf(_slide_lower, _player.slide_t if _player != null else 0.0, 1.0 - exp(-10.0 * delta))
	_lean = lerpf(_lean, _player.lean_amount() if _player != null else 0.0, 1.0 - exp(-9.0 * delta))

	# --- procedural layer ---------------------------------------------------
	var look := Vector2.ZERO
	if _player != null:
		look = _player.consume_look_delta()
	_sway = _sway.lerp(
		Vector2(clampf(-look.x * 0.0011, -SWAY_ROT, SWAY_ROT), clampf(-look.y * 0.0011, -SWAY_ROT, SWAY_ROT)),
		1.0 - exp(-11.0 * delta)
	)

	var speed := 0.0
	var on_floor := true
	var crouch := 0.0
	if _player != null:
		speed = _player.horizontal_speed
		on_floor = _player.is_on_floor()
		crouch = _player._crouch_t
	if on_floor and speed > 0.3:
		_walk_t += delta * speed * 1.75

	var speed_ratio := clampf(speed / 7.2, 0.0, 1.0)
	var bob := Vector3.ZERO
	var bob_rot := Vector3.ZERO
	if on_floor and _slide_lower < 0.5:
		bob.y = sin(_walk_t * 2.0) * 0.009 * speed_ratio
		bob.x = sin(_walk_t) * 0.007 * speed_ratio
		bob_rot.z = sin(_walk_t) * 0.020 * speed_ratio
		bob_rot.x = sin(_walk_t * 2.0) * 0.012 * speed_ratio
	var breathe := sin(_time * 1.7) * 0.0016 + sin(_time * 2.9) * 0.0008

	var base_pos: Vector3 = _setup["pos"]
	var base_rot: Vector3 = _setup["rot"]
	var pos := base_pos + bob + _kick_pos
	pos.y += breathe - crouch * 0.020
	pos.x += _sway.x * SWAY_POS
	pos.y += _sway.y * SWAY_POS

	var rot := base_rot + bob_rot + _kick_rot
	var kick_decay := exp(-KICK_RECOVERY * delta)
	_kick_pos *= kick_decay
	_kick_rot *= kick_decay
	rot.y += _sway.x * 1.6
	rot.x += _sway.y * 1.6
	rot.z += -_sway.x * 0.9
	# The weapon travels and banks with the head when peeking round a corner.
	pos.x += _lean * 0.062
	rot.z += _lean * 0.17
	rot.x += -_lean * 0.02

	# --- keyframed reload ---------------------------------------------------
	var mag_pos := _seated_mag_pos()
	var mag_visible := true
	var charge_back := 0.0
	var shell_visible := false
	var shell_pos := Vector3(-0.070, -0.120, -0.020)

	_pump_offset()

	if _weapon != null and _weapon.is_reloading():
		var p := _weapon.reload_progress()
		var style := _weapon.data.reload_style
		var tilt := smoothstep(0.0, 0.13, p) * (1.0 - smoothstep(0.90, 1.0, p))
		rot.x += deg_to_rad(10.0) * tilt
		rot.y += deg_to_rad(10.0) * tilt
		rot.z -= deg_to_rad(22.0) * tilt
		pos.y += 0.052 * tilt
		pos.z += 0.030 * tilt
		pos.x -= 0.028 * tilt

		if style == "shell":
			# Pump shotgun reloads one shell at a time; the loading hand is hidden
			# so the pale sleeve block does not fill the corner of the screen.
			rot.z -= deg_to_rad(10.0) * tilt
			if left_arm_root != null:
				left_arm_root.visible = false
			var cycle := fmod(p, 1.0 / 4.0) / (1.0 / 4.0)
			if p > 0.16 and p < 0.88:
				shell_visible = true
				shell_pos = Vector3(-0.070, lerpf(-0.130, -0.026, smoothstep(0.0, 0.5, cycle)), -0.020)
			if bolt_node != null:
				# Rack the pump once more at the very end.
				var rack := smoothstep(0.90, 0.96, p)
				bolt_node.position.z = -0.286 + 0.070 * sin(rack * PI)
		else:
			if left_arm_root != null:
				left_arm_root.visible = p < 0.10 or p > 0.80
			if p < 0.14:
				mag_visible = true
			elif p < 0.50:
				mag_visible = false
			elif p < 0.74:
				mag_visible = true
				mag_pos.y = lerpf(_dropped_mag_y(), mag_pos.y, smoothstep(0.50, 0.74, p))
			elif p < 0.82:
				mag_visible = true
				mag_pos.y = mag_pos.y + 0.012 * sin(clampf((p - 0.74) / 0.08, 0.0, 1.0) * PI)
			else:
				mag_visible = true
			if _reload_from_empty:
				charge_back = smoothstep(0.86, 0.92, p) * (1.0 - smoothstep(0.94, 0.98, p))
			if _reload_prev >= 0.0 and _reload_prev < 0.14 and p >= 0.14:
				_spawn_dropped_mag()
		_reload_prev = p
	else:
		_reload_prev = -1.0
		charge_back = 0.0
		if left_arm_root != null:
			left_arm_root.visible = true

	if mag_node != null:
		mag_node.position = mag_node.position.lerp(mag_pos, 1.0 - exp(-26.0 * delta))
		mag_node.visible = mag_visible
	if charge_node != null:
		charge_node.position.z = lerpf(charge_node.position.z, _charge_seat() + 0.052 * charge_back, 1.0 - exp(-22.0 * delta))
	if _active_id == "s12" and _guns["s12"]["shell"] != null:
		var shell_node: Node3D = _guns["s12"]["shell"]
		shell_node.visible = shell_visible
		shell_node.position = shell_pos

	if bolt_node != null and _active_id != "s12":
		var bolt_target := bolt_base
		if _weapon != null and _weapon.mag <= 0:
			bolt_target = bolt_base + (0.046 if _active_id == "rifle" else 0.030)
		elif charge_back > 0.5:
			bolt_target = bolt_base + (0.046 if _active_id == "rifle" else 0.030)
		# Bolt action: work the handle all the way back, then slam it home.
		var bolt_t := -1.0
		if _weapon != null:
			bolt_t = _weapon.bolt_progress()
		if bolt_t >= 0.0:
			bolt_target = bolt_base + 0.100 * sin(bolt_t * PI)
			# The whole rifle rocks while the bolt is worked.
			var rock := sin(bolt_t * PI)
			gun_root.rotation.x += deg_to_rad(6.0) * rock
			gun_root.rotation.z -= deg_to_rad(3.6) * rock
			gun_root.position.y -= 0.020 * rock
		bolt_node.position.z = lerpf(bolt_node.position.z, bolt_target, 1.0 - exp(-26.0 * delta))

	# --- melee swings and grenade throw -------------------------------------
	if _weapon != null and _weapon.data != null:
		if _weapon.data.kind == "melee" and _weapon.is_melee_swinging():
			var swing_t := _weapon.melee_progress()
			if _weapon.melee_is_heavy():
				# Stab: pull the blade back to the ribs, then drive it straight out.
				var rear := 1.0 - smoothstep(0.0, 0.34, swing_t)
				var thrust := smoothstep(0.30, 0.46, swing_t) * (1.0 - smoothstep(0.58, 1.0, swing_t))
				pos += Vector3(0.012, 0.018, 0.026) * rear
				rot.x += deg_to_rad(-18.0) * rear
				rot.y += deg_to_rad(-14.0) * rear
				pos += Vector3(-0.012, 0.004, -0.235) * thrust
				rot.x += deg_to_rad(16.0) * thrust
				rot.z += deg_to_rad(-7.0) * thrust
			else:
				# Slash: a quick cut across the screen from right to left.
				var sweep := 0.5 - 0.5 * cos(swing_t * PI)
				var wave := sin(swing_t * PI)
				var travel := (sweep - 0.32) * 1.5
				rot.y += deg_to_rad(58.0) * travel
				rot.z += deg_to_rad(-46.0) * travel
				rot.x += deg_to_rad(-15.0) * wave
				pos += Vector3(-0.058, 0.012, -0.125) * wave
		elif _weapon.data.kind == "throwable":
			if _weapon.pin_pulled():
				pos.y += 0.008 + sin(_time * 9.0) * 0.0025
				rot.z += deg_to_rad(3.0)
			var throw_t := _weapon.throw_progress()
			if throw_t > 0.0:
				var snap := sin(throw_t * PI)
				pos += Vector3(-0.032, 0.022, -0.175) * snap
				rot.x -= deg_to_rad(36.0) * snap
				rot.z += deg_to_rad(18.0) * snap

	# Spoon springs off the moment the pin leaves; the ring vanishes with it.
	if _active_id == "grenade" and _weapon != null:
		var spoon: Node3D = _guns["grenade"].get("spoon")
		var ring: Node3D = _guns["grenade"].get("pin")
		var pulled := _weapon.pin_pulled()
		if spoon != null:
			spoon.rotation.z = lerpf(spoon.rotation.z, deg_to_rad(-74.0) if pulled else 0.0, 1.0 - exp(-15.0 * delta))
		if ring != null:
			ring.visible = not pulled

	# --- keyframed inspect --------------------------------------------------
	# Pull the gun toward the middle of the screen and shrink it so the whole weapon
	# stays inside the viewport while it spins.
	var inspect_target_pos := Vector3.ZERO
	var inspect_target_rot := Vector3.ZERO
	var inspect_target_scale := 1.0
	if _weapon != null and _weapon.is_inspecting():
		var key := _inspect_keys_at(_weapon.inspect_progress())
		var pos_mul: float = _setup["inspect_pos"]
		var scale_mul: float = _setup["inspect_scale"]
		inspect_target_pos = (key["pos"] as Vector3) * pos_mul
		inspect_target_rot = key["rot"]
		inspect_target_scale = 1.0 - (1.0 - float(key["scale"])) * scale_mul
	var inspect_k := 1.0 - exp(-16.0 * delta)
	_inspect_pos = _inspect_pos.lerp(inspect_target_pos, inspect_k)
	_inspect_rot = _inspect_rot.lerp(inspect_target_rot, inspect_k)
	_inspect_scale = lerpf(_inspect_scale, inspect_target_scale, inspect_k)
	pos += _inspect_pos
	rot += Vector3(deg_to_rad(_inspect_rot.x), deg_to_rad(_inspect_rot.y), deg_to_rad(_inspect_rot.z))

	# The left hand is welded to the forend, so it would swing around as a stray
	# block while the weapon turns; tuck it away for the middle of the flourish.
	if left_arm_root != null and _weapon != null:
		if _weapon.is_inspecting():
			var ip := _weapon.inspect_progress()
			left_arm_root.visible = ip < 0.06 or ip > 0.94
		elif not _weapon.is_reloading():
			left_arm_root.visible = true

	# --- holster / draw and slide -------------------------------------------
	if _switch_lower > 0.001:
		pos.y -= 0.34 * _switch_lower
		pos.z += 0.10 * _switch_lower
		rot.x += deg_to_rad(38.0) * _switch_lower
		rot.z += deg_to_rad(18.0) * _switch_lower
	if _slide_lower > 0.001:
		pos.y -= 0.055 * _slide_lower
		pos.z += 0.030 * _slide_lower
		rot.x -= deg_to_rad(9.0) * _slide_lower
		rot.z += deg_to_rad(7.0) * _slide_lower

	gun_root.position = pos
	gun_root.rotation = rot
	gun_root.scale = Vector3.ONE * (float(_setup["scale"]) * _inspect_scale)

	# Looking through a scope, the weapon model is replaced by the scope overlay.
	if _weapon != null:
		gun_root.visible = _weapon.ads_amount() < 0.55


func _pump_offset() -> void:
	if _active_id != "s12" or charge_node == null:
		return
	if _weapon != null and _weapon.is_reloading():
		return
	var offset := 0.0
	if _pump_left > 0.0:
		var t := 1.0 - _pump_left / 0.40
		offset = 0.085 * sin(clampf(t, 0.0, 1.0) * PI)
	charge_node.position.z = -0.286 + offset


func _seated_mag_pos() -> Vector3:
	match _active_id:
		"p45":
			return Vector3(0, -0.104, 0.020)
		"rifle":
			return Vector3(0.0, -0.100, 0.006)
		_:
			return Vector3.ZERO


func _dropped_mag_y() -> float:
	match _active_id:
		"p45":
			return -0.300
		"rifle":
			return -0.330
		_:
			return -0.330


func _charge_seat() -> float:
	match _active_id:
		"s12":
			return -0.286
		"rifle":
			return 0.112
		_:
			return 0.0


func _inspect_keys_at(p: float) -> Dictionary:
	var last: Dictionary = INSPECT_KEYS[INSPECT_KEYS.size() - 1]
	for i in range(INSPECT_KEYS.size() - 1):
		var a: Dictionary = INSPECT_KEYS[i]
		var b: Dictionary = INSPECT_KEYS[i + 1]
		var ta: float = a["t"]
		var tb: float = b["t"]
		if p <= tb:
			var span := maxf(0.0001, tb - ta)
			var f := smoothstep(0.0, 1.0, clampf((p - ta) / span, 0.0, 1.0))
			var pa: Vector3 = a["pos"]
			var pb: Vector3 = b["pos"]
			var ra: Vector3 = a["rot"]
			var rb: Vector3 = b["rot"]
			var sa: float = a["scale"]
			var sb: float = b["scale"]
			return {"pos": pa.lerp(pb, f), "rot": ra.lerp(rb, f), "scale": lerpf(sa, sb, f)}
	return last


# ============================================================================
#  casings, shells and dropped magazines
# ============================================================================
func _eject_local() -> Vector3:
	return _setup["eject"]


func _spawn_casing() -> void:
	if _casing_root == null or gun_root == null:
		return
	_spawn_debris(Vector3(0.011, 0.011, 0.022), _mat["brass"], _eject_local(), Vector3(1.30, 1.05, 0.14), CASING_LIFETIME)


func _spawn_shell_throw() -> void:
	if _casing_root == null or gun_root == null:
		return
	_spawn_debris(Vector3(0.015, 0.015, 0.040), _mat["shell"], _eject_local(), Vector3(1.45, 0.95, 0.14), CASING_LIFETIME)


func _spawn_debris(size: Vector3, material: Material, local_pos: Vector3, base_vel: Vector3, life: float) -> void:
	if _casings.size() >= CASING_LIMIT:
		var old: Node3D = _casings[0]["node"]
		_casings.remove_at(0)
		old.queue_free()

	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = gun_root.transform * local_pos
	mi.rotation = Vector3(randf(), randf(), randf()) * TAU
	_casing_root.add_child(mi)

	var local_vel := base_vel + Vector3(randf() * 0.30, randf() * 0.25, randf() * 0.15)
	_casings.append({
		"node": mi,
		"vel": gun_root.transform.basis * local_vel,
		"spin": Vector3(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0), randf_range(-14.0, 14.0)),
		"life": life,
	})


func _spawn_dropped_mag() -> void:
	if _casing_root == null or mag_node == null:
		return
	var holder := Node3D.new()
	holder.transform = gun_root.transform * mag_node.transform
	_casing_root.add_child(holder)
	if _active_id == "p45":
		_box(holder, "MagBody", Vector3(0.024, 0.100, 0.042), Vector3.ZERO, _mat["dark"], Vector3(14, 0, 0))
		_box(holder, "MagFloor", Vector3(0.030, 0.014, 0.050), Vector3(0, -0.056, 0.008), _mat["blued"], Vector3(14, 0, 0))
	else:
		_build_rifle_mag(holder, _mat["tan"], _mat["tan"])
	_casings.append({
		"node": holder,
		"vel": gun_root.transform.basis * Vector3(-0.15, -1.1, 0.25),
		"spin": Vector3(randf_range(-3.0, -1.0), randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)),
		"life": 1.4,
	})


func _update_casings(delta: float) -> void:
	if _casings.is_empty():
		return
	for i in range(_casings.size() - 1, -1, -1):
		var entry: Dictionary = _casings[i]
		var node: Node3D = entry["node"]
		if not is_instance_valid(node):
			_casings.remove_at(i)
			continue
		var vel: Vector3 = entry["vel"]
		vel.y -= 6.0 * delta
		node.position += vel * delta
		node.rotation += entry["spin"] * delta
		entry["vel"] = vel
		entry["life"] = float(entry["life"]) - delta
		if float(entry["life"]) <= 0.0:
			node.queue_free()
			_casings.remove_at(i)
