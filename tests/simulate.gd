## AI同士で対局して、酔いつぶれ決着の比率を測る
## 速度のためAIの読みは深さ2にしている。
## godot --headless --path . -s tests/simulate.gd -- <局数> <盤> <1杯の酔い>...
extends SceneTree

const Match := preload("res://scripts/match.gd")
const AI := preload("res://scripts/ai.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 60
	var size := int(args[1]) if args.size() > 1 else 6
	var values: Array = args.slice(2) if args.size() > 2 else [str(Match.PER_GLASS[size])]
	for value in values:
		seed(1234)
		var knockouts := 0
		var used := {"toast": 0, "bottomless": 0, "pour": 0}
		var first_wins := 0
		for g in games:
			var first := Match.RED if g % 2 == 0 else Match.WHITE
			var m = play(size, float(value), first, used)
			if m.knocked_out() != 0:
				knockouts += 1
			if m.outcome().winner == first:
				first_wins += 1
		print("%dx%d 1杯=%s  酔いつぶれ %d/%d (%.0f%%)  先手勝ち %d  技 %s" % [
				size, size, value, knockouts, games, 100.0 * knockouts / games, first_wins, used])
	quit()


static func play(size: int, per: float, first: int, used: Dictionary):
	var m = Match.new(size, per)
	var plan := {Match.RED: "", Match.WHITE: ""}
	var color := first
	while not m.is_over():
		if not m.board.legal_moves(color).is_empty():
			var id: String = plan[color]
			plan[color] = ""
			if id != "" and not (m.can_use(color, id) and AI.wants(m, color, id)):
				id = ""
			if id != "":
				used[id] += 1
			if id == "pour":
				m.pour(AI.choose_pour(m, color), color)
			elif id == "bottomless":
				m.pay(color, id)
			for i in (2 if id == "bottomless" else 1):
				if m.is_over() or m.board.legal_moves(color).is_empty():
					break
				m.move(AI.choose(m, color, id == "toast", 2), color, id == "toast")
			m.end_turn(color)
			plan[color] = AI.plan_skill(m, color)
		color = 3 - color
	return m
