class_name BellLamplight
extends OmniLight3D
## People and Iri are not painted with the town's light map, so one real light gives them the glow of the lamps
## around them. It hangs at the middle of the lamps near Iri and slides from one to the next without a jump.

const REACH_M: float = 11.0

var region: RegionBellwake
## A scene can hang the light where two faces need it. Null means the lamps decide.
var focus: Variant = null


func _ready() -> void:
	light_energy = 0.0
	omni_range = 13.0
	omni_attenuation = 1.1
	shadow_enabled = false
	light_specular = 0.0
	light_color = BellGlow.warm()


func _process(delta: float) -> void:
	var p: Player = App.world.player
	if p == null:
		return
	var eye: Vector3 = p.global_position + Vector3.UP
	var sum: Vector3 = Vector3.ZERO
	var tone: Color = Color.BLACK
	var weight: float = 0.0
	for l: Dictionary in region.town.lamps:
		var gap: float = eye.distance_to(l["at"])
		if gap < REACH_M:
			var w: float = (1.0 - gap / REACH_M) ** 2 * float(l["size"]) * (1.6 if l["warm"] else 0.8)
			sum += l["at"] * w
			tone += (BellGlow.warm() if l["warm"] else Art.c("bell_lantern")) * w
			weight += w
	var want: float = 0.0
	if focus is Vector3:
		global_position = focus
		light_color = BellGlow.warm()
		want = 1.5
	elif weight > 0.0:
		var ease_in: float = 1.0 - exp(-4.0 * delta)
		var at: Vector3 = sum / weight
		# Never closer than an arm's length, so nobody burns out.
		if at.distance_to(eye) < 2.2:
			at = eye + (at - eye + Vector3.UP * 0.01).normalized() * 2.2
		global_position = at if light_energy < 0.01 else global_position.lerp(at, ease_in)
		light_color = light_color.lerp(Color(tone / weight, 1.0), ease_in)
		want = 1.7 * (1.0 - exp(-weight * 0.7)) * clampf(region.glow.wave, 0.0, 1.0)
	light_energy = move_toward(light_energy, want, delta * 2.0)
	visible = light_energy > 0.01
