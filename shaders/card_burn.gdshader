shader_type canvas_item;

uniform float burn_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 burn_color : source_color = vec4(0.95, 0.22, 0.08, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec4 tex = COLOR;
	if (burn_progress <= 0.001) {
		COLOR = tex;
	} else {
		float n = noise(UV * 11.0) * 0.65 + noise(UV * 24.0) * 0.35;
		float threshold = burn_progress * 1.15;
		if (n < threshold - 0.08) {
			discard;
		} else if (n < threshold) {
			float edge = 1.0 - (threshold - n) / 0.08;
			COLOR = mix(burn_color, vec4(0.12, 0.02, 0.02, tex.a), edge);
		} else {
			COLOR = tex;
		}
	}
}
