shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color : source_color = vec3(0.08, 0.16, 0.06);
uniform float wind_strength : hint_range(0.0, 0.5) = 0.14;
uniform float wind_speed : hint_range(0.5, 6.0) = 2.6;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h_mask = clamp(VERTEX.y * 1.4, 0.0, 1.0);
	float sway_x = sin(TIME * wind_speed + wp.x * 0.7 + wp.z * 0.5) * wind_strength * h_mask;
	float sway_z = cos(TIME * (wind_speed * 0.85) + wp.z * 0.65 + wp.x * 0.4) * (wind_strength * 0.65) * h_mask;
	VERTEX.x += sway_x;
	VERTEX.z += sway_z;
}

void fragment() {
	ALBEDO = grass_color * (0.75 + clamp(UV.y, 0.0, 1.0) * 0.5);
	ROUGHNESS = 0.45;
}
