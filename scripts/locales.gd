## 対応言語と、いま使う言語の切り替え。
## ゲームの文字はコードに日本語（原文）で書いてあり、他の言語は locale/<コード>.po の
## msgid（原文）→ msgstr（訳）で出す。訳がない文字は原文のまま出る。
## 言語を足すには、locale/<コード>.po を作り、project.godot の
## internationalization/locale/translations に足し、LIST に1行足す。
extends RefCounted

## 原文の言語。訳は要らない。
const SOURCE := "ja"
## 設定の言語ボタンに並べる。name はその言語での名前（訳さない）。
const LIST: Array[Dictionary] = [
	{"code": "ja", "name": "日本語"},
	{"code": "en", "name": "English"},
]

## false にすると、保存がなくても実行環境の言語を見ずに原文（日本語）で出す（テスト用）
static var auto_detect := true


static func codes() -> Array:
	return LIST.map(func(entry): return entry.code)


## 保存された言語がないときの言語。実行環境の言語が対応していればそれ、なければ英語。
static func detect() -> String:
	if not auto_detect:
		return SOURCE
	var code := OS.get_locale_language()
	return code if code in codes() else "en"


## 言語を切り替える。対応していない言語は原文にする。
static func apply(code: String) -> void:
	TranslationServer.set_locale(code if code in codes() else SOURCE)


## 折り返し方。日本語は語の区切りがないのでどこでも折り返し、ほかの言語は単語の区切りで折り返す。
static func wrap_mode() -> int:
	return TextServer.AUTOWRAP_ARBITRARY if TranslationServer.get_locale().begins_with("ja") \
			else TextServer.AUTOWRAP_WORD_SMART
