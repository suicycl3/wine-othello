## 1局ぶんのルール（盤・酔い・技・勝敗）。描画に依存しない。
extends RefCounted

const Othello := preload("res://scripts/othello.gd")

const RED := Othello.RED
const WHITE := Othello.WHITE

# --- 調整用の数値 ---
## 酔いの上限。ここに達すると酔いつぶれて負け。
const DRUNK_MAX := 100.0
## 裏返されたグラス1杯ごとの酔い（盤の大きさごと）
const PER_GLASS := {6: 2.0, 8: 0.82}
const TIPSY_AT := 35.0
const DRUNK_AT := 65.0
## プレイヤーの酔いがこれ以上だと、置ける場所のヒントが見えなくなる
const HINT_LOST_AT := 80.0

const SKILLS := {
	"toast": {"name": "乾杯", "unlock": 30.0, "cost": 3.0, "ct": 3, "text": "この手で相手が飲む量が2倍"},
	"bottomless": {"name": "底なし", "unlock": 50.0, "cost": 15.0, "ct": 4, "text": "2回続けて打つ"},
	"pour": {"name": "注ぎ替え", "unlock": 70.0, "cost": 12.0, "ct": 4, "text": "角以外の相手のグラス1つを自分の色に"},
}

var board
var per_glass: float
var drunk := {RED: 0.0, WHITE: 0.0}
## それぞれが使える技
var owned := {RED: SKILLS.keys(), WHITE: SKILLS.keys()}
## 技の代償の上書き（強化で軽くなる）
var costs := {RED: {}, WHITE: {}}
## 飲まされる量の倍率（体質）
var resist := {RED: 1.0, WHITE: 1.0}
## 残り何回、飲まされる量が半分になるか（おつまみ）
var guard := {RED: 0, WHITE: 0}
## 記録: 飲まされた杯数と、技を使った回数
var drank := {RED: 0, WHITE: 0}
var skill_count := {RED: 0, WHITE: 0}
## プレイヤーのヒントが消える酔い
var hint_lost_at := HINT_LOST_AT
## 技を使ったあと、あと何回自分の手番を終えれば使えるか（CT）
var cooldown := {RED: {}, WHITE: {}}
## 終わった手番の数
var turns := 0
## プレイログ（古い順）。kind は "skill" / "move" / "pour" / "pass" / "cheese"。
var history: Array = []


func _init(size := 8, per := 0.0) -> void:
	board = Othello.new(size)
	per_glass = per if per > 0.0 else PER_GLASS[size]


## 技が解禁されていて、CT が明けていて、代償を払っても酔いつぶれず、使い道があるか
func can_use(color: int, id: String) -> bool:
	var skill: Dictionary = SKILLS[id]
	if not id in owned[color] or drunk[color] < skill.unlock or drunk[color] + cost(color, id) >= DRUNK_MAX:
		return false
	if wait_of(color, id) > 0:
		return false
	if id == "pour":
		return not pour_targets(color).is_empty()
	return not board.legal_moves(color).is_empty()


func cost(color: int, id: String) -> float:
	return costs[color].get(id, SKILLS[id].cost)


func pay(color: int, id: String) -> void:
	drunk[color] += cost(color, id)
	skill_count[color] += 1
	# この手番の終わりに1減るので、1つ多く入れる
	cooldown[color][id] = SKILLS[id].ct + 1
	note("skill", color, {"id": id, "cost": cost(color, id)})


## 技が使えるようになるまでの、自分の手番の数
func wait_of(color: int, id: String) -> int:
	return cooldown[color].get(id, 0)


## color の手番が終わった（パスも含む）
func end_turn(color: int) -> void:
	for id in cooldown[color]:
		cooldown[color][id] = maxi(cooldown[color][id] - 1, 0)
	turns += 1


## プレイログに1件足す
func note(kind: String, color: int, data := {}) -> void:
	var entry := {"kind": kind, "color": color, "turn": turns + 1}
	entry.merge(data)
	history.append(entry)


## color が glasses 杯飲まされたときに増える酔い
func intake(color: int, glasses: int) -> float:
	return glasses * per_glass * resist[color] * (0.5 if guard[color] > 0 else 1.0)


## 着手する。裏返った位置を返す。不正な手なら何も起きない。
func move(p: Vector2i, color: int, toast := false) -> Array[Vector2i]:
	var flipped: Array[Vector2i] = board.play(p, color)
	if flipped.is_empty():
		return flipped
	if toast:
		pay(color, "toast")
	var glasses := flipped.size() * (2 if toast else 1)
	var gain := _drink(Othello.opponent_of(color), glasses)
	note("move", color, {"pos": p, "flipped": flipped.size(), "glasses": glasses, "gain": gain})
	return flipped


## 注ぎ替えできる位置。角は除き、変えたあとに着手できる場所が残るものに限る。
func pour_targets(color: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var enemy := Othello.opponent_of(color)
	for y in board.size:
		for x in board.size:
			var p := Vector2i(x, y)
			if board.get_cell(p) != enemy or board.is_corner(p):
				continue
			var next = board.copy()
			next.set_cell(p, color)
			if not next.legal_moves(color).is_empty():
				result.append(p)
	return result


func pour(p: Vector2i, color: int) -> bool:
	if not p in pour_targets(color):
		return false
	pay(color, "pour")
	board.set_cell(p, color)
	note("pour", color, {"pos": p, "gain": _drink(Othello.opponent_of(color), 1)})
	return true


## 酔いつぶれた側の色。いなければ 0。
func knocked_out() -> int:
	for color in [RED, WHITE]:
		if drunk[color] >= DRUNK_MAX:
			return color
	return 0


func is_over() -> bool:
	return knocked_out() != 0 or board.is_over()


## winner は勝った色（引き分けは 0）。reason は knockout / count / sober / draw。
func outcome() -> Dictionary:
	var out := knocked_out()
	if out != 0:
		return {"winner": Othello.opponent_of(out), "reason": "knockout"}
	var diff: int = board.count(RED) - board.count(WHITE)
	if diff != 0:
		return {"winner": RED if diff > 0 else WHITE, "reason": "count"}
	if not is_equal_approx(drunk[RED], drunk[WHITE]):
		return {"winner": RED if drunk[RED] < drunk[WHITE] else WHITE, "reason": "sober"}
	return {"winner": 0, "reason": "draw"}


## 保存用
func to_dict() -> Dictionary:
	return {"size": board.size, "cells": board.cells.duplicate(), "drunk": drunk.duplicate(),
			"owned": owned.duplicate(true), "costs": costs.duplicate(true), "resist": resist.duplicate(),
			"guard": guard.duplicate(), "hint_lost_at": hint_lost_at,
			"drank": drank.duplicate(), "skill_count": skill_count.duplicate(),
			"cooldown": cooldown.duplicate(true), "turns": turns, "history": history.duplicate(true)}


static func from_dict(data: Dictionary):
	var m = load("res://scripts/match.gd").new(data.size)
	m.board.cells = data.cells.duplicate()
	m.drunk = data.drunk.duplicate()
	m.owned = data.owned.duplicate(true)
	m.costs = data.costs.duplicate(true)
	m.resist = data.resist.duplicate()
	m.guard = data.guard.duplicate()
	m.hint_lost_at = data.hint_lost_at
	m.drank = data.get("drank", m.drank).duplicate()
	m.skill_count = data.get("skill_count", m.skill_count).duplicate()
	m.cooldown = data.get("cooldown", m.cooldown).duplicate(true)
	m.turns = data.get("turns", 0)
	m.history = data.get("history", []).duplicate(true)
	return m


## 増えた酔いを返す
func _drink(color: int, glasses: int) -> float:
	var before: float = drunk[color]
	drank[color] += glasses
	drunk[color] = minf(drunk[color] + intake(color, glasses), DRUNK_MAX)
	if guard[color] > 0:
		guard[color] -= 1
	return drunk[color] - before
