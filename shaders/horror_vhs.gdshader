shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float sanity_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float power_on : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float chaos = (1.0 - sanity_ratio) * 0.85 + (1.0 - power_on) * 0.45;

	// Aberracion cromatica realista en bordes + caos por baja cordura
	vec2 center = uv - vec2(0.5);
	float dist = length(center);
	float ca_offset = (0.0012 + chaos * 0.0045) * dist;

	float r = texture(SCREEN_TEXTURE, uv + vec2(ca_offset, 0.0)).r;
	float g = texture(SCREEN_TEXTURE, uv).g;
	float b = texture(SCREEN_TEXTURE, uv - vec2(ca_offset, 0.0)).b;
	vec3 col = vec3(r, g, b);

	// Grano de pelicula y scanlines sutiles
	float grain = (hash(uv * 640.0 + TIME * 14.0) - 0.5) * (0.035 + chaos * 0.05);
	float scanline = sin(uv.y * 420.0 + TIME * 3.0) * 0.014 * (0.4 + chaos);
	col += grain - scanline;

	// Viñeta cinematografica oscura
	float vignette = smoothstep(0.38, 0.96 - chaos * 0.18, dist);
	col *= mix(1.0, 0.18, vignette);

	// Tinte rojo sutil solo cuando la cordura es baja
	col.r += clamp(chaos * 0.08 * vignette, 0.0, 0.12);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
