shader_type spatial;
// The raw end of a cut limb. UV is measured from the bone outward: 0 = the bone's middle, 1 = the
// skin. dry_bone = 1 for the long dead (the Hollow Templar): no flesh, just old bone.
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float dry_bone = 0.0;

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x);
	float cloud = texture(noise_tex, p * 0.35 + 0.3).g;
	float fine = texture(noise_tex, p * 1.3).b;
	// bundles of muscle: cells with darker seams between them
	vec2 q = p * 3.2 + vec2(cloud, fine) * 0.5;
	vec2 c = floor(q);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = c + vec2(float(x), float(y));
			vec2 o = fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(g + o - q);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	float seam = 1.0 - smoothstep(0.02, 0.2, d2 - d1);
	vec3 meat = mix(vec3(0.085, 0.005, 0.005), vec3(0.20, 0.015, 0.012), cloud);
	meat = mix(meat, vec3(0.22, 0.045, 0.035), seam * 0.35);
	float edge = 0.88 + (cloud - 0.5) * 0.16;
	float fat = smoothstep(edge - 0.10, edge - 0.03, r) * (1.0 - smoothstep(edge, edge + 0.06, r));
	meat = mix(meat, vec3(0.30, 0.11, 0.06), fat * 0.4);
	// bone: a pale ring round dark marrow
	float br = r + (fine - 0.5) * 0.03;
	float bone = 1.0 - smoothstep(0.235, 0.26, br);
	float marrow = 1.0 - smoothstep(0.12, 0.15, br);
	vec3 bc = mix(vec3(0.34, 0.20, 0.13), vec3(0.09, 0.008, 0.006), marrow);
	// blood over everything, thickest low and at the edge
	float wash = smoothstep(0.34, 0.62, cloud * 0.7 + fine * 0.2 + r * 0.22);
	vec3 col = mix(meat, bc, bone);
	col = mix(col, vec3(0.06, 0.002, 0.002), wash * mix(0.85, 0.6, bone));
	vec3 old = mix(vec3(0.36, 0.31, 0.24), vec3(0.06, 0.05, 0.04), smoothstep(0.35, 0.75, 1.0 - r) * 0.9) * mix(0.7, 1.1, cloud);
	ALBEDO = mix(col, old, dry_bone);
	ROUGHNESS = mix(mix(0.5, 0.34, wash), 0.9, dry_bone);
	SPECULAR = 0.3;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dFdx(cloud) * 3.0, dFdy(fine) * 1.5, 0.0, 0.0)).xyz * 0.6);
}
