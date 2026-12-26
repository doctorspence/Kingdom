shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Fallen leaves (turf_field.gd): single leaves lying on the ground under the trees, thick where the terrain has leaf litter.
// VERTEX.xz = where the leaf lies, UV2 = the point on the leaf (-0.5..0.5, 0..1), UV.x = rank, COLOR = (facing, size, hue, tilt).

#include "turf_ground.gdshaderinc"

uniform float size = 0.075;   // metres, an average leaf
varying vec3 v_col;
varying vec3 v_nrm;

void vertex() {
	vec2 root = VERTEX.xz;
	vec2 leaf = UV2;
	vec2 guv = (grid_at(root) + 0.5) / grid_n;
	vec4 w = ground_mix(root, guv);
	float litter = textureLod(extra_tex, guv, 0.0).r;
	float drift = noise_at(root * 0.13 + vec2(0.23, 0.61));
	float fine = noise_at(root * 0.41 + vec2(0.4, 0.15));
	// They gather in drifts, and lie thinner on the road.
	float keep = litter * mix(0.2, 1.0, smoothstep(0.34, 0.6, drift * 0.65 + fine * 0.35)) * (1.0 - 0.75 * w.z) * (1.0 - w.w)
			* textureLod(keep_tex, guv, 0.0).r;
	float d = distance(root, CAMERA_POSITION_WORLD.xz);
	float dens = dens_at(d);
	float grown = grown_at(dens, keep, UV.x);
	float s = size * mix(0.55, 1.5, COLOR.g) * grown * min(1.0 / sqrt(max(dens, 0.1)), 1.8);

	float a = COLOR.r * TAU;
	vec2 along = vec2(cos(a), sin(a));
	vec2 across = vec2(-along.y, along.x);
	vec2 p = root + (along * (leaf.y - 0.5) + across * leaf.x) * s;
	vec4 at = ground_at(p);
	float road = smoothstep(0.2, 0.5, textureLod(ground_tex, guv, 0.0).b);
	// One edge props up on the grass, and the sides curl.
	float tilt = (COLOR.a - 0.4) * 0.5;
	float curl = 0.32 * abs(leaf.x) * COLOR.b;
	float lift = 0.006 + 0.04 * road + 0.016 * COLOR.a * (1.0 - road);
	VERTEX = vec3(p.x, at.w + lift + s * (max(tilt * (leaf.y - 0.2), -0.1) + curl), p.y);
	v_nrm = normalize(at.xyz - vec3(along.x, 0.0, along.y) * tilt * 0.7 - vec3(across.x, 0.0, across.y) * sign(leaf.x) * 0.3 * COLOR.b);
	NORMAL = at.xyz;

	float h = COLOR.b;
	vec3 c = h < 0.38 ? vec3(0.085, 0.056, 0.03) : (h < 0.66 ? vec3(0.052, 0.036, 0.023) : (h < 0.88 ? vec3(0.105, 0.052, 0.021) : vec3(0.1, 0.076, 0.026)));
	c *= 0.75 + 0.55 * fract(h * 17.0 + COLOR.g * 5.0);
	c *= 0.8 + 0.35 * leaf.y;                                   // darker at the stalk
	v_col = c * (1.0 - 0.5 * wetness);
}

void fragment() {
	ALBEDO = v_col;
	NORMAL = normalize((VIEW_MATRIX * vec4(v_nrm, 0.0)).xyz);
	ROUGHNESS = mix(0.85, 0.35, wetness);
	SPECULAR = mix(0.12, 0.35, wetness);
}
