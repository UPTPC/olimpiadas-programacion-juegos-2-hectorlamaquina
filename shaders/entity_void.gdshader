shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float corruption : hint_range(0.0, 1.0) = 0.1;
uniform vec3 base_color : source_color = vec3(0.025, 0.022, 0.028);
uniform vec3 vein_color : source_color = vec3(0.75, 0.06, 0.08);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i + vec3(0,0,0)), hash(i + vec3(1,0,0)), f.x),
			mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
			mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y),
		f.z
	);
}

void vertex() {
	float speed = 1.6 + corruption * 2.4;
	float disp = sin(TIME * speed + VERTEX.y * 7.5 + VERTEX.x * 4.0) * (0.004 + corruption * 0.011);
	VERTEX += NORMAL * disp;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = noise(wp * 6.5 + vec3(0.0, TIME * 0.15, 0.0));
	float vein = smoothstep(0.68 - corruption * 0.18, 0.78 - corruption * 0.15, n);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);

	ALBEDO = mix(base_color, vec3(0.06, 0.015, 0.02), vein * 0.5);
	ROUGHNESS = mix(0.86, 0.38, vein);
	METALLIC = 0.05;
	EMISSION = vein_color * (vein * corruption * 1.4 + fresnel * (0.08 + corruption * 0.35));
}
