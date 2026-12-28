shader_type spatial;
// Sculpted pieces of the Great Keep (tools/keep/sculpt.py): the shape's own fine detail comes from its maps, the stone's grain from the castle's
// dressed stone laid round it, and old paint and gilding cling to the hollows and are rubbed off the edges.

uniform sampler2D carve : hint_default_white, filter_linear_mipmap_anisotropic;   // object-space normal, ambient occlusion
uniform sampler2D marks : hint_default_black, filter_linear_mipmap_anisotropic;   // worn edges, paint A, paint B, gilt
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float tile = 1.6;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 paint_a : source_color = vec3(0.42, 0.05, 0.05);
uniform vec3 paint_b : source_color = vec3(0.72, 0.68, 0.56);
uniform vec3 gilt : source_color = vec3(0.86, 0.62, 0.26);
uniform float paint_left : hint_range(0.0, 1.0) = 0.7;   // how much of the paint has survived
uniform float dirt : hint_range(0.0, 1.0) = 0.7;
uniform float rough = 0.88;
uniform float metal = 0.0;   // 1: the whole piece is metal of colour `tint` (bronze, iron, gilt)
uniform float grain_amount = 1.0;

varying vec3 op;
varying flat vec3 shift;

void vertex() {
	op = VERTEX;
	shift = fract(MODEL_MATRIX[3].xyz * 0.137) * 3.0;   // no two copies show the same patch of stone
}

vec3 round_about(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

vec3 tone_about(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	return texture(macro, p.zy).rgb * w.x + texture(macro, p.xz).rgb * w.y + texture(macro, p.xy).rgb * w.z;
}

void fragment() {
	vec4 c = texture(carve, UV);
	vec4 k = texture(marks, UV);
	vec3 n = normalize(c.xyz * 2.0 - 1.0);
	vec3 stone = round_about(grain, (op + shift) / tile, n);
	vec3 wide = tone_about((op + shift) / 2.3, n);
	float edge = smoothstep(0.52, 0.72, k.r);
	float hollow = 1.0 - c.a;
	vec3 col = mix(vec3(0.42), stone, grain_amount) * tint;
	col *= mix(0.88, 1.12, wide.r);
	col = mix(col, col * 1.22, edge * 0.7);
	// Paint: thick in the hollows, gone from the edges, flaking in patches.
	float hold = paint_left * 1.5 - 0.55 * edge + 0.35 * hollow - 0.75 * wide.g + 0.1 * stone.r;
	float a = k.g * smoothstep(0.02, 0.22, hold);
	float b = k.b * smoothstep(0.02, 0.22, hold);
	float g = k.a * smoothstep(-0.05, 0.12, hold);
	col = mix(col, paint_a * mix(0.7, 1.15, stone.g * 1.6), a * 0.94);
	col = mix(col, paint_b * mix(0.75, 1.15, stone.g * 1.6), b * 0.94);
	vec3 leaf = gilt * mix(0.8, 1.1, wide.b);
	col = mix(col, leaf, g);
	float soot = clamp(hollow * 1.5 - 0.1, 0.0, 1.0) * dirt;
	col *= mix(vec3(1.0), vec3(0.20, 0.17, 0.14), soot);
	ALBEDO = col;
	METALLIC = max(metal, g * 0.92) * (1.0 - 0.6 * soot);
	ROUGHNESS = clamp(mix(mix(rough, 0.72, max(a, b)), mix(0.30, 0.55, wide.r), g) + 0.2 * soot - 0.12 * edge * metal, 0.05, 1.0);
	SPECULAR = 0.35;
	AO = c.a;
	AO_LIGHT_AFFECT = 0.45;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
