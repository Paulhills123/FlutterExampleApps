class_name Student extends Node3D
# The player's body. Walk, jog and run are recorded human movement, blended so that the feet keep time with the ground.
const CLIPS := ["idle", "walk", "jog", "run"]
const SPEED := [0., 1.4, 3.36, 5.58] # ground speed at which each recording keeps its feet still
var skel: Skeleton3D
var tracks := [] # per bone: [bone, track in each clip]
var hip_tracks := []
var hip_bone := -1
var anims := []
var phase := 0.; var still := 0.; var v := 0.; var air := 0.; var lean := 0.
signal step_down

func _init():
	var body: Node3D = load("res://models/student.glb").instantiate(); body.rotation.y = PI / 2; add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]; var ap: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	for n in CLIPS: anims.append(ap.get_animation(n))
	ap.active = false; hip_bone = skel.find_bone("hips")
	for b in skel.get_bone_count():
		var l := []
		for a in anims:
			var t := -1; for i in a.get_track_count(): if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(i)).get_slice(":", 1) == skel.get_bone_name(b): t = i
			l.append(t)
		if l.max() >= 0: tracks.append([b, l])
	for a in anims:
		var t := -1; for i in a.get_track_count(): if a.track_get_type(i) == Animation.TYPE_POSITION_3D and String(a.track_get_path(i)).get_slice(":", 1) == "hips": t = i
		hip_tracks.append(t)
	var look := {"skin": "student_skin.jpg", "clothes": "student_clothes.jpg", "shoes": "student_shoes.jpg", "eyes": "student_eyes.jpg", "hair": "student_hair.png", "lashes": "student_lashes.png"}
	for m in body.find_children("*", "MeshInstance3D", true, false):
		var k: String = m.name.replace("student_", ""); var s := StandardMaterial3D.new(); s.albedo_texture = load("res://models/" + look[k]); s.roughness = .55 if k in ["skin", "eyes", "shoes"] else .95; s.metallic_specular = .35
		if k == "clothes": s.normal_enabled = true; s.normal_texture = load("res://models/student_clothes_normal.jpg")
		if k in ["hair", "lashes"]: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.alpha_scissor_threshold = .3; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = s; m.extra_cull_margin = 2.

func hips() -> float: return skel.get_bone_global_pose(hip_bone).origin.y

func pose(a: int, b: int, k: float, ta: float, tb: float, fly: float):
	var A: Animation = anims[a]; var B: Animation = anims[b]; var R: Animation = anims[3]; var tr := phase * R.length
	for t in tracks:
		var l: Array = t[1]; if l[a] < 0 or l[b] < 0: continue
		var q := A.rotation_track_interpolate(l[a], ta)
		if k > .001: q = q.slerp(B.rotation_track_interpolate(l[b], tb), k)
		if fly > .001 and l[3] >= 0: q = q.slerp(R.rotation_track_interpolate(l[3], tr), fly)
		skel.set_bone_pose_rotation(t[0], q)
	if hip_tracks[a] >= 0 and hip_tracks[b] >= 0: skel.set_bone_pose_position(hip_bone, A.position_track_interpolate(hip_tracks[a], ta).lerp(B.position_track_interpolate(hip_tracks[b], tb), k))

func animate(dt: float, speed: float, airborne: bool, turning: float):
	v += (speed - v) * minf(1., dt * 10.); if v < .03: v = 0.
	air += (float(airborne) - air) * minf(1., dt * 9.)
	var i := 0
	while i < 2 and v > SPEED[i + 1]: i += 1
	var a: Animation = anims[i]; var b: Animation = anims[i + 1]; var k := minf(1., (v - SPEED[i]) / (SPEED[i + 1] - SPEED[i]))
	var beat := maxf(.55, k) / b.length if i == 0 else (1. - k) / a.length + k / b.length
	if v > 0.:
		var old := phase; phase = fmod(phase + dt * beat * maxf(1., v / SPEED[3]) * (1. - air * .8), 1.)
		if air < .3 and (phase < old or (old < .5 and phase >= .5)): step_down.emit()
	else: phase *= 1. - minf(1., dt * 3.)
	still += dt
	pose(i, i + 1, k, fmod(still, a.length) if i == 0 else phase * a.length, phase * b.length, air)
	lean += (clampf(turning * v * .012, -.16, .16) - lean) * minf(1., dt * 6.); basis = Basis(Vector3.UP, rotation.y) * Basis(Vector3.RIGHT, -lean)

# hands on the handlebar and knees bent, for the open keke
func sit():
	pose(0, 0, 0., 0., 0., 0.)
	for s in ["L", "R"]:
		var o := .12 if s == "L" else -.12
		for q in [["thigh", -1.42, o], ["shin", 1.35, 0.], ["foot", .05, 0.]]: skel.set_bone_pose_rotation(skel.find_bone(q[0] + s), Quaternion(Vector3.RIGHT, q[1]) * Quaternion(Vector3.BACK, q[2]))
		for q in [["arm", -.75], ["fore", -.45]]: var n := skel.find_bone(q[0] + s); skel.set_bone_pose_rotation(n, Quaternion(Vector3.RIGHT, q[1]) * skel.get_bone_pose_rotation(n))
