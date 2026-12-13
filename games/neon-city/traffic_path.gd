extends RefCounted
# Each moving model has a periodic, continuous route. A phase offset sets its
# initial position, never a hard reset of world coordinates at the map edge.
enum Kind { PARKED, BOULEVARD, EXPRESS, CROSS_TOWN, RAIL }
const NORTH=-119.8
const SOUTH=122.2
const TRACK_LIMIT=64.5
var kind=Kind.PARKED
var origin:Vector3
var position:Vector3
var yaw=0.
var bank=0.
var speed=0.
var end_speed=0.
var ramp=0.
var radius=0.
var length=0.
var travel=0.
var turn=0.
var period=0.
var offset=0.
var stop=0.

func _init(p):
	origin=Vector3(p.p[0],p.p[1],p.p[2])
	position=origin
	yaw=p.yaw
	if p.dz!=0:
		kind=Kind.BOULEVARD if origin.y<5. else Kind.EXPRESS
		# Both directions share the same clock to keep equal headways.
		speed=12.2 if kind==Kind.BOULEVARD else 11.2
		radius=3.0 if kind==Kind.BOULEVARD else 4.28
		end_speed=4.1 if kind==Kind.BOULEVARD else 5.2
		ramp=1.8
		length=SOUTH-NORTH
		turn=PI*radius/end_speed
		travel=(length+(speed-end_speed)*ramp)/speed
		period=2.*(travel+turn)
		offset=(.5-origin.z/265.)*period*.5 if p.dz<0 else (.5+origin.z/265.)*period*.5+period*.5
	elif p.dx!=0:
		kind=Kind.RAIL if p.model==6 else Kind.CROSS_TOWN
		stop=TRACK_LIMIT if kind==Kind.RAIL else 69.
		speed=absf(p.dx)
		ramp=3.1 if kind==Kind.RAIL else 2.4
		turn=3.6 if kind==Kind.RAIL else 2.8
		length=2.*stop
		travel=length/speed+ramp
		period=2.*(travel+turn)
		var sign_x=1. if p.dx>0 else -1.
		var d=clampf(stop+origin.x*sign_x,0.,length)
		offset=d/speed+ramp*.5
		if d<ramp*speed*.5:offset=sqrt(2.*d*ramp/speed)
		elif length-d<ramp*speed*.5:offset=travel-sqrt(2.*(length-d)*ramp/speed)
		if p.dx<0:offset+=period*.5

# Integrate the acceleration and braking ramps. The derivative at the
# tangent point is exactly the turn speed, or zero at a station stop.
func distance_along(t:float)->float:
	var dt=minf(t,travel-t)
	var d=speed*dt-(speed-end_speed)*ramp*.5
	if dt<ramp:d=dt*(end_speed+.5*(speed-end_speed)*dt/ramp)
	return d if t<=travel*.5 else length-d

func sample(time:float,story:bool):
	if kind!=Kind.RAIL:
		position.y=origin.y+sin(time*1.7+origin.z)*.065
		bank=.011*sin(time+origin.z*.5)
	if kind==Kind.PARKED:return
	var half=period*.5
	var phase=fposmod(time+offset,period)
	var returning=phase>=half
	var t=phase-half if returning else phase
	var side=-1. if returning else 1.
	var d=distance_along(minf(travel,t))
	var u=clampf((t-travel)/turn,0.,1.)
	if kind==Kind.RAIL or kind==Kind.CROSS_TOWN:
		position.x=side*(d-stop)
		if kind==Kind.CROSS_TOWN:
			# Pivot while hovering inside the clear space above the railway.
			yaw=-side*PI*.5-PI*smoothstep(0.,1.,u)
			bank+=.09*sin(PI*u)
			position.y+=.7*sin(PI*u)*sin(PI*u)
		return
	if kind==Kind.EXPRESS:
		# Above the power lines, below the horizontal sky lanes.
		position.y+=6.4
	elif story:
		# Leave the street and patrol altitude clear for pedestrians.
		position.y+=3.95
	var angle=PI*u
	position.x=-side*radius*cos(angle)
	position.z=(NORTH if returning else SOUTH)-side*(d+radius*sin(angle))
	yaw=(-PI if returning else 0.)-angle
	bank+=.095*sin(angle)
