## ゲーム内のクレジット。第三者の素材を使うときに足す（タイトルの「クレジット」に出る）。
## 空のあいだは、タイトルにボタンを出さない。
## 1件は {"name": 名称, "url": リンク}。
extends RefCounted

const ENTRIES: Array[Dictionary] = []


## 表示する文面。名称とリンクだけを並べる。
static func text() -> String:
	var blocks: PackedStringArray = []
	for entry in ENTRIES:
		blocks.append("%s\n%s" % [TranslationServer.translate(entry.name), entry.url])
	return TranslationServer.translate("クレジット") + "\n\n" + "\n\n".join(blocks)
