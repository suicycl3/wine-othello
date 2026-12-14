## 部屋で寝転がって遊ぶ表示。床・ベッド・対戦相手・小物を盤と同じ3D空間に置く。
## 位置は「画面上のここで床に接する」という指定から、カメラを通して床の座標を求める。
extends "res://scripts/board_view.gd"

const RoomCharacter := preload("res://scripts/room_character.gd")

const ROOM_DIR := "res://assets/room/"
const ROOM_CAMERA_POS := Vector3(0.0, 8.6, 9.2)
const ROOM_CAMERA_TARGET := Vector3(0.0, 0.0, -6.0)
const ROOM_FOV := 50.0
const SCREEN := Vector2(1280.0, 720.0)
const FLOOR_Y := -0.2
const RUG_Y := -0.15
## 元絵1画素が画面上の何画素か、下端の中央の画面座標
const CHARACTER_SCALE := 0.5
const CHARACTER_BOTTOM := 442.0
const CHARACTER_X := 628.0
## 部屋の奥行き（盤の中心が原点、手前が +z。1単位は約7.5cm）
## ベッドは長い側面をこちらに向ける。寝転がる体の一番奥（z=-7付近）との間に床を残す。
const BED_Z := -11.5
const CURTAIN_Z := -15.5
const WALL_Z := -23.0
## 画面上の幅と中心。枕がキャラの左に出るように少し左へ寄せる。
const BED_SCREEN_WIDTH := 640.0
const BED_SCREEN_X := 560.0
const CURTAIN_SCREEN_WIDTH := 250.0
const CURTAIN_SCREEN_X: Array[float] = [105.0, 1180.0]
## [画像名, 中心x, 接地y, 幅, 色]
const PROPS := [
	["fox", 340.0, 500.0, 128.0, Color(0.88, 0.82, 0.84)],
	["cushion", 1120.0, 392.0, 184.0, Color(0.96, 0.92, 0.93)],
	["crackers", 1112.0, 535.0, 180.0, Color(0.95, 0.91, 0.9)],
]
const BOTTLE_AT := Vector2(344.0, 642.0)
var _red_bottle: Node3D
var _white_bottle: Node3D
const WHITE_BOTTLE_AT := Vector2(916.0, 588.0)
## 勝負が1つ終わるごとに増える小物。1要素が1勝負ぶんで、[種類, 画面上の接地点, 寝かせる向き(度、立てるなら null)]
## 左下の自分のパネル（上端は y=370 あたり）と右下の状態パネルに隠れない場所に置く。
const CLUTTER := [
	[["water", Vector2(922.0, 700.0), null], ["red", Vector2(150.0, 350.0), 20.0]],
	[["white", Vector2(962.0, 405.0), null], ["water", Vector2(236.0, 312.0), null]],
	[["red", Vector2(108.0, 292.0), null], ["water", Vector2(950.0, 482.0), -35.0]],
	[["white", Vector2(72.0, 342.0), -15.0], ["water", Vector2(975.0, 318.0), null]],
	[["red", Vector2(1246.0, 450.0), null], ["white", Vector2(182.0, 278.0), null]],
	[["water", Vector2(262.0, 355.0), null], ["red", Vector2(936.0, 262.0), 160.0]],
]
const FLOOR_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float angle;
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * world.xz;
	float row = floor(p.y / 0.62);
	float along = p.x / 4.2 + hash(vec2(row, 3.0));
	vec2 id = vec2(floor(along), row);
	vec3 color = mix(vec3(0.34, 0.19, 0.16), vec3(0.50, 0.30, 0.22), hash(id));
	color *= 0.95 + 0.05 * sin(p.y * 37.0 + sin(p.x * 2.3 + row) * 3.0);
	float seam = min(fract(p.y / 0.62) * 0.62, fract(along) * 4.2);
	color *= mix(0.55, 1.0, smoothstep(0.0, 0.035, seam));
	ALBEDO = color;
	ROUGHNESS = 0.8;
}
"""

const RUG_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec2 half_size;
uniform sampler2D fur : filter_linear_mipmap, repeat_enable;
varying vec2 local;
void vertex() { local = VERTEX.xz; }
void fragment() {
	float n = texture(fur, local * 0.33).r;
	float fine = texture(fur, local * 1.1).r;
	vec2 q = abs(local) - half_size + vec2(1.1);
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 1.0;
	if (edge + (fine - 0.5) * 0.42 > 0.0) discard;
	ALBEDO = vec3(0.80, 0.61, 0.67) * (0.74 + n * 0.28 + fine * 0.24);
	ROUGHNESS = 1.0;
}
"""

var _time := 0.0
var _opponent_drunk := 0.0
var _character := RoomCharacter.new()
var _character_base := Vector3.ZERO
var _shadow_root := Node3D.new()
var _shadow_texture: GradientTexture2D
var _clutter := Node3D.new()
var _clutter_count := 0


func _ready() -> void:
	super()
	_build_environment()
	_build_table()
	camera.fov = ROOM_FOV
	camera.look_at_from_position(ROOM_CAMERA_POS, ROOM_CAMERA_TARGET)
	_build_floor()
	_build_bed()
	_build_props()
	add_child(_clutter)
	_build_character()
	_build_grade()


func _process(delta: float) -> void:
	_time += delta
	# 酔いに応じた体の揺れ。床に接する下端を軸にする。
	var sway := sin(_time * 1.3) * 0.2 * _opponent_drunk
	var tilt := Basis(Vector3.BACK, sin(_time * 1.3 + 0.8) * 0.018 * _opponent_drunk)
	_character.basis = camera.basis * tilt
	_character.position = _character_base + camera.basis.x * sway
	_shadow_root.position.x = sway


## 絵は寝そべりの一枚だけを使い、表情の名前で顔と動きを切り替える
func set_opponent(mood: String, drunk: float) -> void:
	# 酔いつぶれた後は揺れも止める
	_opponent_drunk = 0.0 if mood == "passed_out" else drunk
	_character.set_mood(mood, Color(0.97, 0.93, 0.93))


func set_size(value: int) -> void:
	if value == size:
		return
	super(value)
	# 盤の色を部屋に合わせる
	var index := 0
	for tile in _tiles.get_children():
		if tile.is_queued_for_deletion():
			continue
		var even := (index % size + index / size) % 2 == 0
		var material := (tile as MeshInstance3D).material_override as StandardMaterial3D
		material.albedo_color = Color(0.47, 0.30, 0.39) if even else Color(0.39, 0.24, 0.33)
		index += 1


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.15, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.76, 0.84)
	env.ambient_light_energy = 0.68
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	# 左上からの灯り。盤、グラス、ボトルの影は同じ向きに落ちる。
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color(1.0, 0.9, 0.8)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-6.0, 2.6, -2.5)
	lamp.light_color = Color(1.0, 0.66, 0.4)
	lamp.light_energy = 1.1
	lamp.omni_range = 10.0
	add_child(lamp)


## 盤は床のラグに直接置く
func _build_table() -> void:
	_box(Vector3(BOARD_WIDTH + 0.3, 0.1, BOARD_WIDTH + 0.3), Vector3(0, -0.095, 0), Color(0.8, 0.67, 0.64), 0.8)


func _build_floor() -> void:
	var floor_material := _shader(FLOOR_SHADER)
	floor_material.set_shader_parameter("angle", 0.0)
	_plane(Vector2(60.0, 44.0), Vector3(0, FLOOR_Y, 0), floor_material)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	var fur := NoiseTexture2D.new()
	fur.noise = noise
	fur.seamless = true
	fur.generate_mipmaps = true
	var rug_material := _shader(RUG_SHADER)
	var half := Vector2(6.8, 8.0)
	rug_material.set_shader_parameter("half_size", half)
	rug_material.set_shader_parameter("fur", fur)
	_plane(half * 2.0 + Vector2(0.6, 0.6), Vector3(0, RUG_Y, -2.0), rug_material)


## 部屋の奥のベッドと、左右のカーテンと壁
func _build_bed() -> void:
	_box(Vector3(80.0, 20.0, 0.2), Vector3(0, 9.8, WALL_Z), Color(0.76, 0.64, 0.62), 1.0)
	for screen_x in CURTAIN_SCREEN_X:
		_stand("curtain", screen_x, CURTAIN_Z, CURTAIN_SCREEN_WIDTH, Color(0.8, 0.72, 0.77))
	var foot := _stand("bed_side", BED_SCREEN_X, BED_Z, BED_SCREEN_WIDTH, Color(0.87, 0.82, 0.86))
	# ベッドの下と足元の影
	var width := _world_length(BED_SCREEN_WIDTH, foot)
	_floor_shadow(self, foot + Vector3(0, 0.012, -0.6), Vector2(width * 1.2, 5.0), 0.75)
	_floor_shadow(self, foot + Vector3(0, 0.014, 0.1), Vector2(width * 1.05, 2.0), 0.55)


## 奥行き z の床に立つ絵。画面上の中心xと幅で指定する。
func _stand(id: String, screen_x: float, z: float, screen_width: float, tint: Color) -> Vector3:
	var screen_y := camera.unproject_position(Vector3(0.0, FLOOR_Y, z)).y
	var foot := _floor_point(Vector2(screen_x, screen_y), FLOOR_Y)
	var sprite := _billboard()
	sprite.texture = load(ROOM_DIR + id + ".webp")
	var size_px := sprite.texture.get_size()
	sprite.pixel_size = _world_length(screen_width, foot) / size_px.x
	sprite.offset = Vector2(0.0, size_px.y * 0.5)
	sprite.position = foot
	sprite.modulate = tint
	return foot


func _build_props() -> void:
	for prop in PROPS:
		var foot := _floor_point(Vector2(prop[1], prop[2]), FLOOR_Y)
		var sprite := _billboard()
		sprite.texture = load(ROOM_DIR + prop[0] + ".webp")
		var size_px := sprite.texture.get_size()
		sprite.pixel_size = _world_length(prop[3], foot) / size_px.x
		sprite.offset = Vector2(0.0, size_px.y * 0.5)
		sprite.position = foot
		sprite.modulate = prop[4]
		var width := _world_length(prop[3], foot)
		_floor_shadow(self, foot + Vector3(0.08, 0.014, -width * 0.1), Vector2(width * 1.35, width * 0.75), 0.85)
	_red_bottle = _build_bottle(self, "red", BOTTLE_AT)
	_white_bottle = _build_bottle(self, "white", WHITE_BOTTLE_AT)


## あなたが白ワインのとき、盤のグラスと手前の瓶の色を入れ替える。盤を並べる前に呼ぶ。
func set_wine_swapped(value: bool) -> void:
	swapped = value
	var red_at := _floor_point(BOTTLE_AT, FLOOR_Y)
	var white_at := _floor_point(WHITE_BOTTLE_AT, FLOOR_Y)
	_red_bottle.position = white_at if value else red_at
	_white_bottle.position = red_at if value else white_at


## 空いたボトルと水を、count 勝負ぶん並べる
func set_clutter(count: int) -> void:
	count = clampi(count, 0, CLUTTER.size())
	if count == _clutter_count:
		return
	_clutter_count = count
	for child in _clutter.get_children():
		child.queue_free()
	for i in count:
		for item in CLUTTER[i]:
			_build_bottle(_clutter, item[0], item[1], item[2])


## ボトルは3Dで作る。lying を指定すると、その向きに寝かせる。
func _build_bottle(parent: Node3D, kind: String, screen: Vector2, lying = null) -> Node3D:
	var foot := _floor_point(screen, FLOOR_Y)
	var bottle := Node3D.new()
	parent.add_child(bottle)
	bottle.position = foot
	if kind == "water":
		var body := Color(0.72, 0.87, 0.98, 0.55)
		_cylinder(bottle, 0.28, 0.28, 0.0, 1.05, body, 0.08)
		_cylinder(bottle, 0.11, 0.28, 1.05, 0.25, body, 0.08)
		_cylinder(bottle, 0.11, 0.11, 1.3, 0.12, body, 0.08)
		_cylinder(bottle, 0.13, 0.13, 1.42, 0.13, Color(0.95, 0.96, 0.98), 0.6)
		_cylinder(bottle, 0.288, 0.288, 0.36, 0.38, Color(0.27, 0.55, 0.88), 0.7)
	else:
		var white := kind == "white"
		var glass := Color(0.76, 0.74, 0.36, 0.88) if white else Color(0.19, 0.02, 0.06)
		_cylinder(bottle, 0.34, 0.34, 0.0, 1.15, glass, 0.12)
		_cylinder(bottle, 0.11, 0.34, 1.15, 0.36, glass, 0.12)
		_cylinder(bottle, 0.11, 0.11, 1.51, 0.5, glass, 0.12)
		_cylinder(bottle, 0.13, 0.13, 1.82, 0.24, Color(0.86, 0.68, 0.28) if white else Color(0.45, 0.08, 0.12), 0.4)
		_cylinder(bottle, 0.348, 0.348, 0.28, 0.58, Color(0.97, 0.95, 0.9) if white else Color(0.94, 0.88, 0.8), 0.8)
	if lying == null:
		_floor_shadow(parent, foot + Vector3(0.05, 0.014, 0.0), Vector2(1.2, 1.0), 0.8)
	else:
		var radius := 0.28 if kind == "water" else 0.34
		var turn := Basis(Vector3.UP, deg_to_rad(lying))
		bottle.basis = turn * Basis(Vector3.BACK, -PI * 0.5)
		bottle.position = foot + turn * Vector3(-0.8, radius, 0.0)
		_floor_shadow(parent, foot + Vector3(0, 0.014, 0.0), Vector2(2.4, 1.0), 0.65)
	return bottle


func _build_character() -> void:
	_character_base = _floor_point(Vector2(CHARACTER_X, CHARACTER_BOTTOM), RUG_Y)
	add_child(_character)
	_character.setup(_world_length(CHARACTER_SCALE, _character_base))
	_character.position = _character_base
	_character.basis = camera.basis
	add_child(_shadow_root)
	_build_contact_shadow(_character.base_texture)


## 絵の下の輪郭に沿って、床に接地影を落とす
func _build_contact_shadow(texture: Texture2D) -> void:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	const COLUMNS := 56
	for i in COLUMNS:
		var x := int((i + 0.5) * image.get_width() / COLUMNS)
		for y in range(image.get_height() - 1, 0, -4):
			if image.get_pixel(x, y).a > 0.5:
				var screen := Vector2(CHARACTER_X, CHARACTER_BOTTOM) 						+ (Vector2(x, y) - RoomCharacter.ANCHOR) * CHARACTER_SCALE
				var foot := _floor_point(screen + Vector2(8.0, 12.0), RUG_Y)
				_floor_shadow(_shadow_root, foot + Vector3(0, 0.016, 0), Vector2(1.5, 1.3), 0.27)
				break


## 部屋全体の色味と周辺の落ち込み。盤と絵にまとめてかける。
func _build_grade() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 0.8, 0.6, 0.04), Color(0.4, 0.2, 0.35, 0.06),
			Color(0.1, 0.03, 0.12, 0.4)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.45, 0.42)
	texture.fill_to = Vector2(1.1, 0.9)
	var rect := TextureRect.new()
	rect.texture = texture
	rect.size = SCREEN
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	layer.add_child(rect)


## 画面の点が指す、高さ height の水平面上の座標
func _floor_point(screen: Vector2, height: float) -> Vector3:
	return Plane(Vector3.UP, height).intersects_ray(
			camera.project_ray_origin(screen), camera.project_ray_normal(screen))


## 画面上の長さ pixels が、位置 at の奥行きで何ワールド単位か
func _world_length(pixels: float, at: Vector3) -> float:
	var depth := (at - camera.position).dot(-camera.basis.z)
	return pixels * depth * 2.0 * tan(deg_to_rad(ROOM_FOV * 0.5)) / SCREEN.y


## カメラに正対する立て看板
func _billboard() -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.basis = camera.basis
	add_child(sprite)
	return sprite


func _floor_shadow(parent: Node3D, at: Vector3, extent: Vector2, strength: float) -> void:
	if _shadow_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		_shadow_texture = GradientTexture2D.new()
		_shadow_texture.gradient = gradient
		_shadow_texture.fill = GradientTexture2D.FILL_RADIAL
		_shadow_texture.fill_from = Vector2(0.5, 0.5)
		_shadow_texture.fill_to = Vector2(1.0, 0.5)
	var material := _flat(Color(0.16, 0.04, 0.12, strength))
	material.albedo_texture = _shadow_texture
	material.render_priority = -1
	var mesh := PlaneMesh.new()
	mesh.size = extent
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _shader(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _plane(extent: Vector2, at: Vector3, material: Material) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = extent
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)


func _cylinder(parent: Node3D, top: float, bottom: float, from: float, height: float,
		color: Color, roughness: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = Vector3(0, from + height * 0.5, 0)
	parent.add_child(node)
