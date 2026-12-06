## AIにプレイヤー役をさせてランを繰り返し、どこまで進むかを測る（強化はランダム）
## godot --headless --path . -s tests/simulate_run.gd -- <ラン数> <持ち越し割合> <プレイヤーの打ち間違い 0〜0.75> <プレイヤーが技を使う 1/0> <酔度>
extends SceneTree

const Match := preload("res://scripts/match.gd")
const Run := preload("res://scripts/run.gd")
const AI := preload("res://scripts/ai.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 30
	var carry := float(args[1]) if args.size() > 1 else Run.CARRY
	var blunder := float(args[2]) if args.size() > 2 else 0.2
	seed(99)
	var reached := [0, 0, 0, 0, 0, 0]
	var skills := (int(args[3]) if args.size() > 3 else 1) == 1
	var level := int(args[4]) if args.size() > 4 else 0
	var clears := 0
	var losses := {}
	for i in runs:
		var run := Run.new()
		run.level = level
		while true:
			reached[run.index] += 1
			var m := run.create_match()
			play(run, m, blunder, skills)
			var before: float = m.drunk[Match.RED]
			var result := run.finish_match(m)
			if result == "lost":
				var reason: String = m.outcome().reason
				losses[reason] = losses.get(reason, 0) + 1
				break
			if result == "clear":
				clears += 1
				break
			if result == "won":
				run.drunk = before * (carry if level < 2 else Run.HARD_CARRY)
				run.apply_reward(run.reward_options().pick_random())
	print("酔度%d" % level)
	print("ラン %d回 持ち越し%.2f 打ち間違い%.2f 技%s  各戦に到達 %s  クリア %d  負け方 %s" % [
			runs, carry, blunder, skills, reached, clears, losses])
	quit()


static func play(run, m, blunder: float, skills: bool) -> void:
	var clumsy: float = run.ai_clumsy()
	var plan := {Match.RED: "", Match.WHITE: ""}
	var color: int = run.first_player()
	while not m.is_over():
		if not m.board.legal_moves(color).is_empty():
			if color == Match.RED and run.cheese > 0 and m.guard[color] == 0 and m.drunk[color] >= 60.0:
				run.cheese -= 1
				m.guard[color] = Run.CHEESE_TIMES
			var id: String = plan[color]
			plan[color] = ""
			if id != "" and not (m.can_use(color, id) and AI.wants(m, color, id)):
				id = ""
			if id == "pour":
				m.pour(AI.choose_pour(m, color), color)
			elif id == "bottomless":
				m.pay(color, id)
			for i in (2 if id == "bottomless" else 1):
				if m.is_over() or m.board.legal_moves(color).is_empty():
					break
				var toast := id == "toast"
				var red := color == Match.RED
				# 相手は酔度に応じた深さ。プレイヤー役は6×6が3、8×8が2
				var depth: int = (3 if m.board.size == 6 else 2) if red else run.ai_depth()
				var move: Vector2i = AI.choose(m, color, toast, depth,
						blunder if red else clumsy, 0.0 if red else AI.MAX_BLUNDER)
				m.move(move, color, toast)
			plan[color] = AI.plan_skill(m, color) if skills or color == Match.WHITE else ""
		color = 3 - color
