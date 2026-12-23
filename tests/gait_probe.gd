extends SceneTree
## Prints joint angles over one cycle: godot --headless --path . --script res://tests/gait_probe.gd
func _init() -> void:
	var rig: HumanRig = HumanRig.make()
	for speed: float in [0.8, 1.8, 3.2, 5.5, 7.2]:
		var g: IriGait = IriGait.new()
		for i: int in 60:
			g.advance(speed, 0.05)
		print("speed %.1f stride %.2f duty %.3f steps/min %.0f" % [speed, g.stride(speed), g.duty(speed), 120.0 * speed / g.stride(speed)])
		var row: Array[String] = ["", "", "", "", ""]
		for i: int in 20:
			g.phase = i / 20.0
			var p: Pose = Pose.new()
			g.fill(p, speed)
			rig.hold(p)
			var hip: Vector3 = rig.spot[HumanRig.THIGH_L]
			var knee: Vector3 = rig.spot[HumanRig.SHIN_L]
			var ankle: Vector3 = rig.spot[HumanRig.FOOT_L]
			var goal: Vector3 = p.v[Pose.FOOT_L] + Vector3(0, 0.07, 0)
			var a: Vector3 = knee - hip
			var b: Vector3 = ankle - knee
			row[0] += "%5.0f" % rad_to_deg(atan2(-a.z, -a.y))
			row[1] += "%5.0f" % rad_to_deg(a.angle_to(b))
			row[2] += "%5.1f" % (100.0 * p.v[Pose.FOOT_L].y)
			row[3] += "%5.1f" % (100.0 * ankle.distance_to(goal))
			row[4] += "%5.1f" % (100.0 * p.v[Pose.HIP_P].y)
		for i: int in 5:
			print(["thigh", "knee ", "foot ", "short", "hips "][i], row[i])
	quit()
