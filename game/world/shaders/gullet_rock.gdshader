shader_type spatial;
// The Gullet's cut rock: grey-buff limestone, triplanar in world space (no stretched streaks),
// big soft colour patches, wide broken bedding bands with dark seams, fissure lines, damp rock
// low on the walls and under seeps, pale dust at the foot, and pick-mark striations where the
// quarrymen worked. Warm colour is meant to come from the torches, not from here.
// Vertex colour (game/world/gullet.gd _tint_colors): r = damp, g = dust, b = pick marks, a = seeps.

uniform sampler2D rock_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tex_scale = 0.42;
uniform float lift = 0.72;
uniform float albedo_gain = 0.42;  // overall darkness of the rock: dim between torches, torch pools bright
uniform float normal_strength = 2.4;
uniform bool plain = false;  // loose rubble: no wall masks

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 vcol;

float h31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x),
			mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x),
			mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float edge2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h31(vec3(i + g, 1.0)), h31(vec3(i + g, 2.0)));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = plain ? vec4(0.0, 0.0, 0.0, 0.0) : COLOR;
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 gn = normalize(cross(dFdx(wpos), dFdy(wpos)));
	vec3 w = pow(abs(gn), vec3(6.0));
	w /= (w.x + w.y + w.z);
	float wall = 1.0 - smoothstep(0.45, 0.85, abs(gn.y));
	float ceil_k = smoothstep(0.3, 0.8, -n.y);

	// Two scales of the painted rock so the tiling never repeats in a line.
	vec2 ux = wpos.zy * tex_scale;
	vec2 uy = wpos.xz * tex_scale;
	vec2 uz = wpos.xy * tex_scale;
	vec2 vx = wpos.zy * tex_scale * 0.37 + vec2(0.31, 0.77);
	vec2 vy = wpos.xz * tex_scale * 0.37 + vec2(0.52, 0.13);
	vec2 vz = wpos.xy * tex_scale * 0.37 + vec2(0.91, 0.46);
	vec3 c1 = texture(rock_c, ux).rgb * w.x + texture(rock_c, uy).rgb * w.y + texture(rock_c, uz).rgb * w.z;
	vec3 c2 = texture(rock_c, vx).rgb * w.x + texture(rock_c, vy).rgb * w.y + texture(rock_c, vz).rgb * w.z;
	vec3 c = mix(c1, c2, 0.4);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 stone = mix(vec3(pow(clamp(lum * lift, 0.01, 3.0), 1.2)), c * lift * 0.5, 0.08);

	// Big soft colour patches: cool grey through to pale buff, lighter and darker blocks.
	float patch_a = vnoise(wpos * 0.11 + vec3(7.0, 3.0, 1.0));
	float patch_b = vnoise(wpos * vec3(0.33, 0.2, 0.33));
	vec3 cool = vec3(0.74, 0.85, 1.0);
	vec3 buff = vec3(0.94, 0.93, 0.9);
	stone *= mix(cool, buff, smoothstep(0.3, 0.7, patch_a));
	stone *= 0.78 + 0.5 * patch_b;

	// Bedding: wide layers, each a slightly different tone, wandering with the rock, dark seams
	// that stop and start (never a ruled line).
	float warp = vnoise(wpos * vec3(0.35, 0.12, 0.35)) * 2.2 + vnoise(wpos * 1.3) * 0.25;
	float by = wpos.y * 0.72 + warp;
	float layer = floor(by);
	float lt = h31(vec3(layer, 3.0, 7.0));
	stone *= (0.86 + 0.28 * lt);
	float seam_f = fract(by);
	float seam = (1.0 - smoothstep(0.0, 0.05, seam_f)) * smoothstep(0.38, 0.62, vnoise(wpos * 1.6 + 5.0));
	stone *= 1.0 - 0.42 * seam * wall;

	// Fissures: thin dark lines that run mostly up and down, broken up by a second noise.
	vec2 qq = vec2(wpos.x * abs(gn.z) + wpos.z * abs(gn.x), wpos.y);
	vec2 fp = mix(wpos.xz, qq, wall) * vec2(0.62, mix(0.62, 0.42, wall));
	float fe = edge2(fp + vec2(vnoise(wpos * 1.1), vnoise(wpos * 1.1 + 4.0)) * 0.25);
	float fe2 = edge2(fp * 2.3 + 7.0);
	float crack = (1.0 - smoothstep(0.0, 0.016, fe)) * smoothstep(0.5, 0.7, vnoise(wpos * 0.45 + 2.0)) * 0.8
			+ (1.0 - smoothstep(0.0, 0.012, fe2)) * smoothstep(0.6, 0.8, vnoise(wpos * 0.7 + 9.0)) * 0.45;
	crack *= smoothstep(0.35, 0.6, vnoise(wpos * vec3(1.5, 3.0, 1.5) + 11.0));
	stone *= 1.0 - 0.4 * clamp(crack, 0.0, 1.0);

	// Pick marks: short chisel strokes and block-by-block tone, only where the vertex colour says.
	float pick = vcol.b * wall;
	vec2 q = qq;
	vec2 pc = q * vec2(2.4, 3.6);
	vec2 pid = floor(pc);
	vec2 pf = fract(pc) - 0.5;
	float ang = (h31(vec3(pid, 9.0)) - 0.5) * 1.6 + 0.7;
	vec2 pr = vec2(pf.x * cos(ang) - pf.y * sin(ang), pf.x * sin(ang) + pf.y * cos(ang));
	float dash = (1.0 - smoothstep(0.07, 0.2, abs(pr.y))) * (1.0 - smoothstep(0.28, 0.4, abs(pr.x))) * step(0.35, h31(vec3(pid, 4.0)));
	float cell = h31(vec3(floor(q * vec2(1.1, 1.7)), 5.0));
	stone *= 1.0 + pick * (-0.0 * dash + (cell - 0.5) * 0.2);

	// Damp rock low on the walls and under seeps, wet dark and a touch cooler.
	// Seeps: narrow, broken streaks that start at a crack-height and fade downward; damp, not black.
	float sx = wpos.x * 0.7 + wpos.z * 0.7;
	float seep_n = vnoise(vec3(sx * 3.5, wpos.y * 0.9, sx * 1.1 + 3.0));
	float seep_b = vnoise(vec3(sx * 0.4, wpos.y * 2.2, 8.0));
	float seep = smoothstep(0.68, 0.86, seep_n) * smoothstep(0.45, 0.65, seep_b) * wall * vcol.a
			* smoothstep(2.6, 0.3, wpos.y) * 0.8;
	float damp = clamp(vcol.r + seep * 0.9, 0.0, 1.0) * wall;
	stone *= mix(1.0, 0.68, damp);
	stone *= mix(vec3(1.0), vec3(0.86, 0.95, 1.0), damp);

	// Pale dust at the foot of the walls and on ledges.
	float dust = (smoothstep(0.8, 0.0, wpos.y) * wall + smoothstep(0.55, 0.9, n.y) * 0.5) * (0.4 + 0.6 * vnoise(wpos * 1.5));
	dust *= (1.0 - damp) * (plain ? 0.25 : 1.0);
	stone = mix(stone, vec3(0.5, 0.46, 0.4) * 1.1, clamp(dust, 0.0, 1.0) * 0.4);

	// Soot overhead.
	stone *= 1.0 - 0.2 * ceil_k;

	ALBEDO = stone * albedo_gain;
	ROUGHNESS = mix(0.93, 0.5, damp);
	SPECULAR = mix(0.3, 0.55, damp);

	// Triplanar normal, UDN blend.
	vec3 tx = texture(rock_n, ux).xyz * 2.0 - 1.0;
	vec3 ty = texture(rock_n, uy).xyz * 2.0 - 1.0;
	vec3 tz = texture(rock_n, uz).xyz * 2.0 - 1.0;
	vec3 pert = vec3(0.0, tx.y, tx.x) * w.x + vec3(ty.x, 0.0, ty.y) * w.y + vec3(tz.x, tz.y, 0.0) * w.z;
	
	// Extra rough relief that breaks up the big flat facets: three octaves of value-noise gradient.
	vec3 bp = wpos * 1.3;
	vec3 g1 = vec3(vnoise(bp + vec3(0.2, 0, 0)) - vnoise(bp - vec3(0.2, 0, 0)), vnoise(bp + vec3(0, 0.2, 0)) - vnoise(bp - vec3(0, 0.2, 0)), vnoise(bp + vec3(0, 0, 0.2)) - vnoise(bp - vec3(0, 0, 0.2)));
	vec3 bq = wpos * 3.7;
	vec3 g2 = vec3(vnoise(bq + vec3(0.2, 0, 0)) - vnoise(bq - vec3(0.2, 0, 0)), vnoise(bq + vec3(0, 0.2, 0)) - vnoise(bq - vec3(0, 0.2, 0)), vnoise(bq + vec3(0, 0, 0.2)) - vnoise(bq - vec3(0, 0, 0.2)));
	vec3 bump = g1 * 1.3 + g2 * 0.8;
	bump -= n * dot(bump, n);
	vec3 wn = normalize(n + pert * normal_strength + bump * 1.2);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
