class_name Moves
# Recorded human movement (run cycles, a jump, a roll, a trip, a glance back, getting up). Each frame says how far every bone has turned from a T-pose.
class Pose:
	var q := PackedVector4Array(); var p := Vector4.ZERO
	func _init() -> void: q.resize(22)
static var bones: Array; static var clips: Dictionary; static var mir: Array; static var frames: Array[PackedVector4Array] = []
const LEGS := [10, 11, 12, 18, 19, 20]
const RUNS := {"shark": "run1", "pine": "run2", "fish": "run2", "coco": "run2", "flam": "run2"}
static func setup() -> void:
	if frames.size(): return
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/moves.json")); bones = h.bones; clips = h.clips; mir = h.mir
	var d := FileAccess.get_file_as_bytes("res://assets/moves.dat").decompress(int(h.bytes), FileAccess.COMPRESSION_DEFLATE); var st := int(h.st); var nb := bones.size()
	for f in d.size() / (st * 2):
		var a := PackedVector4Array(); a.resize(nb + 1); var o := f * st * 2
		for n in nb + 1: var i := o + n * 8; a[n] = Vector4(d.decode_s16(i), d.decode_s16(i + 2), d.decode_s16(i + 4), d.decode_s16(i + 6))
		frames.append(a)
static func at(out: Pose, name: String, ph: float, mirror := false) -> Pose:   # one moment of a clip, ph from 0 to 1
	var c: Dictionary = clips[name]; var x: float = clampf(ph, 0, .99999) * (c.n - 1); var i := int(x); var k: float = x - i; var a := frames[int(c.at) + i]; var b := frames[int(c.at) + i + 1]; var nb := bones.size()
	for n in nb:
		if mirror: var m := int(mir[n]); var v := a[m].lerp(b[m], k).normalized(); out.q[n] = Vector4(v.x, -v.y, -v.z, v.w)
		else: out.q[n] = a[n].lerp(b[n], k).normalized()
	out.p = a[nb].lerp(b[nb], k) / 10000.0
	if mirror: out.p.x = -out.p.x
	return out
static func mix(a: Pose, b: Pose, w: float, from := 0, to := 22) -> Pose:   # a moves towards b
	if w <= 0: return a
	for n in range(from, to): var s := -w if a.q[n].dot(b.q[n]) < 0 else w; a.q[n] = (a.q[n] * (1 - w) + b.q[n] * s).normalized()
	if from == 0: a.p = a.p.lerp(b.p, w)
	return a
static var _c := Pose.new()
static func run(out: Pose, ph: float, who: String, fast: float) -> Pose: return mix(at(out, RUNS[who], ph), at(_c, "fast", ph), minf(1, .15 + fast * 1.1))
static func apart(a: PackedVector4Array, b: PackedVector4Array) -> float:
	var e := 0.0
	for n in LEGS: e += 1 - absf(a[n].dot(b[n]))
	return e
