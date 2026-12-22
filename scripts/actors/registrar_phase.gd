class_name RegistrarPhase
extends Node3D
## One part of the last fight. It owns its props, runs a small list of beats and answers for the hinge or drum that is open.

var b: Registrar
var hall: SortingHall
var tune: Dictionary
var beat: String = ""
var t: float = 0.0
## Failures per step. The second one brings a clear hint.
var fails: Dictionary = {}
var _strip: LinkStrip


func setup(boss: Registrar, key: String) -> void:
	b = boss
	hall = boss.hall
	tune = boss.tune[key]


func _ready() -> void:
	_strip = LinkStrip.new(0.2, true)
	add_child(_strip)
	_strip.visible = false
	build()
	stop()


func build() -> void:
	pass


func start() -> void:
	pass


func stop() -> void:
	go("")


func renew() -> void:
	## Forgets parts that were already broken. Called when a whole new fight starts.
	pass


func show_props(_on: bool) -> void:
	pass


func go(next: String) -> void:
	beat = next
	t = 0.0
	_strip.visible = false
	on_beat(next)


func on_beat(_next: String) -> void:
	pass


func tick(delta: float) -> void:
	## Every frame of the fight. think() only runs while nothing is open.
	t += delta


func think(_delta: float) -> void:
	pass


func hit(_damage: float) -> void:
	pass


func closed() -> void:
	pass


func clasp() -> Vector3:
	return b.global_position + Vector3.UP


func clasp_radius() -> float:
	return 1.4


func frame() -> Vector3:
	return b.global_position + Vector3.UP * 6.0


func look_at_yaw(to_player: float) -> float:
	## Where the face turns. Usually after Iri.
	return to_player


func total() -> float:
	return 1.0


func left() -> float:
	return 1.0


func marks() -> Array:
	return [0.5]


# Hints

func fail(step: String) -> void:
	fails[step] = int(fails.get(step, 0)) + 1
	if hinting(step):
		Events.toast.emit(Data.text("bf_hint_" + step))


func hinting(step: String) -> bool:
	return int(fails.get(step, 0)) >= int(b.tune["hint_after"])


func show_way(from: ThreadRing, to: ThreadRing, on: bool) -> void:
	_strip.visible = on
	if on:
		_strip.lay(LinkStrip.arc(from.anchor(), to.anchor(), 0.04, 14), false)


func signal_pair(source: ThreadRing, receiver: ThreadRing, step: String, wait: float) -> void:
	## Keeps a loose lead live: lights the match, sends the pulse once linked, pairs by itself if the player asked for that.
	var tool: ThreadTool = hall.registrar.world.player.thread
	receiver.lit = 1.0
	source.lit = 1.0
	show_way(source, receiver, hinting(step))
	var link: SignalLink = tool.link_from(source.ring_id)
	if link == null and b.auto_pair() and wait > float(b.tune["auto_pair_s"]) and tool.origin == source:
		tool.target = receiver
		tool.commit()
	elif link != null and not link.is_carrying() and link._age > 0.45:
		link.send()


static func ring(id: String, kind: String, with: Array, symbol: String, on: Node3D, at: Vector3) -> ThreadRing:
	var r: ThreadRing = ThreadRing.make(id, kind, with, symbol)
	on.add_child(r)
	r.position = at
	return r
