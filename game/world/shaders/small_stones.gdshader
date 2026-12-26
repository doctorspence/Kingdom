shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, specular_schlick_ggx;
// Small stones (turf_field.gd): half-sunk flints and cobbles on the roads, tracks and bare soil. Looks only: you walk over them.
// VERTEX.xz = where the stone lies, (UV2.x, UV.y, UV2.y) = the point on it, UV.x = rank, COLOR = (facing, size, hue, sunk).

#include "turf_ground.gdshaderinc"

uniform float size = 0.042;   // metres, half the width of an average stone
varying vec3 v_col;
varying float v_up;

void vertex() {
	vec2 root = VERTEX.xz;
	vec3 local = vec3(UV2.x, UV.y, UV2.y);
	vec2 guv = (grid_at(root) + 0.5) / grid_n;
	vec4 raw = textureLod(ground_tex, guv, 0.0);
	vec4 w = ground_mix(root, guv);
	float bed = noise_at(root * 0.09 + vec2(0.52, 0.33)) * 0.6 + noise_at(root * 0.33 + vec2(0.1, 0.8)) * 0.4;
	float verge = smoothstep(0.02, 0.3, raw.b) * (1.0 - smoothstep(0.45, 0.95, raw.b));   // kicked to the sides of the road
	float keep = clamp(w.z * (0.12 + 0.75 * smoothstep(0.46, 0.64, bed)) + 0.55 * verge * smoothstep(0.4, 0.58, bed)
			+ w.y * 0.45 * smoothstep(0.48, 0.66, bed), 0.0, 1.0) * textureLod(keep_tex, guv, 0.0).r;
	float d = distance(root, CAMERA_POSITION_WORLD.xz);
	float grown = grown_at(dens_at(d), keep, UV.x);
	float big = COLOR.g * COLOR.g;
	float s = size * (0.45 + 2.3 * big * big + 0.5 * big) * grown;
	float a = COLOR.r * TAU;
	vec2 p = root + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * local.xz * s;
	vec4 at = ground_at(root);
	at.w -= dot(at.xz, p - root) / at.y;
	VERTEX = vec3(p.x, at.w + 0.047 * smoothstep(0.2, 0.5, raw.b) + s * (local.y - 0.35 * COLOR.a), p.y);
	NORMAL = at.xyz;
	v_up = local.y;
	vec3 c = mix(vec3(0.06, 0.054, 0.045), vec3(0.13, 0.121, 0.102), COLOR.b);
	c = mix(c, vec3(0.062, 0.049, 0.035), 0.55 * fract(COLOR.b * 7.0));   // earth-stained
	v_col = c * (1.0 - 0.45 * wetness);
}

void fragment() {
	vec3 flat_n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));   // chipped faces
	NORMAL = dot(flat_n, VIEW) < 0.0 ? -flat_n : flat_n;
	ALBEDO = v_col * mix(0.35, 1.0, smoothstep(-0.05, 0.45, v_up));   // soil at the foot
	ROUGHNESS = mix(0.82, 0.32, wetness);
	SPECULAR = mix(0.2, 0.45, wetness);
}
