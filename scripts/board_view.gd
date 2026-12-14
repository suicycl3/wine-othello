## 盤とグラスの3D表示。まわりの部屋は room_view.gd が足す。
extends Node3D

const Othello := preload("res://scripts/othello.gd")
const GlassPiece := preload("res://scripts/glass_piece.gd")

## 盤の一辺の長さ（マス数が変わっても同じ）
const BOARD_WIDTH := 6.4

var camera := Camera3D.new()
var size := 0
var cell := 0.8
## あなたのグラスを白ワインで出す
var swapped := false
var _coords := Node3D.new()
var _tiles := Node3D.new()
var _pieces := {}
var _markers := Node3D.new()
var _cursor := MeshInstance3D.new()


func _ready() -> void:
	add_child(camera)
	add_child(_markers)
	add_child(_tiles)
	add_child(_coords)
	_cursor.mesh = PlaneMesh.new()
	_cursor.material_override = _flat(Color(1.0, 0.85, 0.4, 0.35))
	_cursor.visible = false
	add_child(_cursor)


func set_size(value: int) -> void:
	if value == size:
		return
	size = value
	cell = BOARD_WIDTH / size
	(_cursor.mesh as PlaneMesh).size = Vector2(cell * 0.94, cell * 0.94)
	for child in _tiles.get_children():
		child.queue_free()
	for y in size:
		for x in size:
			var shade := Color(0.16, 0.30, 0.20) if (x + y) % 2 == 0 else Color(0.12, 0.24, 0.16)
			_box(Vector3(cell - 0.025, 0.04, cell - 0.025),
					cell_position(Vector2i(x, y)) + Vector3(0, -0.02, 0), shade, 0.9, _tiles)
	_label_coords()


## マスの呼び名。列は左から A、行は奥から 1。
static func cell_name(p: Vector2i) -> String:
	return "%s%d" % ["ABCDEFGH"[p.x], p.y + 1]


## プレイログと照らし合わせる目印を、盤の奥と左に書く（手前は画面の外になる）
func _label_coords() -> void:
	for child in _coords.get_children():
		child.queue_free()
	var edge := BOARD_WIDTH * 0.5 + 0.17
	for i in size:
		var along := cell_position(Vector2i(i, i))
		_coord("ABCDEFGH"[i], Vector3(along.x, 0.02, -edge))
		_coord(str(i + 1), Vector3(-edge, 0.02, along.z))


func _coord(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.rotation.x = -PI * 0.5
	label.font_size = 48
	label.pixel_size = 0.0065
	label.modulate = Color(1.0, 0.92, 0.7)
	label.outline_size = 14
	label.outline_modulate = Color(0.1, 0.03, 0.05)
	_coords.add_child(label)


func cell_position(p: Vector2i) -> Vector3:
	var half := (size - 1) * 0.5
	return Vector3((p.x - half) * cell, 0.0, (p.y - half) * cell)


## 画面座標を盤のマスに変換する。盤外なら (-1, -1)。
func cell_at(screen_pos: Vector2) -> Vector2i:
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(
			camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	if hit == null:
		return Vector2i(-1, -1)
	var p := Vector2i(floori(hit.x / cell + size * 0.5), floori(hit.z / cell + size * 0.5))
	return p if _inside(p) else Vector2i(-1, -1)


func set_cursor(p: Vector2i) -> void:
	_cursor.visible = _inside(p)
	if _cursor.visible:
		_cursor.position = cell_position(p) + Vector3(0, 0.012, 0)


## targets は注ぎ替えの対象（マス全体を赤く光らせる）
func set_markers(cells: Array, targets: Array = []) -> void:
	for child in _markers.get_children():
		child.queue_free()
	for p in targets:
		var plane := PlaneMesh.new()
		plane.size = Vector2(cell * 0.94, cell * 0.94)
		var highlight := MeshInstance3D.new()
		highlight.mesh = plane
		highlight.material_override = _flat(Color(1.0, 0.25, 0.45, 0.55))
		highlight.position = cell_position(p) + Vector3(0, 0.008, 0)
		_markers.add_child(highlight)
	for p in cells:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.11
		disc.bottom_radius = 0.11
		disc.height = 0.01
		var node := MeshInstance3D.new()
		node.mesh = disc
		node.material_override = _flat(Color(1.0, 0.8, 0.35, 0.6))
		node.position = cell_position(p) + Vector3(0, 0.01, 0)
		_markers.add_child(node)


func sync_board(board) -> void:
	for piece in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	set_size(board.size)
	for y in size:
		for x in size:
			var p := Vector2i(x, y)
			if board.get_cell(p) != Othello.EMPTY:
				_add_piece(p, board.get_cell(p))


## 着手の演出。終わるまでの秒数を返す。
func animate_move(p: Vector2i, color: int, flipped: Array) -> float:
	_add_piece(p, color).drop_in()
	var delay := 0.3
	for q in flipped:
		var distance := maxi(absi(q.x - p.x), absi(q.y - p.y))
		var d := 0.2 + distance * 0.12
		_pieces[q].flip_to(color, d)
		delay = maxf(delay, d + 0.4)
	return delay


## 注ぎ替えの演出。終わるまでの秒数を返す。
func animate_pour(p: Vector2i, color: int) -> float:
	_pieces[p].flip_to(color, 0.1)
	return 0.6


func _inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < size and p.y >= 0 and p.y < size


func _add_piece(p: Vector2i, color: int) -> GlassPiece:
	var piece := GlassPiece.new()
	piece.position = cell_position(p)
	piece.scale = Vector3.ONE * minf(cell / 0.8, 1.15)
	piece.swapped = swapped
	piece.set_color(color)
	add_child(piece)
	_pieces[p] = piece
	return piece


func _box(extent: Vector3, pos: Vector3, color: Color, roughness: float, parent: Node3D = self) -> void:
	var mesh := BoxMesh.new()
	mesh.size = extent
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = pos
	parent.add_child(node)


func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m
