## オセロの盤面ロジック（描画に依存しない）
extends RefCounted

const EMPTY := 0
const RED := 1
const WHITE := 2
const DIRS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

var size := 8
var cells := PackedByteArray()


func _init(board_size := 8) -> void:
	size = board_size
	reset()


func reset() -> void:
	cells.resize(size * size)
	cells.fill(EMPTY)
	var a := size / 2 - 1
	var b := size / 2
	set_cell(Vector2i(a, a), WHITE)
	set_cell(Vector2i(b, b), WHITE)
	set_cell(Vector2i(b, a), RED)
	set_cell(Vector2i(a, b), RED)


func copy():
	var other = get_script().new(size)
	other.cells = cells.duplicate()
	return other


static func opponent_of(color: int) -> int:
	return WHITE if color == RED else RED


func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < size and p.y >= 0 and p.y < size


func is_corner(p: Vector2i) -> bool:
	return (p.x == 0 or p.x == size - 1) and (p.y == 0 or p.y == size - 1)


func get_cell(p: Vector2i) -> int:
	return cells[p.y * size + p.x]


func set_cell(p: Vector2i, color: int) -> void:
	cells[p.y * size + p.x] = color


## p に color を置いたときに裏返る位置の一覧。置けなければ空。
func flips_for(p: Vector2i, color: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not inside(p) or get_cell(p) != EMPTY:
		return result
	var enemy := opponent_of(color)
	for d in DIRS:
		var line: Array[Vector2i] = []
		var q := p + d
		while inside(q) and get_cell(q) == enemy:
			line.append(q)
			q += d
		if not line.is_empty() and inside(q) and get_cell(q) == color:
			result.append_array(line)
	return result


func legal_moves(color: int) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	for y in size:
		for x in size:
			var p := Vector2i(x, y)
			if not flips_for(p, color).is_empty():
				moves.append(p)
	return moves


## 着手して裏返った位置を返す。不正な手なら何もせず空を返す。
func play(p: Vector2i, color: int) -> Array[Vector2i]:
	var flipped := flips_for(p, color)
	if flipped.is_empty():
		return flipped
	set_cell(p, color)
	for q in flipped:
		set_cell(q, color)
	return flipped


func count(color: int) -> int:
	return cells.count(color)


func is_over() -> bool:
	return legal_moves(RED).is_empty() and legal_moves(WHITE).is_empty()
