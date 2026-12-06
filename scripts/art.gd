## 後から置く画像を探して読む。エディタで取り込む前のファイルも読める。
extends RefCounted

const EXTENSIONS: Array[String] = ["png", "webp", "jpg"]


## base は拡張子なしのパス。なければ null。
static func find(base: String) -> Texture2D:
	for ext in EXTENSIONS:
		var path := base + "." + ext
		if ResourceLoader.exists(path):
			return load(path)
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image != null:
				return ImageTexture.create_from_image(image)
	return null
