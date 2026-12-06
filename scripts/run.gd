## ローグライトの1回の挑戦。対戦の順番、持ち越す酔い、強化。
extends RefCounted

const Match := preload("res://scripts/match.gd")
const AI := preload("res://scripts/ai.gd")

## 相手はロゼひとり。勝負が進むほど本気になる（skills は使う技、clumsy は適当な手を打つ確率）
const STAGES: Array[Dictionary] = [
	{"size": 6, "skills": [], "clumsy": 0.35},
	{"size": 6, "skills": ["toast"], "clumsy": 0.25},
	{"size": 8, "skills": ["toast", "bottomless"], "clumsy": 0.15},
	{"size": 6, "skills": ["toast", "bottomless"], "clumsy": 0.15},
	{"size": 6, "skills": ["toast", "pour"], "clumsy": 0.08},
	{"size": 8, "skills": ["toast", "bottomless", "pour"], "clumsy": 0.0},
]
## 勝ったあと次の対局に残る酔いの割合
const CARRY := 0.25
const OFFERS := 3
const WATER := 30.0
const CHEESE_TIMES := 3
## 体質1段階ごとに減る、飲まされる量の割合
const LIVER_STEP := 0.1
const LIVER_MAX := 3
## 技を軽くする強化と、軽くなったあとの代償
const LIGHT := {"toast": 1.0, "bottomless": 9.0, "pour": 7.0}

## 難易度（酔度）。0 がふつうの遊び方で、1 以上はもっと遊びたい人向け。上の段階の条件は下の条件も含む。
const MAX_LEVEL := 5
const LEVEL_TEXT: Array[String] = [
	"基本のルール",
	"相手の読みが深くなり、打ち間違いが半分になる",
	"勝利後に残る酔いが4分の1 → 4割",
	"相手の技が1つ増える",
	"強化が3択 → 2択",
	"いちばん強いお酒: あなたの飲まされる量が2割増し",
]
const HARD_CARRY := 0.4
const HARD_INTAKE := 1.2

var level := 0
var index := 0
var drunk := 0.0
var skills: Array = ["toast"]
var costs := {}
var liver := 0
var cheese := 0
## リザルト用の記録: 勝負ごとの結果、選んだご褒美、食べたチーズ
var history: Array = []
var rewards: Array = []
var cheese_eaten := 0


func stage() -> Dictionary:
	return STAGES[index]


func ai_depth() -> int:
	return AI.DEPTH + (1 if level >= 1 else 0)


func ai_clumsy() -> float:
	var clumsy: float = stage().clumsy
	return clumsy * 0.5 if level >= 1 else clumsy


func carry() -> float:
	return HARD_CARRY if level >= 2 else CARRY


func opponent_skills() -> Array:
	var result: Array = stage().skills.duplicate()
	if level >= 3:
		for id in Match.SKILLS:
			if not id in result:
				result.append(id)
				break
	return result


func offer_count() -> int:
	return OFFERS - 1 if level >= 4 else OFFERS


## 保存用
func to_dict() -> Dictionary:
	return {"level": level, "index": index, "drunk": drunk, "skills": skills.duplicate(),
			"costs": costs.duplicate(), "liver": liver, "cheese": cheese,
			"history": history.duplicate(true), "rewards": rewards.duplicate(), "cheese_eaten": cheese_eaten}


static func from_dict(data: Dictionary):
	var run = load("res://scripts/run.gd").new()
	run.level = data.level
	run.index = data.index
	run.drunk = data.drunk
	run.skills = data.skills.duplicate()
	run.costs = data.costs.duplicate()
	run.liver = data.liver
	run.cheese = data.cheese
	run.history = data.get("history", []).duplicate(true)
	run.rewards = data.get("rewards", []).duplicate()
	run.cheese_eaten = data.get("cheese_eaten", 0)
	return run


## 先手は対局ごとに交代する
func first_player() -> int:
	return Match.RED if index % 2 == 0 else Match.WHITE


func create_match() -> Match:
	var m := Match.new(stage().size)
	m.drunk[Match.RED] = drunk
	m.owned[Match.RED] = skills.duplicate()
	m.owned[Match.WHITE] = opponent_skills()
	m.costs[Match.RED] = costs.duplicate()
	m.resist[Match.RED] = (1.0 - liver * LIVER_STEP) * (HARD_INTAKE if level >= 5 else 1.0)
	return m


## 終局を反映する。"won" / "clear" / "lost" / "draw" を返す。
func finish_match(m: Match) -> String:
	var result: Dictionary = m.outcome()
	var winner: int = result.winner
	history.append({"index": index, "size": m.board.size, "winner": winner, "reason": result.reason,
			"count": [m.board.count(Match.RED), m.board.count(Match.WHITE)],
			"drunk": [m.drunk[Match.RED], m.drunk[Match.WHITE]],
			"drank": [m.drank[Match.RED], m.drank[Match.WHITE]],
			"skills": m.skill_count[Match.RED]})
	if winner == Match.WHITE:
		return "lost"
	if winner == 0:
		return "draw"
	if index == STAGES.size() - 1:
		return "clear"
	drunk = m.drunk[Match.RED] * carry()
	index += 1
	return "won"


## いま選べる強化から offer_count() 個
func reward_options() -> Array:
	var pool := []
	for id in ["bottomless", "pour"]:
		if not id in skills:
			pool.append("learn:" + id)
	for id in skills:
		if not costs.has(id):
			pool.append("light:" + id)
	if liver < LIVER_MAX:
		pool.append("liver")
	pool.append("cheese")
	if drunk > 0.0:
		pool.append("water")
	pool.shuffle()
	return pool.slice(0, offer_count())


func describe(id: String) -> Dictionary:
	var parts := id.split(":")
	match parts[0]:
		"learn":
			var skill: Dictionary = Match.SKILLS[parts[1]]
			return {"name": tr("技を覚える: %s") % tr(skill.name),
					"text": tr("%s（%d%%で解禁、酔い+%d%%）") % [tr(skill.text), skill.unlock, skill.cost]}
		"light":
			var skill: Dictionary = Match.SKILLS[parts[1]]
			return {"name": tr("技を磨く: %s") % tr(skill.name),
					"text": tr("使うときの酔いが +%d%% → +%d%%") % [skill.cost, LIGHT[parts[1]]]}
		"liver":
			return {"name": tr("強い肝臓（%d/%d）") % [liver + 1, LIVER_MAX],
					"text": tr("飲まされる量が%d%%減る（永続）") % roundi(LIVER_STEP * 100)}
		"cheese":
			return {"name": tr("おつまみ: チーズ"),
					"text": tr("食べると、次の%d回は飲まされる量が半分（使い切り）") % CHEESE_TIMES}
		_:
			return {"name": tr("水"), "text": tr("いますぐ酔いを%d%%下げる（現在 %d%%）") % [WATER, drunk]}


## 結果画面に出す強化の名前。保存してあるのは強化の id（昔の保存は名前のまま）。
static func reward_label(entry: String) -> String:
	var parts := entry.split(":")
	match parts[0]:
		"learn":
			return TranslationServer.translate("技を覚える: %s") % TranslationServer.translate(Match.SKILLS[parts[1]].name)
		"light":
			return TranslationServer.translate("技を磨く: %s") % TranslationServer.translate(Match.SKILLS[parts[1]].name)
		"liver":
			return TranslationServer.translate("強い肝臓")
		"cheese":
			return TranslationServer.translate("おつまみ: チーズ")
		"water":
			return TranslationServer.translate("水")
	return TranslationServer.translate(entry)


func apply_reward(id: String) -> void:
	var parts := id.split(":")
	rewards.append(id)
	match parts[0]:
		"learn":
			skills.append(parts[1])
		"light":
			costs[parts[1]] = LIGHT[parts[1]]
		"liver":
			liver += 1
		"cheese":
			cheese += 1
		"water":
			drunk = maxf(drunk - WATER, 0.0)
