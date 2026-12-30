shader_type spatial;
// The Watcher's cloth and leather (tools/build_watcher.gd): as draped_cloth.gdshader, a small weave or grain that repeats and is
// coloured here, and its hem is torn: strips, slits and holes are cut out of it. UV is in metres.
// COLOR.r = shadow in the folds, g = dirt, b = worn edge, a = how far above the hem (1 = hem_span metres or more).
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_stains : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.2, 0.19, 0.16);
uniform vec3 worn : source_color = vec3(0.4, 0.37, 0.32);
uniform vec3 dirt : source_color = vec3(0.16, 0.12, 0.085);
uniform float stains = 0.3;
uniform float weave_size = 0.11;
uniform float fuzz = 0.12;
uniform float bump = 0.6;
uniform float rough = 0.95;
uniform float shine = 0.12;
uniform float tatter = 0.0;		// how far up the hem is torn, metres
uniform float hem_span = 0.2;
uniform float seed = 0.0;
uniform float depth = 0.0;		// drawn this much further away (nearer below 0)
uniform bool outer_side_only = false;	// ... only seen from outside

float rnd(float x) {
	return fract(sin(x * 91.345 + seed * 17.13) * 43758.547);
}

float wavy(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(rnd(i), rnd(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// Metres of cloth missing above the hem at this place along it.
float missing(float x) {
	float strips = wavy(x * 9.0) * 0.40 + wavy(x * 31.0 + 40.0) * 0.32 + wavy(x * 120.0 + 90.0) * 0.12;
	float slit = smoothstep(0.80, 1.0, wavy(x * 15.0 + 300.0)) * smoothstep(0.55, 0.95, wavy(x * 64.0 + 500.0));
	return tatter * (strips + slit * 0.9);
}

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	TANGENT = normalize(MODELVIEW_NORMAL_MATRIX * TANGENT);
	BINORMAL = normalize(MODELVIEW_NORMAL_MATRIX * BINORMAL);
	float push = depth;
	if (outer_side_only) {
		push *= smoothstep(0.05, 0.45, -dot(NORMAL, normalize(VERTEX)));
	}
	vec3 away = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX + away * push, 1.0);
}

void fragment() {
	vec4 paint = clamp(COLOR, 0.0, 1.0);
	vec2 uv = UV / weave_size;
	vec3 s = texture(tex_stains, UV / 0.95 + 0.13 + seed * 0.37).rgb;
	vec3 s2 = texture(tex_stains, UV.yx / 0.37 + 0.41 + seed * 0.19).rgb;
	float frayed = 0.0;
	if (tatter > 0.0) {
		float left = paint.a * hem_span - missing(UV.x + (s2.g - 0.5) * 0.02);
		float hole = smoothstep(tatter * 2.2, 0.0, paint.a * hem_span) * smoothstep(0.60, 0.80, s2.b);
		if (left < 0.0 && paint.a < 0.98 || hole > 0.62) {
			discard;
		}
		frayed = paint.a < 0.98 ? exp(-left / 0.007) : 0.0;
	}
	float w = texture(tex_weave, uv).r;
	vec3 c = color * (0.42 + w * 0.97) * (0.80 + 0.40 * s.r);
	c = mix(c, worn * (0.4 + w), clamp(paint.b * (0.55 + 0.6 * s2.g) + frayed * 0.7, 0.0, 1.0) * 0.55 + smoothstep(0.62, 0.95, s2.r) * 0.16);
	float d = clamp(paint.g * (0.45 + 0.9 * s.g) + (smoothstep(0.55, 0.9, s.g) * 0.55 + s2.b * 0.45) * stains, 0.0, 0.88);
	c = mix(c, dirt * (0.6 + 0.7 * w), d);
	float shade = max(paint.r, 0.02);
	ALBEDO = c * pow(vec3(shade), vec3(0.85, 1.0, 1.05));
	NORMAL_MAP = texture(tex_weave_normal, uv).rgb;
	NORMAL_MAP_DEPTH = bump * (1.0 - 0.5 * d);
	ROUGHNESS = mix(rough + (0.5 - w) * 0.25 * (1.0 - rough), 0.95, d);
	SPECULAR = mix(shine, 0.10, d);
	RIM = fuzz;
	RIM_TINT = 0.8;
	AO = shade;
	AO_LIGHT_AFFECT = 0.35;
	if (!FRONT_FACING) {
		ALBEDO *= 0.45;
	}
}
