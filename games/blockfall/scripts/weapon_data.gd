class_name WeaponData
extends RefCounted
## Immutable stats for one weapon. Adding a gun means adding one preset here plus
## a matching `_build_<view_kind>` in view_model.gd.

var id := "rifle"
var display_name := "MK-7 CARBINE"
var view_kind := "rifle"
## "gun" fires hitscan rounds, "melee" swings, "throwable" is lobbed by hand.
var kind := "gun"
## Which carrying slot this weapon belongs to. The player owns three slots:
## one primary gun, one secondary gun and one item (knife / grenade / molotov).
var slot_kind := "primary"

var fire_interval := 0.082
var auto := true
var pellets := 1

var mag_size := 30
var reserve_start := 210
var damage := 20.0
var headshot_mult := 2.0
var limb_mult := 0.85
var range_m := 200.0

var reload_tactical := 1.55
var reload_empty := 2.15
var reload_style := "mag"

var spread_base := 0.24
var spread_per_shot := 0.14
var spread_max := 1.45
var recovery_delay := 0.12
var recovery_short := 0.14
var recovery_long := 0.43
var spread_moving := 2.2
var spread_sprint := 3.4
var spread_air := 4.5
var spread_crouch_mult := 0.55
var spread_slide_mult := 0.75

var recoil_pitch := 0.40
var recoil_yaw := 0.15
var view_kick := 1.45
## Zero-based shot index, degrees up, degrees right.
var spray_pattern: Array[Vector3] = []
## Movement multiplier while this weapon is out: heavy guns slow you down.
var speed_mult := 1.0
## Scope. `ads_fov` of 0 means the weapon cannot aim down sights at all.
var ads_fov := 0.0
var ads_time := 0.22
var ads_sens := 1.0
var ads_spread_base := 0.07
var ads_speed_mult := 1.0
## >0 makes this a bolt action: every shot must cycle the bolt for this long
## before the next one can be fired.
var bolt_time := 0.0
## "fuse" burns from the pin, "impact" ignites the moment it lands.
var throw_style := "fuse"

# Melee only. Two attacks instead of a combo: a fast slash on the primary button
# and a slow, heavy stab on the secondary. Hits from behind multiply the damage.
var slash_damage := 35.0
var slash_windup := 0.06
var slash_swing := 0.10
var slash_recover := 0.26
var stab_damage := 65.0
var stab_windup := 0.20
var stab_swing := 0.12
var stab_recover := 0.62
var backstab_mult := 2.6
var backstab_angle := 70.0
var melee_reach := 2.1
var melee_arc := 55.0

# Throwable only.
var grenade_count := 3
var fuse_time := 4.0
var blast_radius := 6.5
var throw_speed := 15.0
var throw_lift := 3.4

const SLOT_PRIMARY := "primary"
const SLOT_SECONDARY := "secondary"
const SLOT_ITEM := "item"
const SLOT_KINDS := [SLOT_PRIMARY, SLOT_SECONDARY, SLOT_ITEM]
const SLOT_LABELS := {
	SLOT_PRIMARY: "主武器",
	SLOT_SECONDARY: "副武器",
	SLOT_ITEM: "道具",
}
const DEFAULT_LOADOUT := ["rifle", "p45", "grenade"]


func spray_offset(round_index: float) -> Vector2:
	for i in range(1, spray_pattern.size()):
		var next := spray_pattern[i]
		if round_index <= next.x:
			var last := spray_pattern[i - 1]
			var blend := inverse_lerp(last.x, next.x, round_index)
			return Vector2(last.y, last.z).lerp(Vector2(next.y, next.z), blend)
	if spray_pattern.is_empty():
		return Vector2.ZERO
	var end := spray_pattern[-1]
	return Vector2(end.y, end.z)


static func rifle() -> WeaponData:
	var d := WeaponData.new()
	d.id = "rifle"
	d.slot_kind = SLOT_PRIMARY
	d.display_name = "MK-7 CARBINE"
	d.view_kind = "rifle"
	d.fire_interval = 60.0 / 705.0
	d.auto = true
	d.pellets = 1
	d.mag_size = 30
	d.reserve_start = 210
	d.damage = 20.0
	d.reload_tactical = 1.55
	d.reload_empty = 2.15
	d.reload_style = "mag"
	d.spread_base = 0.24
	d.spread_per_shot = 0.14
	d.spread_max = 1.45
	d.spread_moving = 3.1
	d.spread_sprint = 4.5
	d.spread_air = 4.5
	d.recoil_pitch = 0.34
	d.recoil_yaw = 0.20
	d.view_kick = 1.45
	d.spray_pattern = [
		Vector3(0, 0.0, 0.0), Vector3(2, 1.18, -0.24), Vector3(5, 4.38, -0.56),
		Vector3(8, 7.05, 1.05), Vector3(11, 8.10, 3.55), Vector3(14, 8.42, 2.95),
		Vector3(18, 8.08, -2.82), Vector3(21, 8.38, -4.02), Vector3(25, 7.92, 1.65),
		Vector3(29, 8.60, 3.28),
	]
	return d


static func pistol_p45() -> WeaponData:
	var d := WeaponData.new()
	d.id = "p45"
	d.slot_kind = SLOT_SECONDARY
	d.display_name = "P45 SIDEARM"
	d.view_kind = "pistol"
	d.fire_interval = 0.145
	d.auto = false
	d.pellets = 1
	d.mag_size = 12
	d.reserve_start = 96
	d.damage = 26.0
	d.range_m = 90.0
	d.reload_tactical = 1.25
	d.reload_empty = 1.65
	d.reload_style = "mag"
	d.spread_base = 0.31
	d.spread_per_shot = 0.23
	d.spread_max = 1.75
	d.recovery_delay = 0.15
	d.recovery_short = 0.12
	d.recovery_long = 0.26
	d.spread_moving = 1.65
	d.spread_sprint = 2.5
	d.spread_air = 4.0
	d.recoil_pitch = 0.62
	d.recoil_yaw = 0.10
	d.view_kick = 1.05
	d.spray_pattern = [
		Vector3(0, 0.0, 0.0), Vector3(1, 0.75, 0.08), Vector3(3, 1.92, -0.15),
		Vector3(6, 2.88, 0.61), Vector3(11, 3.24, -0.34),
	]
	return d


static func shotgun_s12() -> WeaponData:
	var d := WeaponData.new()
	d.id = "s12"
	d.slot_kind = SLOT_PRIMARY
	d.display_name = "S12 BREACHER"
	d.view_kind = "shotgun"
	d.fire_interval = 0.62
	d.auto = false
	d.pellets = 9
	d.mag_size = 6
	d.reserve_start = 36
	d.damage = 17.0
	d.range_m = 60.0
	d.reload_tactical = 2.40
	d.reload_empty = 3.00
	d.reload_style = "shell"
	d.spread_base = 5.20
	d.spread_per_shot = 0.55
	d.spread_max = 8.0
	d.recovery_delay = 0.27
	d.recovery_short = 0.18
	d.spread_moving = 1.8
	d.spread_sprint = 2.8
	d.spread_air = 3.6
	d.spread_crouch_mult = 0.82
	d.spread_slide_mult = 0.90
	d.recoil_pitch = 1.85
	d.recoil_yaw = 0.50
	d.view_kick = 2.85
	return d


## CS:GO style knife: fast low-damage slash, slow high-damage stab, both heavily
## rewarded when the hit lands on a target's back.
static func knife() -> WeaponData:
	var d := WeaponData.new()
	d.id = "knife"
	d.slot_kind = SLOT_ITEM
	d.display_name = "BK-3 KNIFE"
	d.view_kind = "knife"
	d.kind = "melee"
	d.fire_interval = 0.42
	d.auto = true
	d.mag_size = 0
	d.reserve_start = 0
	d.damage = 35.0
	d.headshot_mult = 1.6
	d.limb_mult = 0.75
	d.range_m = 2.1
	d.view_kick = 0.9
	d.slash_damage = 35.0
	d.slash_windup = 0.06
	d.slash_swing = 0.10
	d.slash_recover = 0.26
	d.stab_damage = 65.0
	d.stab_windup = 0.20
	d.stab_swing = 0.12
	d.stab_recover = 0.62
	d.backstab_mult = 2.6
	d.backstab_angle = 70.0
	d.melee_reach = 2.1
	d.melee_arc = 55.0
	return d


## Frag grenade: hold fire to pull the pin, release to throw, four second fuse.
static func grenade() -> WeaponData:
	var d := WeaponData.new()
	d.id = "grenade"
	d.slot_kind = SLOT_ITEM
	d.display_name = "M67 FRAG"
	d.view_kind = "grenade"
	d.kind = "throwable"
	d.mag_size = 0
	d.reserve_start = 0
	d.damage = 120.0
	d.grenade_count = 3
	d.fuse_time = 4.0
	d.blast_radius = 6.5
	d.throw_speed = 15.0
	d.throw_lift = 3.4
	return d


## Belt fed light machine gun: a hundred rounds in one magazine, paid for with
## heavy movement and a very slow reload.
static func lmg_m240() -> WeaponData:
	var d := WeaponData.new()
	d.id = "m240"
	d.slot_kind = SLOT_PRIMARY
	d.display_name = "M240 LIGHT MG"
	d.view_kind = "lmg"
	d.fire_interval = 0.098
	d.auto = true
	d.pellets = 1
	d.mag_size = 100
	d.reserve_start = 300
	d.damage = 32.0
	d.range_m = 220.0
	d.reload_tactical = 4.60
	d.reload_empty = 5.40
	d.reload_style = "belt"
	d.spread_base = 0.53
	d.spread_per_shot = 0.17
	d.spread_max = 2.30
	d.recovery_delay = 0.14
	d.recovery_short = 0.20
	d.recovery_long = 0.57
	d.spread_moving = 1.6
	d.spread_sprint = 2.6
	d.spread_air = 3.4
	d.spread_crouch_mult = 0.70
	d.spread_slide_mult = 0.85
	d.recoil_pitch = 0.52
	d.recoil_yaw = 0.13
	d.view_kick = 1.75
	d.speed_mult = 0.68
	d.spray_pattern = [
		Vector3(0, 0.0, 0.0), Vector3(3, 2.32, 0.45), Vector3(7, 5.98, 1.18),
		Vector3(11, 8.25, -1.35), Vector3(16, 9.20, -4.32), Vector3(21, 8.55, -0.20),
		Vector3(26, 9.40, 4.55), Vector3(31, 8.95, 2.25), Vector3(36, 9.20, -3.60),
	]
	return d


## Molotov: no fuse, no bounce delay - it breaks on whatever it touches and
## leaves a seven second pool of fire.
static func molotov() -> WeaponData:
	var d := WeaponData.new()
	d.id = "molotov"
	d.slot_kind = SLOT_ITEM
	d.display_name = "MOLOTOV"
	d.view_kind = "molotov"
	d.kind = "throwable"
	d.mag_size = 0
	d.reserve_start = 0
	d.damage = 16.0
	d.grenade_count = 2
	d.fuse_time = 7.0
	d.blast_radius = 3.4
	d.throw_speed = 13.5
	d.throw_lift = 3.8
	d.throw_style = "impact"
	return d


## Bolt action sniper: one shot per second and a half, brutal hipfire, but
## looking through the scope collapses the cone to almost nothing.
static func sniper_sr9() -> WeaponData:
	var d := WeaponData.new()
	d.id = "sr9"
	d.slot_kind = SLOT_PRIMARY
	d.display_name = "SR-9 MARKSMAN"
	d.view_kind = "sniper"
	d.fire_interval = 1.25
	d.auto = false
	d.mag_size = 5
	d.reserve_start = 25
	d.damage = 150.0
	d.headshot_mult = 2.0
	d.range_m = 320.0
	d.reload_tactical = 3.10
	d.reload_empty = 3.95
	d.spread_base = 7.50
	d.spread_per_shot = 1.20
	d.spread_max = 9.5
	d.recovery_delay = 0.33
	d.recovery_short = 0.20
	d.spread_moving = 3.0
	d.spread_sprint = 4.2
	d.spread_air = 5.4
	d.spread_crouch_mult = 0.55
	d.spread_slide_mult = 0.85
	d.recoil_pitch = 1.55
	d.recoil_yaw = 0.22
	d.view_kick = 2.45
	d.speed_mult = 0.86
	d.ads_fov = 20.0
	# CS:GO-ish scope speed: quick enough to snap in, slow enough that you
	# cannot quickscope for free.
	d.ads_time = 0.19
	d.ads_sens = 0.40
	d.ads_spread_base = 0.07
	d.ads_speed_mult = 0.60
	d.bolt_time = 0.95
	return d


static func all() -> Array:
	return [rifle(), pistol_p45(), shotgun_s12(), knife(), grenade(), lmg_m240(), molotov(), sniper_sr9()]


## Fresh data for one weapon id, or null when the id is unknown.
static func by_id(id: String) -> WeaponData:
	for entry: WeaponData in all():
		if entry.id == id:
			return entry
	return null


## Which bucket a weapon id belongs to ("primary" / "secondary" / "item").
static func slot_kind_for(id: String) -> String:
	var entry: WeaponData = by_id(id)
	return entry.slot_kind if entry != null else ""


## Every weapon the player may put in the given bucket.
static func for_slot_kind(slot_kind: String) -> Array:
	var out: Array = []
	for entry: WeaponData in all():
		if entry.slot_kind == slot_kind:
			out.append(entry)
	return out


static func default_loadout() -> Array[String]:
	var ids: Array[String] = []
	for id: String in DEFAULT_LOADOUT:
		ids.append(id)
	return ids
