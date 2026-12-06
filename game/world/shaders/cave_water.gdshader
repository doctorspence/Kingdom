shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
// Still or slowly flowing cave water: two scrolling ripple layers, soft foam, glassy highlights.

uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 flow = vec2(1.0, 0.0);
uniform float speed = 0.22;
uniform bool ribbon = false;
uniform bool pool = false;
uniform float foam_amt = 0.0;  // 0 = none (every other user of this shader); >0: foam and ripple rings at a fall's foot (pool mode)
uniform vec2 foam_c = vec2(0.5, 0.62);
uniform float bed_amt = 0.0;  // 0 = off (default, old look); >0: the stream bed shows through the ribbon (the Gullet's stream only)
uniform vec3 deep : source_color = vec3(0.03, 0.08, 0.11);
uniform vec3 shallow : source_color = vec3(0.10, 0.20, 0.24);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * 0.33;
	vec2 f = flow * TIME * speed;
	if (ribbon) { uv = vec2(UV.x * 2.4, UV.y * 0.33); f = vec2(0.0, TIME * speed); }
	vec3 n1 = texture(normal_tex, uv - f).xyz;
	vec3 n2 = texture(normal_tex, uv * 1.9 - f * 1.7 + vec2(0.37, 0.11)).xyz;
	NORMAL_MAP = normalize(vec3(n1.xy + n2.xy - 1.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.5;
	float nz = texture(noise_tex, uv * 0.6 - f * 0.8).r;
	float foam = smoothstep(0.74, 0.92, nz) * 0.45;
	ALBEDO = mix(deep, shallow, nz) + vec3(foam);
	float alpha = clamp(0.8 + foam * 0.3, 0.0, 0.95);
	if (ribbon) {
		float e = abs(UV.x * 2.0 - 1.0);
		float edge = smoothstep(0.55, 1.0, e);
		ALBEDO += vec3(edge * 0.25 * (0.4 + nz));
		alpha *= (1.0 - smoothstep(0.82, 1.0, e)) * COLOR.a;
		if (bed_amt > 0.0) {
			// Shallow stream: the bed shows through. Silt with lighter stones, more of it toward the banks.
			float st = texture(noise_tex, wpos.xz * 1.1 + vec2(0.3, 0.7)).r;
			float st2 = texture(noise_tex, wpos.xz * 3.0).r;
			vec3 bed = mix(vec3(0.08, 0.065, 0.05), vec3(0.32, 0.27, 0.2), smoothstep(0.42, 0.62, st * 0.6 + st2 * 0.4));
			float sh = bed_amt * (0.45 + 0.55 * smoothstep(0.2, 0.95, e));
			ALBEDO = mix(ALBEDO, bed, sh * 0.85) + vec3(edge * 0.1);
			alpha *= mix(1.0, 0.7, sh);
		}
	}
	if (pool) {
		float r = length(UV - 0.5) * 2.0;
		ALBEDO += vec3(smoothstep(0.5, 0.9, r) * 0.2 * (0.4 + nz));
		alpha *= 1.0 - smoothstep(0.72, 1.0, r);
	}
	if (pool && foam_amt > 0.0) {
		// Where a fall lands: churned white foam, ragged at the edge, and ripple rings spreading out.
		vec2 d = (UV - foam_c) * vec2(1.0, 1.7);
		float r = length(d);
		float fn = texture(noise_tex, uv * 1.7 + vec2(0.0, -TIME * 0.25)).r;
		float core = 1.0 - smoothstep(0.03, 0.2 + 0.06 * fn, r);
		float rings = (sin(r * 62.0 - TIME * 3.2) * 0.5 + 0.5) * (1.0 - smoothstep(0.1, 0.36, r)) * smoothstep(0.05, 0.12, r);
		float fm = core * (0.5 + 0.5 * fn) + rings * 0.22 * (0.5 + fn);
		ALBEDO += vec3(fm * foam_amt * 0.8);
		alpha = clamp(alpha + fm * 0.55 * foam_amt, 0.0, 0.95);
	}
	ALPHA = alpha;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
}
