shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
// Shallow, foul sewer water: slow ripples, green scum drifting on it, rings where the slime pours
// in, and an edge that thins to nothing where it laps a step or a wall (read from the depth
// buffer), so it never ends in a hard line.

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.014, 0.026, 0.018);
uniform vec3 shallow : source_color = vec3(0.042, 0.07, 0.035);
uniform vec3 scum : source_color = vec3(0.12, 0.22, 0.075);
uniform vec3 inflow_color : source_color = vec3(0.24, 0.40, 0.12);
// Where slime lands in the water (world x, z) and how many of the slots are used.
uniform vec2 inflows[24];
uniform int inflow_count = 0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * 0.28;
	vec2 drift = vec2(-TIME * 0.025, TIME * 0.008);   // it creeps west, down the culverts
	// Slime spreading from where it falls in: a bright plume and rings running outward.
	float plume = 0.0;
	float ring = 0.0;
	for (int i = 0; i < inflow_count; i++) {
		float d = distance(wpos.xz, inflows[i]);
		if (d < 3.0) {
			float swirl = texture(noise_tex, uv * 1.7 + vec2(d * 0.35 - TIME * 0.09)).r;
			plume = max(plume, smoothstep(1.5, 0.15, d + (swirl - 0.5) * 1.0));
			ring = max(ring, pow(max(sin(d * 15.0 - TIME * 6.5), 0.0), 6.0) * smoothstep(1.6, 0.1, d));
		}
	}
	float warp = texture(noise_tex, uv * 0.5 + drift * 0.6).r - 0.5;
	float a = texture(noise_tex, uv * 0.9 + drift + vec2(warp * 0.35)).r;
	float b = texture(noise_tex, uv * 2.4 - drift * 1.6 + vec2(0.31, 0.77)).r;
	float film = smoothstep(0.56, 0.74, a * 0.75 + b * 0.25);

	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 under = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float water_depth = VERTEX.z - under.z / under.w;   // how far behind the surface the solid is
	float lap = 0.025 * sin(TIME * 1.7 + wpos.x * 3.1 + wpos.z * 2.3);
	float edge = smoothstep(0.0, 0.16 + lap, water_depth);
	float froth = (1.0 - smoothstep(0.05, 0.30 + lap, water_depth)) * smoothstep(0.35, 0.65, b);

	vec3 col = mix(deep, shallow, a);
	col = mix(col, scum, film * 0.38);
	col = mix(col, inflow_color, plume * 0.75);
	col = mix(col, scum * 1.4, froth * 0.7);
	col += inflow_color * ring * 0.5;
	ALBEDO = col;
	EMISSION = scum * film * 0.035 + inflow_color * (plume * 0.09 + ring * 0.16) + scum * froth * 0.05;
	vec3 n1 = texture(normal_tex, uv - drift).xyz;
	vec3 n2 = texture(normal_tex, uv * 2.1 + drift * 1.5 + vec2(0.37, 0.11)).xyz;
	NORMAL_MAP = normalize(vec3(n1.xy + n2.xy - 1.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.55 + ring * 1.5;
	ROUGHNESS = mix(0.04, 0.35, film);
	SPECULAR = 0.7;
	ALPHA = clamp(edge * (0.86 + 0.1 * film) + froth * 0.15 * edge, 0.0, 0.97);
}
