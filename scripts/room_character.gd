## 寝そべった対戦相手の一枚絵を、表情と酔いに合わせて動かす。
extends MeshInstance3D

const DIR := "res://assets/room/rose/"
const IMAGE_SIZE := Vector2(1216.0, 832.0)
## 床に接する下端の中央（元絵の画素）
const ANCHOR := Vector2(592.0, 808.0)
## faces.webp の1コマが元絵のどこにあたるか。コマの並びは FACES の順。
const FACE_RECT := Vector4(312.0, 265.0, 302.0, 261.0)
const FACES: Array[String] = ["normal", "blink", "happy", "troubled", "scheme", "tipsy", "drunk", "passed_out"]
## 目を閉じている表情はまばたきしない
const CLOSED_FACES: Array[String] = ["happy", "passed_out"]

## 状態ごとの動き。角度は度、rate は速さの倍率。顔は同じ名前のコマを使う。
## legs: ひざ下の振れ幅 / rest: 脚を下ろす角度 / ears: 耳が垂れる角度 / twitch: 耳ぴくの間隔（秒、0 は無し）
## blush: 絵の赤みに足す分
const MOODS := {
	"normal": {"rate": 1.0, "legs": 7.0, "rest": 0.0, "hair": 1.0, "ears": 0.0, "twitch": 4.5, "blush": 0.0},
	"happy": {"rate": 1.7, "legs": 9.0, "rest": 0.0, "hair": 1.5, "ears": -2.0, "twitch": 1.4, "blush": 0.0},
	"troubled": {"rate": 0.8, "legs": 1.5, "rest": 3.0, "hair": 0.6, "ears": 9.0, "twitch": 0.0, "blush": 0.0},
	"scheme": {"rate": 1.35, "legs": 5.0, "rest": 0.0, "hair": 0.8, "ears": -3.0, "twitch": 2.2, "blush": 0.0},
	"tipsy": {"rate": 0.82, "legs": 8.5, "rest": 0.0, "hair": 1.3, "ears": 3.0, "twitch": 4.0, "blush": 0.15},
	"drunk": {"rate": 0.62, "legs": 10.0, "rest": 0.0, "hair": 1.8, "ears": 6.0, "twitch": 6.0, "blush": 0.3},
	"passed_out": {"rate": 0.55, "legs": 0.0, "rest": 7.0, "hair": 0.15, "ears": 11.0, "twitch": 0.0, "blush": 0.35},
}

var base_texture: Texture2D = load(DIR + "base.webp")

var _material := ShaderMaterial.new()
var _mood := "normal"
var _now: Dictionary = MOODS["normal"].duplicate()
var _phase := 0.0
var _clock := 0.0
var _next_blink := 2.0
var _blink_at := -10.0
var _next_twitch := 3.0
var _twitch_at := -10.0
var _twitch_ear := 0
var _face_from := 0
var _face_to := 0
var _face_mix := 1.0


## pixel_size は元絵の1画素ぶんのワールド長さ
func setup(pixel_size: float) -> void:
	var quad := QuadMesh.new()
	quad.size = IMAGE_SIZE * pixel_size
	quad.center_offset = Vector3((IMAGE_SIZE.x * 0.5 - ANCHOR.x) * pixel_size,
			(ANCHOR.y - IMAGE_SIZE.y * 0.5) * pixel_size, 0.0)
	mesh = quad
	_material.shader = load("res://shaders/character_motion.gdshader")
	_material.set_shader_parameter("base_texture", base_texture)
	_material.set_shader_parameter("faces_texture", load(DIR + "faces.webp"))
	_material.set_shader_parameter("face_count", float(FACES.size()))
	for id in ["weight_a", "weight_b", "weight_c"]:
		_material.set_shader_parameter(id, load(DIR + id + ".png"))
	_material.set_shader_parameter("image_size", IMAGE_SIZE)
	_material.set_shader_parameter("face_rect", FACE_RECT)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apply(0.0, 0.0)


func set_mood(mood: String, tint: Color) -> void:
	var next := mood if MOODS.has(mood) else "normal"
	if next != _mood and MOODS[next].twitch > 0.0:
		_next_twitch = minf(_next_twitch, _clock + 0.15)
	if next != _mood:
		# 表情は短く重ねて切り替える
		_face_from = _face_to
		_face_to = FACES.find(next)
		_face_mix = 0.0
	_mood = next
	_material.set_shader_parameter("tint", tint)


func _process(delta: float) -> void:
	_clock += delta
	_face_mix = minf(1.0, _face_mix + delta / 0.12)
	var target: Dictionary = MOODS[_mood]
	var follow := 1.0 - exp(-delta * 4.0)
	for key in _now:
		if key != "twitch":
			_now[key] = lerpf(_now[key], target[key], follow)
	_phase += delta * 2.45 * _now.rate
	if _clock >= _next_blink:
		_blink_at = _clock
		_next_blink = _clock + randf_range(2.2, 5.0)
	if target.twitch > 0.0 and _clock >= _next_twitch:
		_twitch_at = _clock
		_twitch_ear = randi() % 2
		_next_twitch = _clock + target.twitch * randf_range(0.6, 1.4)
	var blink := clampf(1.6 * (1.0 - absf(_clock - _blink_at - 0.14) / 0.14), 0.0, 1.0)
	var twitch := maxf(0.0, 1.0 - absf(_clock - _twitch_at - 0.16) / 0.16)
	_apply(blink, sin(twitch * PI * 0.5) ** 2)


func _apply(blink: float, twitch: float) -> void:
	var p := _phase
	var legs: float = _now.legs
	var hair: float = _now.hair
	var ears: float = _now.ears
	# 左耳は反時計回り、右耳は時計回りで外へ倒れる
	var ear_l := -ears - (7.0 * twitch if _twitch_ear == 0 else 0.0) + sin(p * 0.5) * 0.8
	var ear_r := ears + (7.0 * twitch if _twitch_ear == 1 else 0.0) - sin(p * 0.5) * 0.8
	# 脚を下ろすときは外側へ寝かせる
	var near: float = legs * sin(p) + _now.rest
	var far: float = legs * sin(p + PI * 0.8) + _now.rest
	_material.set_shader_parameter("angle_a", _radians(Vector3(near, far, ear_l)))
	_material.set_shader_parameter("angle_b", _radians(Vector3(ear_r,
			1.6 * hair * sin(p + 0.4), -1.6 * hair * sin(p + 0.9))))
	_material.set_shader_parameter("angle_c", Vector2(deg_to_rad(1.4 * hair * sin(p * 0.5)),
			deg_to_rad(-1.0 * hair * sin(p * 0.5 + 1.0))))
	_material.set_shader_parameter("breath", 3.0 * sin(p))
	_material.set_shader_parameter("face_from", float(_face_from))
	_material.set_shader_parameter("face_to", float(_face_to))
	_material.set_shader_parameter("face_mix", _face_mix)
	_material.set_shader_parameter("blink", 0.0 if _mood in CLOSED_FACES else blink)
	_material.set_shader_parameter("blush", _now.blush)


func _radians(degrees: Vector3) -> Vector3:
	return degrees * (PI / 180.0)
