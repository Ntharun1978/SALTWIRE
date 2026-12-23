class_name PulseSource
extends Node3D
## Sends a harmless pulse from a ring every few seconds. The receiver lights up early enough to react.
## A missed pulse costs nothing. After two misses the right link is shown.

signal returned

var ring: ThreadRing
var receiver: ThreadRing
var when: Callable
var period: float = 5.0
var misses: int = 0
var clock: float = 0.0
var _ball: MeshInstance3D
var _hint: LinkStrip


static func make(from: ThreadRing, to: ThreadRing, active: Callable) -> PulseSource:
	var p: PulseSource = PulseSource.new()
	p.ring = from
	p.receiver = to
	p.when = active
	return p


func _ready() -> void:
	ring.enabled = when
	_ball = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.32
	s.height = 0.64
	_ball.mesh = s
	_hint = LinkStrip.new(0.2, true)
	_ball.material_override = _hint.material_override
	add_child(_ball)
	add_child(_hint)
	_ball.visible = false
	_hint.visible = false
	Events.pulse_returned.connect(_on_return)


func lead() -> float:
	return float(Data.tune("threat", "signal_min_lead_s")) + QuestBook.fitting_value("signal_early_add", 0.0) + float(Data.tuning["difficulty"][SaveStore.state["difficulty"]]["signal_bonus_s"])


func _on_return(id: String) -> void:
	if id == receiver.ring_id and when.call():
		misses = 0
		returned.emit()


func _physics_process(delta: float) -> void:
	var near: bool = when.call() and App.world.player.global_position.distance_to(ring.global_position) < 45.0
	_ball.visible = near and clock > period - lead()
	_hint.visible = near and misses >= 2
	if not near:
		clock = 0.0
		return
	clock += delta
	if _hint.visible:
		_hint.lay(LinkStrip.arc(ring.anchor(), receiver.anchor(), 0.04, 14), false)
	var charge: float = clampf((clock - (period - lead())) / lead(), 0.0, 1.0)
	if charge > 0.0:
		receiver.lit = 1.0
		ring.lit = 1.0
		_ball.global_position = ring.anchor() + Vector3.UP * (0.2 + 0.3 * charge)
		_ball.scale = Vector3.ONE * lerpf(0.3, 1.0, charge)
	var auto: bool = Settings.get_value("auto_pair") or Data.tuning["difficulty"][SaveStore.state["difficulty"]]["auto_pair"]
	var tool: ThreadTool = App.world.player.thread
	if auto and charge > 0.4 and tool.link_from(ring.ring_id) == null and tool.origin == ring:
		tool.target = receiver
		tool.commit()
	if clock >= period:
		clock = 0.0
		var link: SignalLink = tool.link_from(ring.ring_id)
		if link != null:
			link.send()
		else:
			misses += 1
			if misses == 2:
				Events.toast.emit(Data.text("signal_hint"))
