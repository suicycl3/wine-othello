// プレイヤーの酔い。視界が揺れて二重になる。
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float a = max(amount - 0.15, 0.0) / 0.85;
	vec2 uv = SCREEN_UV;
	uv.x += sin(TIME * 1.7 + uv.y * 7.0) * 0.008 * a;
	uv.y += cos(TIME * 1.3 + uv.x * 6.0) * 0.006 * a;
	vec2 ghost = vec2(sin(TIME * 0.9), cos(TIME * 1.1) * 0.5) * 0.018 * a;
	vec3 base = textureLod(screen_texture, uv, a * 0.7).rgb;
	vec3 second = textureLod(screen_texture, uv + ghost, a * 0.7).rgb;
	vec3 color = mix(base, second, 0.4 * a);
	float edge = smoothstep(0.35, 0.8, distance(SCREEN_UV, vec2(0.5)));
	color = mix(color, vec3(0.28, 0.02, 0.07), edge * a * 0.75);
	COLOR = vec4(color, 1.0);
}
