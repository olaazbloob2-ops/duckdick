shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec4 deep_color : source_color = vec4(0.012, 0.075, 0.13, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.04, 0.22, 0.28, 1.0);
uniform vec4 sky_color : source_color = vec4(0.65, 0.72, 0.8, 1.0);
uniform vec3 sun_dir = vec3(0.4, 0.75, 0.35);

varying vec3 world_pos;
varying vec3 v_normal;
varying vec3 v_view;
varying float v_height;
varying float v_dist;

float swell(vec2 p) {
	float t = TIME;
	float h = 0.0;
	h += sin(dot(p, vec2(0.96, 0.28)) * 0.045 + t * 0.9) * 0.9;
	h += sin(dot(p, vec2(-0.35, 0.94)) * 0.07 + t * 1.3) * 0.45;
	h += sin(dot(p, vec2(0.7, -0.7)) * 0.11 + t * 1.8) * 0.18;
	return h;
}

float detail_h(vec2 p) {
	float t = TIME;
	float h = 0.0;
	h += sin(dot(p, vec2(0.8, 0.6)) * 1.3 + t * 2.5) * 0.05;
	h += sin(dot(p, vec2(-0.6, 0.8)) * 2.3 + t * 3.3) * 0.03;
	h += sin(dot(p, vec2(0.97, -0.24)) * 4.1 + t * 4.4) * 0.015;
	return h;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float e = 2.0;
	float h0 = swell(wp.xz);
	float hx = swell(wp.xz + vec2(e, 0.0));
	float hz = swell(wp.xz + vec2(0.0, e));
	v_normal = normalize(vec3(h0 - hx, e, h0 - hz));
	VERTEX.y += h0;
	world_pos = wp + vec3(0.0, h0, 0.0);
	v_height = h0;
	v_view = normalize(CAMERA_POSITION_WORLD - world_pos);
	v_dist = length(CAMERA_POSITION_WORLD - world_pos);
}

void fragment() {
	float e = 0.35;
	float h0 = detail_h(world_pos.xz);
	float hx = detail_h(world_pos.xz + vec2(e, 0.0));
	float hz = detail_h(world_pos.xz + vec2(0.0, e));
	vec3 n = normalize(v_normal + vec3(h0 - hx, 0.0, h0 - hz) * 2.0);
	vec3 v = normalize(v_view);

	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	float hfac = clamp(v_height * 0.25 + 0.5, 0.0, 1.0);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, hfac);
	vec3 col = mix(water, sky_color.rgb, clamp(fres, 0.0, 1.0) * 0.85);

	vec3 h = normalize(sun_dir + v);
	float ndh = max(dot(n, h), 0.0);
	float spec = pow(ndh, 280.0) * 1.6 + pow(ndh, 28.0) * 0.06;
	col += vec3(1.0, 0.93, 0.8) * spec;

	float foam = smoothstep(0.85, 1.35, v_height + h0 * 3.0);
	col = mix(col, vec3(0.82, 0.88, 0.9), foam * 0.45);

	float fog_f = clamp(1.0 - exp(-v_dist * 0.00035), 0.0, 1.0);
	ALBEDO = mix(col, sky_color.rgb, fog_f);
}
