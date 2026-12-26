// Shared by the three things that lie or grow on the ground around you (turf_field.gd): filler grass, fallen leaves and
// small stones. All of it is read from the terrain's own 1 m grid, so it sits exactly on the ground that is drawn.

uniform sampler2D height_tex : filter_nearest, repeat_disable;   // metres, one texel per grid point
uniform sampler2D ground_tex : filter_linear, repeat_disable;    // the terrain's vertex colours: grass, mud, road, rock
uniform sampler2D extra_tex : filter_linear, repeat_disable;     // r = leaf litter
uniform sampler2D keep_tex : filter_linear, repeat_disable, hint_default_white;   // r: 0 = paved or indoors, g: 0 = also no weeds (field, river)
uniform float cell = 1.0;
uniform float grid_n = 365.0;
uniform vec3 zone_at = vec3(0.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;   // the terrain material's own
uniform vec4 thin = vec4(9.0, 17.0, 34.0, 50.0);   // distances: all pieces, `share.x` of them, `share.y`, none
uniform vec2 share = vec2(0.34, 0.1);
global uniform float wetness;

float noise_at(vec2 p) { return textureLod(noise_tex, p, 0.0).r; }
float ground_h(ivec2 c) { return texelFetch(height_tex, c, 0).r; }
vec2 grid_at(vec2 p) { return clamp((p - zone_at.xz) / cell + (grid_n - 1.0) * 0.5, vec2(0.0), vec2(grid_n - 1.001)); }

// Height on the very triangle that is drawn there (xyz = the soft slope as a normal, w = height).
vec4 ground_at(vec2 p) {
	vec2 g = grid_at(p);
	ivec2 c = ivec2(g);
	vec2 f = g - vec2(c);
	float h00 = ground_h(c);
	float h10 = ground_h(c + ivec2(1, 0));
	float h01 = ground_h(c + ivec2(0, 1));
	float h11 = ground_h(c + ivec2(1, 1));
	vec2 grad = f.x > f.y ? vec2(h10 - h00, h11 - h10) : vec2(h11 - h01, h01 - h00);
	vec2 soft = mix(vec2(h10 - h00, h01 - h00), vec2(h11 - h01, h11 - h10), 0.5);
	return vec4(normalize(vec3(-soft.x / cell, 1.0, -soft.y / cell)), h00 + f.x * grad.x + f.y * grad.y + zone_at.y);
}

// How much of each ground type is drawn here: the same sums as terrain_pbr.gdshader.
vec4 ground_mix(vec2 p, vec2 guv) {
	float n2 = noise_at(p * 0.047 + vec2(0.31, 0.7));
	float n3 = noise_at(p * 0.21 + vec2(0.6, 0.2));
	vec4 w = textureLod(ground_tex, guv, 0.0);
	w = max(w * (0.55 + 0.9 * vec4(n2, n3, n2 * 0.5 + n3 * 0.5, 0.5 + 0.5 * n3)), vec4(0.0001));
	w = w * w * w;
	return w / (w.x + w.y + w.z + w.w);
}

// The share of the pieces still standing at this distance.
float dens_at(float d) {
	return d < thin.y ? mix(1.0, share.x, smoothstep(thin.x, thin.y, d))
			: (d < thin.z ? mix(share.x, share.y, smoothstep(thin.y, thin.z, d)) : mix(share.y, 0.0, smoothstep(thin.z, thin.w, d)));
}

// 0 = gone, 1 = full size: pieces shrink away one after another, so nothing pops.
float grown_at(float dens, float keep, float rank) {
	float band = 0.18 * max(dens, 0.06);
	return smoothstep(0.0, band, dens * keep - rank);
}
