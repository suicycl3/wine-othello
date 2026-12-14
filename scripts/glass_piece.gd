## 駒1個ぶんのワイングラス
extends Node3D

const Othello := preload("res://scripts/othello.gd")

const WINE_COLORS := {
	1: Color(0.42, 0.0, 0.07),
	2: Color(0.98, 0.86, 0.42),
}

static var _glass_mesh: ArrayMesh
static var _wine_mesh: ArrayMesh
static var _glass_material: StandardMaterial3D
static var _wine_materials := {}

var color := 0
## 見た目の赤と白を入れ替える（あなたが白ワインのとき）
var swapped := false
var _body := Node3D.new()
var _wine := MeshInstance3D.new()


func _init() -> void:
	_build_shared()
	add_child(_body)
	_wine.mesh = _wine_mesh
	_body.add_child(_wine)
	var glass := MeshInstance3D.new()
	glass.mesh = _glass_mesh
	glass.material_override = _glass_material
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(glass)


func set_color(value: int) -> void:
	color = value
	_wine.material_override = _material(value)


func _material(value: int) -> StandardMaterial3D:
	return _wine_materials[3 - value if swapped else value]


## 上から置かれる演出
func drop_in() -> void:
	_body.position.y = 1.2
	var t := create_tween()
	t.tween_property(_body, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## 持ち上げて一回転し、中身が入れ替わる演出
func flip_to(value: int, delay: float) -> void:
	color = value
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(_body, "position:y", 0.7, 0.18).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_body, "rotation:z", PI * 0.45, 0.18)
	t.tween_callback(func(): _wine.material_override = _material(value))
	t.tween_property(_body, "position:y", 0.0, 0.2).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_body, "rotation:z", 0.0, 0.2)


static func _build_shared() -> void:
	if _glass_mesh != null:
		return
	# (半径, 高さ) の輪郭を回転させて作る
	_glass_mesh = _lathe([
		Vector2(0.0, 0.012), Vector2(0.21, 0.012), Vector2(0.20, 0.025), Vector2(0.035, 0.045),
		Vector2(0.025, 0.20), Vector2(0.06, 0.23), Vector2(0.21, 0.30), Vector2(0.27, 0.40),
		Vector2(0.265, 0.52), Vector2(0.24, 0.62),
	])
	_wine_mesh = _lathe([
		Vector2(0.0, 0.235), Vector2(0.055, 0.24), Vector2(0.195, 0.305), Vector2(0.253, 0.40),
		Vector2(0.252, 0.47), Vector2(0.0, 0.47),
	])
	_glass_material = StandardMaterial3D.new()
	_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_material.albedo_color = Color(0.85, 0.93, 1.0, 0.16)
	_glass_material.roughness = 0.05
	_glass_material.metallic_specular = 1.0
	_glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass_material.rim_enabled = true
	_glass_material.rim = 0.6
	for key in WINE_COLORS:
		var m := StandardMaterial3D.new()
		m.albedo_color = WINE_COLORS[key]
		m.roughness = 0.15
		m.emission_enabled = true
		m.emission = WINE_COLORS[key]
		m.emission_energy_multiplier = 0.18
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_wine_materials[key] = m


static func _lathe(profile: Array, segments := 24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var n2 := Vector2(b.y - a.y, a.x - b.x).normalized()
		for s in segments:
			var a0 := TAU * s / segments
			var a1 := TAU * (s + 1) / segments
			var quad := [[a, a0], [b, a0], [b, a1], [a, a0], [b, a1], [a, a1]]
			for v in quad:
				var p: Vector2 = v[0]
				var ang: float = v[1]
				st.set_normal(Vector3(cos(ang) * n2.x, n2.y, sin(ang) * n2.x))
				st.add_vertex(Vector3(cos(ang) * p.x, p.y, sin(ang) * p.x))
	return st.commit()
