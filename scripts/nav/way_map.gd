class_name WayMap
extends Resource
## Where Iri can walk on one island, or where the skiff can sail. Sampled from the real collision by tools/bake_ways.sh.
## Squares of one to many cells carry a height and a class of ground. Links say which squares meet.
## A route finder reads it from a worker thread, so nothing here changes after loading.

enum Ground {ROAD, OPEN, EDGE, WADE, HOT, TIDE, SEA, SHORE}

@export var area: String = ""
@export var cell: float = 1.0
## World position of the north-west corner of the grid.
@export var corner: Vector2 = Vector2.ZERO
@export var wide: int = 0
@export var deep: int = 0
## Which squares lie over each cell: cell c owns cell_node[cell_start[c] .. cell_start[c + 1]].
@export var cell_start: PackedInt32Array = []
@export var cell_node: PackedInt32Array = []
@export var spots: PackedVector3Array = []
@export var ground: PackedByteArray = []
@export var link_start: PackedInt32Array = []
## The other square, counted from this one. Small numbers pack better.
@export var link_to: PackedInt32Array = []
## 0 is always open. n is rules[n - 1].
@export var link_rule: PackedByteArray = []
@export var rules: PackedStringArray = []
## Ladders, bridges, lifts and rides: two squares, the exact ends, a kind, a rule and whether it goes both ways.
@export var ride_from: PackedInt32Array = []
@export var ride_to: PackedInt32Array = []
@export var ride_ends: PackedVector3Array = []
@export var ride_kind: PackedStringArray = []
@export var ride_rule: PackedStringArray = []
@export var ride_both: PackedByteArray = []

const STEP_UP_M: float = 0.6
const WALL_TOLL: float = 6.0


func cell_at(at: Vector3) -> int:
	var i: int = floori((at.x - corner.x) / cell)
	var j: int = floori((at.z - corner.y) / cell)
	return j * wide + i if i >= 0 and j >= 0 and i < wide and j < deep else -1


func node_near(at: Vector3, reach: float, leaving: bool = false) -> int:
	## The square under or beside a point, on the level closest to it. -1 when there is none in reach.
	## `leaving`: Iri stands there, perhaps on a rock or in the water, so a beach is nearer to her than a wall top.
	var best: int = -1
	var best_d: float = INF
	var rings: int = ceili(reach / cell)
	var ci: int = floori((at.x - corner.x) / cell)
	var cj: int = floori((at.z - corner.y) / cell)
	for r: int in rings + 1:
		if best >= 0 and (r - 1) * cell > best_d:
			break
		for j: int in range(maxi(cj - r, 0), mini(cj + r, deep - 1) + 1):
			var edge: bool = absi(j - cj) == r
			for i: int in range(ci - r, ci + r + 1, 1 if edge else maxi(2 * r, 1)):
				if i < 0 or i >= wide:
					continue
				var c: int = j * wide + i
				var gap: float = Vector2(corner.x + (i + 0.5) * cell - at.x, corner.y + (j + 0.5) * cell - at.z).length() - cell * 0.71
				for k: int in range(cell_start[c], cell_start[c + 1]):
					var n: int = cell_node[k]
					var d: float = maxf(gap, 0.0) + absf(spots[n].y - at.y) * 2.0
					if leaving and gap > 0.0:
						d += maxf(spots[n].y - at.y - STEP_UP_M, 0.0) * WALL_TOLL
					if d < best_d:
						best = n
						best_d = d
	return best if best_d <= reach * 2.0 else -1


func passable(open: Dictionary) -> PackedByteArray:
	## For each number in link_rule, whether that rule holds in a snapshot of them all.
	var out: PackedByteArray = [1]
	for r: String in rules:
		out.append(1 if open.get(r, false) else 0)
	return out


func linked(a: int, b: int, way: PackedByteArray) -> bool:
	## Whether two squares meet while the gates are as `way` says.
	for k: int in range(link_start[a], link_start[a + 1]):
		if link_to[k] == b - a:
			return way[link_rule[k]] == 1
	return false


func straight(from: Vector3, to: Vector3, start: int, way: PackedByteArray) -> float:
	## Cost of the straight line between two points, or INF when ground is missing on it. `start` is the square under `from`.
	var flat: Vector2 = Vector2(to.x - from.x, to.z - from.z)
	var far: float = flat.length()
	var steps: int = maxi(ceili(far / (cell * 0.45)), 1)
	var here: int = start
	var last: int = cell_at(from)
	var cost: float = 0.0
	var each: float = far / steps
	for s: int in range(1, steps + 1):
		var p: Vector3 = from.lerp(to, s / float(steps))
		var c: int = cell_at(p)
		if c < 0:
			return INF
		if c != last:
			last = c
			var next: int = -1
			for k: int in range(cell_start[c], cell_start[c + 1]):
				var n: int = cell_node[k]
				if n == here or linked(here, n, way):
					next = n
					break
			if next < 0:
				return INF
			here = next
		cost += each * WayMap.toll(ground[here])
	return cost


static func toll(kind: int) -> float:
	return _tolls()[kind]


static var _toll: PackedFloat32Array = []


static func _tolls() -> PackedFloat32Array:
	if _toll.is_empty():
		var c: Dictionary = Data.file("ways")["cost"]
		var t: PackedFloat32Array = []
		for id: String in ["road", "open", "edge", "wade", "hot", "tide", "sea", "shore"]:
			t.append(float(c[id]))
		_toll = t
	return _toll
