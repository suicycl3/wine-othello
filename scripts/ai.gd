## 対戦相手の思考。酔うほど適当な手を打つ。
extends RefCounted

const Othello := preload("res://scripts/othello.gd")

## 端からの距離の組 (小, 大) ごとのマスの価値
const WEIGHTS := {
	Vector2i(0, 0): 100, Vector2i(0, 1): -20, Vector2i(0, 2): 10, Vector2i(0, 3): 5,
	Vector2i(1, 1): -40, Vector2i(1, 2): -2, Vector2i(1, 3): -2,
	Vector2i(2, 2): 5, Vector2i(2, 3): 1, Vector2i(3, 3): 0,
}
const DEPTH := 3
## 泥酔(1.0)のときにでたらめな手を打つ確率
const MAX_BLUNDER := 0.75
## 技を使えるときに、次の手番での使用を予告する確率
const SKILL_CHANCE := 0.6
## 底なしと注ぎ替えは、代償を払ったあとの酔いがこれを超えるなら使わない
const SKILL_CAUTION := 90.0


## clumsy は酔いと関係なく適当な手を打つ確率（弱い相手）
static func choose(m, color: int, toast := false, depth := DEPTH, clumsy := 0.0,
		drunk_blunder := MAX_BLUNDER) -> Vector2i:
	var moves: Array[Vector2i] = m.board.legal_moves(color)
	if moves.is_empty():
		return Vector2i(-1, -1)
	if toast:
		var paying := _paying_moves(m, color)
		if not paying.is_empty():
			moves = paying
	if randf() < maxf(clumsy, m.drunk[color] / m.DRUNK_MAX * drunk_blunder):
		return moves.pick_random()
	# 酔いつぶせる手があれば打つ
	var enemy := Othello.opponent_of(color)
	for p in moves:
		if m.drunk[enemy] + m.intake(enemy, m.board.flips_for(p, color).size() * (2 if toast else 1)) >= m.DRUNK_MAX:
			return p
	return _best(m.board, color, depth, moves).move


## 次の手番で使う技を決める。使わないなら空文字。
static func plan_skill(m, color: int) -> String:
	var options: Array[String] = []
	for id in m.owned[color]:
		if m.drunk[color] >= m.SKILLS[id].unlock and m.wait_of(color, id) == 0 and wants(m, color, id):
			options.append(id)
	if options.is_empty() or randf() >= SKILL_CHANCE:
		return ""
	return options.pick_random()


## いまの盤面で、その技を使う価値があるか
static func wants(m, color: int, id: String) -> bool:
	if id == "toast":
		return not _paying_moves(m, color).is_empty()
	return m.drunk[color] + m.cost(color, id) <= SKILL_CAUTION


## 乾杯して得になる手。相手の増える酔いが代償を上回るか、酔いつぶせる。
static func _paying_moves(m, color: int) -> Array[Vector2i]:
	var enemy := Othello.opponent_of(color)
	var result: Array[Vector2i] = []
	for p in m.board.legal_moves(color):
		var glasses: int = m.board.flips_for(p, color).size()
		if m.intake(enemy, glasses) > m.cost(color, "toast") 				or m.drunk[enemy] + m.intake(enemy, glasses * 2) >= m.DRUNK_MAX:
			result.append(p)
	return result


static func choose_pour(m, color: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_score := -1000000
	for p in m.pour_targets(color):
		var next = m.board.copy()
		next.set_cell(p, color)
		var score: int = _best(next, color, 2).score
		if score > best_score:
			best_score = score
			best = p
	return best


static func _best(board, color: int, depth: int, candidates: Array[Vector2i] = []) -> Dictionary:
	var moves: Array[Vector2i] = candidates.duplicate() if not candidates.is_empty() else board.legal_moves(color)
	moves.shuffle()
	var best := moves[0]
	var best_score := -1000000
	for p in moves:
		var next = board.copy()
		next.play(p, color)
		var score := -_search(next, Othello.opponent_of(color), depth - 1, -1000000, -best_score)
		if score > best_score:
			best_score = score
			best = p
	return {"move": best, "score": best_score}


static func _search(board, color: int, depth: int, alpha: int, beta: int) -> int:
	if depth <= 0:
		return _evaluate(board, color)
	var moves: Array[Vector2i] = board.legal_moves(color)
	if moves.is_empty():
		var enemy := Othello.opponent_of(color)
		if board.legal_moves(enemy).is_empty():
			return (board.count(color) - board.count(enemy)) * 1000
		return -_search(board, enemy, depth - 1, -beta, -alpha)
	for p in moves:
		var next = board.copy()
		next.play(p, color)
		var score := -_search(next, Othello.opponent_of(color), depth - 1, -beta, -alpha)
		if score >= beta:
			return score
		alpha = maxi(alpha, score)
	return alpha


static func _evaluate(board, color: int) -> int:
	var enemy := Othello.opponent_of(color)
	var score := 0
	var last: int = board.size - 1
	for i in board.cells.size():
		var cell: int = board.cells[i]
		if cell == Othello.EMPTY:
			continue
		var a := mini(i % board.size, last - i % board.size)
		var b := mini(i / board.size, last - i / board.size)
		var weight: int = WEIGHTS[Vector2i(mini(a, b), maxi(a, b))]
		score += weight if cell == color else -weight
	score += (board.legal_moves(color).size() - board.legal_moves(enemy).size()) * 8
	return score
