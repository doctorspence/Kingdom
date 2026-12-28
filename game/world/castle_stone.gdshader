shader_type spatial;
// Highcrown's stone (tools/paint_castle_stone.gd). Laid along each wall whichever way it faces, from its place in the
// castle, so nothing needs UVs; round towers are mapped round them by UV (meters). Weather over tens of meters hides
// that the picture repeats: broad stains, rain streaks down the walls, moss where it stays damp.

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float tile = 8.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float moss = 0.5;
uniform bool by_uv = false;
uniform bool uv_both = false;   // carved pieces (stone_craft.gd) carry both ways of the stone in UV, so it bends with them
uniform float flat_from = 0.75;   // faces that look up more than this are floors; roofs pass a higher one
uniform float rain = 1.0;   // how plain the dark streaks down the walls are (less indoors)
uniform float chevron = 0.0;   // 1 = zigzag grooves cut round a pillar 0.7 m thick (by_uv)
uniform float joints = 0.0;   // 1 = upright joints about every meter: a long course of dressed blocks

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 n = normalize(on);
	vec3 t = vec3(1.0, 0.0, 0.0);
	vec3 b = vec3(0.0, 0.0, -1.0);
	vec2 p = op.xz;
	float flat_top = step(flat_from, abs(n.y));
	if (flat_top < 0.5) {
		t = normalize(vec3(n.z, 0.0, -n.x));
		b = cross(n, t);
		p = vec2(by_uv ? UV.x : dot(op, t), -op.y / max(b.y, 0.2));   // down the slope, so courses meet round a cone
	}
	if (uv_both) {
		p = UV;
	}
	vec3 col = texture(stone, p / tile).rgb;
	// Far off, the same stones come round every few meters and show as a pattern: soften each stone's own tone there and
	// lay the picture over itself at a bigger size.
	float far = smoothstep(18.0, 70.0, length(VERTEX));
	vec3 even = textureLod(stone, p / tile, 9.0).rgb;
	float other = dot(texture(stone, p.yx / (tile * 3.37) + 0.37).rgb, vec3(0.333)) / dot(even, vec3(0.333));
	col = mix(col, mix(col, even, 0.55) * mix(1.0, other, 0.5), far);
	vec3 nm = vec3(texture(stone_n, p / tile).xy * 2.0 - 1.0, 0.0);   // kept as two channels
	nm.z = sqrt(max(0.0, 1.0 - dot(nm.xy, nm.xy)));
	vec3 wide = texture(macro, p / 37.0 + 0.21).rgb;
	vec3 run = texture(macro, vec2(p.x / 9.0, p.y / 70.0)).rgb;
	col *= mix(0.84, 1.24, smoothstep(0.25, 0.75, wide.r));
	col *= mix(vec3(1.05, 1.0, 0.92), vec3(0.95, 1.0, 1.04), smoothstep(0.3, 0.7, wide.b));
	col *= 1.0 - 0.24 * rain * smoothstep(0.50, 0.78, run.g) * (1.0 - flat_top);
	float damp = smoothstep(0.52, 0.70, wide.g) * moss;
	col = mix(col, col * vec3(0.66, 0.78, 0.46), damp * 0.7);
	if (joints > 0.5) {
		float cell = p.x / 1.05;
		float edge = abs(fract(cell) - 0.5 - 0.22 * sin(floor(cell) * 12.9898)) * 1.05;
		col *= mix(0.42, 1.0, smoothstep(0.006, 0.006 + max(0.008, fwidth(p.x)), edge));
	}
	if (chevron > 0.5 && flat_top < 0.5) {
		float period = 6.2831853 * 0.7 / 4.0;
		float zig = fract(p.x / period) - 0.5;
		float s = (fract((p.y + abs(zig) * period) / 0.55) - 0.5) * 0.55;
		float a = abs(s);
		col *= mix(0.5, 1.0, smoothstep(0.005, 0.075, a));
		float slope = 0.75 * smoothstep(0.0, 0.02, a) * (1.0 - smoothstep(0.05, 0.085, a)) * sign(s);
		nm = normalize(nm + vec3(-slope * sign(zig), slope, 0.0) * 0.7);
	}
	if (uv_both) {
		col *= COLOR.r;   // the dirt in the deep cuts
	}
	ALBEDO = col * tint;
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(t * nm.x + b * nm.y + n * nm.z, 0.0)).xyz);
}
