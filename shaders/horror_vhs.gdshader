shader_type canvas_item;

uniform float sanity_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float power_on : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	float chaos = (1.0 - sanity_ratio) * 0.8 + (1.0 - power_on) * 0.45;

	float scanline = sin(uv.y * 340.0 + TIME * 4.0) * 0.03 * (0.4 + chaos);
	float grain = (hash(uv * 500.0 + TIME * 12.0) - 0.5) * 0.06 * (0.5 + chaos);

	vec2 center = uv - vec2(0.5);
	float dist = length(center);
	float vignette = smoothstep(0.32, 0.92 - chaos * 0.22, dist);

	float tint_r = clamp(0.18 * chaos, 0.0, 0.28);
	vec3 overlay_col = vec3(tint_r, 0.01, 0.02);
	float alpha = clamp(vignette * (0.55 + chaos * 0.35) + abs(scanline) + abs(grain), 0.0, 0.88);

	COLOR = vec4(overlay_col, alpha);
}
