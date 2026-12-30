shader_type spatial;

uniform vec4 deep_color : source_color = vec4(0.016, 0.09, 0.15, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.05, 0.24, 0.31, 1.0);
uniform vec4 sky_color : source_color = vec4(0.65, 0.72, 0.8, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.75, 0.35);

varying vec3 wave_normal;
varying float wave_h;
varying float view_dist;

float wave_height(vec2 p) {
	float t = TIME;
	float h = 0.0;
	h += sin(dot(p, vec2(0.958, 0.287)) * 0.15 + t * 1.2) * 0.55;
	h += sin(dot(p, vec2(-0.371, 0.928)) * 0.23 + t * 1.6) * 0.35;
	h += sin(dot(p, vec2(0.707, -0.707)) * 0.41 + t * 2.2) * 0.18;
	h += sin(dot(p, vec2(0.2, 0.98)) * 0.85 + t * 3.1) * 0.07;
	return h * 1.4;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float e = 1.5;
	float h0 = wave_height(wp.xz);
	float hx = wave_height(wp.xz + vec2(e, 0.0));
	float hz = wave_height(wp.xz + vec2(0.0, e));
	wave_normal = normalize(vec3(h0 - hx, e, h0 - hz));
	VERTEX.y += h0;
	wave_h = h0;
	view_dist = length(wp - CAMERA_POSITION_WORLD);
}

void fragment() {
	vec3 n_world = normalize(wave_normal);
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	float hmix = clamp(wave_h * 0.35 + 0.5, 0.0, 1.0);
	vec3 base = mix(deep_color.rgb, shallow_color.rgb, hmix);
	float fog_f = clamp(1.0 - exp(-view_dist * 0.00028), 0.0, 1.0);
	ALBEDO = mix(base, sky_color.rgb, fog_f);
	ROUGHNESS = 0.14;
	SPECULAR = 0.55;
	METALLIC = 0.0;
	vec3 sun_view = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
	vec3 h = normalize(sun_view + VIEW);
	float spec = pow(max(dot(NORMAL, h), 0.0), 110.0);
	EMISSION = vec3(1.0, 0.93, 0.8) * spec * 1.1 * (1.0 - fog_f);
}
