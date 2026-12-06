// 一枚絵を切らずに、部位ごとの重みで曲げて動かす。座標は元絵の画素（左上が原点、下が +y）。
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D base_texture : source_color, filter_linear, repeat_disable;
uniform sampler2D faces_texture : source_color, filter_linear, repeat_disable; // 表情ごとの顔を横に並べた絵
uniform sampler2D weight_a : filter_linear, repeat_disable; // 手前の脚 / 奥の脚 / 左耳
uniform sampler2D weight_b : filter_linear, repeat_disable; // 右耳 / 左のおさげ / 右のおさげ
uniform sampler2D weight_c : filter_linear, repeat_disable; // 左の毛先 / 右の毛先
uniform vec2 image_size;
uniform vec4 face_rect; // 顔の差分の位置と大きさ
uniform float face_count;
uniform float face_from;
uniform float face_to;
uniform float face_mix;
uniform vec3 angle_a;  // 以下の角度はラジアン。画面上の時計回りが +
uniform vec3 angle_b;
uniform vec2 angle_c;
uniform float breath;  // 上半身の上下（画素）
uniform float blink;   // 0 開き 〜 1 閉じ
uniform float blush;
uniform vec4 tint : source_color;

// 重みは移動前の位置で決まるので、数回繰り返して元の位置を求める
vec2 unbend(vec2 p, sampler2D weight, int channel, vec2 pivot, float angle) {
	if (abs(angle) < 0.0001) {
		return p;
	}
	vec2 source = p;
	for (int i = 0; i < 5; i++) {
		float a = -angle * textureLod(weight, source / image_size, 0.0)[channel];
		vec2 d = p - pivot;
		source = pivot + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	}
	return source;
}

vec4 face(vec2 uv, float frame) {
	return textureLod(faces_texture, vec2((frame + uv.x) / face_count, uv.y), 0.0);
}

vec4 blush_at(vec4 color, vec2 p, vec2 center, vec2 radius) {
	float d = length((p - center) / radius);
	float amount = blush * (1.0 - smoothstep(0.3, 1.0, d));
	color.rgb = mix(color.rgb, color.rgb * vec3(1.0, 0.5, 0.56), amount);
	return color;
}

void fragment() {
	vec2 p = UV * image_size;
	p.y += breath * (1.0 - smoothstep(420.0, 790.0, p.y)) * (1.0 - smoothstep(800.0, 960.0, p.x));
	p = unbend(p, weight_a, 0, vec2(1112.0, 588.0), angle_a.x);
	p = unbend(p, weight_a, 1, vec2(766.0, 478.0), angle_a.y);
	p = unbend(p, weight_a, 2, vec2(262.0, 232.0), angle_a.z);
	p = unbend(p, weight_b, 0, vec2(548.0, 190.0), angle_b.x);
	p = unbend(p, weight_b, 1, vec2(235.0, 245.0), angle_b.y);
	p = unbend(p, weight_b, 2, vec2(600.0, 235.0), angle_b.z);
	p = unbend(p, weight_c, 0, vec2(230.0, 520.0), angle_c.x);
	p = unbend(p, weight_c, 1, vec2(800.0, 690.0), angle_c.y);
	vec4 color = textureLod(base_texture, p / image_size, 0.0);
	vec2 face_uv = (p - face_rect.xy) / face_rect.zw;
	if (all(greaterThan(face_uv, vec2(0.0))) && all(lessThan(face_uv, vec2(1.0)))) {
		color = mix(face(face_uv, face_from), face(face_uv, face_to), face_mix);
		// まばたきは閉じ目の絵の目の周りだけを重ねる（1 が閉じ目のコマ）
		vec2 inside = smoothstep(vec2(450.0, 295.0), vec2(462.0, 307.0), p)
				* (1.0 - smoothstep(vec2(568.0, 378.0), vec2(580.0, 390.0), p));
		color = mix(color, face(face_uv, 1.0), smoothstep(0.35, 0.65, blink) * inside.x * inside.y);
	}
	color = blush_at(color, p, vec2(503.0, 385.0), vec2(75.0, 38.0));
	color = blush_at(color, p, vec2(366.0, 405.0), vec2(65.0, 36.0));
	ALBEDO = color.rgb * tint.rgb;
	ALPHA = color.a;
}
