shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, blend_mix;
// Fog with real depth that rolls over the ground (game/world/ground_fog.gd). One picture-wide pass: for every pixel
// it walks along the line of sight and gathers the fog it meets, so the fog has a rounded, billowing top, thickens
// with distance, wraps round trees and bodies, and is lit by the sun or moon and by nearby fires.
// Two layers on different winds: a heavy blanket that hugs the land and pools in hollows, and thin torn veils above.
// Slides are fractions of a tile, so the noise may only be read at whole multiples of them, or it jumps at midnight.

const int STEPS = 40;
const int LIGHTS = 8;

uniform sampler2D ground : repeat_disable, filter_linear;  // height of the land (world metres), how much fog may lie there
uniform sampler2D valley : repeat_disable, filter_linear;  // the same, blurred wide: land below it is a hollow
uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler3D billow : repeat_enable, filter_linear;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 area;  // west edge, north edge, width, depth (world metres)
uniform vec2 slide_low;
uniform vec2 slide_high;
uniform vec2 slide_bank;
uniform vec2 churn;  // how far the billows have turned over (blanket, veils)
uniform float highest = 1000.0;  // highest land within reach
uniform float thickness = 0.08;  // how much of the light a metre of the thickest fog stops
uniform float reach = 130.0;
uniform vec3 colour_lit : source_color = vec3(0.6);
uniform vec3 colour_shade : source_color = vec3(0.3);
uniform vec3 glow;       // sun or moon, added when you look towards it (linear)
uniform vec3 to_light = vec3(0.0, 1.0, 0.0);
uniform vec3 air_colour;  // the zone's own haze (linear), which the fog fades into far off
uniform float air_density = 0.0;
uniform vec4 fire_at[LIGHTS];  // place, reach
uniform vec3 fire_colour[LIGHTS];
uniform int fires = 0;
uniform vec3 body;   // where you stand, and where you were a moment ago: the fog parts and closes behind you
uniform vec3 wake;

// These two are also in ground_fog.gd (WINDS).
const float TILE_LOW = 30.0;
const float TILE_HIGH = 44.0;
const float TOP = 5.5;  // no fog higher above the ground than this

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float apart(vec3 p) {
	vec2 along = body.xz - wake.xz;
	vec2 from = p.xz - wake.xz;
	float k = clamp(dot(from, along) / max(dot(along, along), 0.001), 0.0, 1.0);
	float d = length(from - along * k);
	return mix(1.0, smoothstep(0.3, 1.7, d), 0.7 * mix(0.25, 1.0, k) * step(abs(p.y - body.y), 4.0));
}

// How thick the fog is here (0..1), how far below its top, and how high above the ground (metres).
float fog_at(vec3 p, float far, out float under, out float h) {
	under = 0.0;
	vec2 uv = (p.xz - area.xy) / area.zw;
	vec2 land = textureLod(ground, uv, 0.0).rg;
	h = p.y - land.r;
	if (h > TOP || h < -1.5 || land.g < 0.01) {
		return 0.0;
	}
	float hollow = clamp((textureLod(valley, uv, 0.0).r - land.r) / 3.0, -0.4, 1.0);
	float bank = smoothstep(0.32, 0.66, textureLod(noise, p.xz / 150.0 - slide_bank, 0.0).r);
	vec3 q = vec3(p.x / TILE_LOW - slide_low.x, max(h, 0.0) / 15.0 - churn.x, p.z / TILE_LOW - slide_low.y);
	float n = textureLod(billow, q, 0.0).r;
	float fine = mix(textureLod(billow, q * 3.0 + n * 0.12, 0.0).r, 0.5, smoothstep(25.0, 70.0, far));
	float top = (mix(0.7, 2.3, bank) + hollow * 1.6) * (0.15 + 1.5 * n - 0.55 * (fine - 0.3));
	under = max(top - h, 0.0);
	float much = smoothstep(0.0, 0.75, under) * mix(0.45, 1.0, bank);
	float veil = smoothstep(0.9, 1.7, h) * (1.0 - smoothstep(2.4, 4.6, h));
	if (veil > 0.0) {
		vec3 v = vec3(p.x / TILE_HIGH - slide_high.x, h / 12.0 - churn.y, p.z / TILE_HIGH - slide_high.y);
		much += veil * 0.3 * smoothstep(0.52, 0.82, textureLod(billow, v + 0.37, 0.0).r + (fine - 0.5) * 0.25);
	}
	return much * land.g;
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	vec4 e = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(e.xyz / e.w, 0.0)).xyz);
	float seen = v.w > 0.000001 ? length(v.xyz / v.w) : reach;
	float from = 0.6;
	float to = min(seen, reach);
	// Only the part of the line over this zone, and low enough for fog.
	vec2 slope = 1.0 / (dir.xz + vec2(equal(dir.xz, vec2(0.0))) * 0.00001);
	vec2 a = (area.xy - eye.xz) * slope;
	vec2 b = (area.xy + area.zw - eye.xz) * slope;
	from = max(from, max(min(a.x, b.x), min(a.y, b.y)));
	to = min(to, min(max(a.x, b.x), max(a.y, b.y)));
	float roof = highest + TOP - eye.y;
	if (roof > 0.0) {
		to = dir.y > 0.0001 ? min(to, roof / dir.y) : to;
	} else {
		from = dir.y < -0.0001 ? max(from, roof / dir.y) : reach;
	}
	if (to <= from) {
		discard;
	}
	// Each pixel starts a little further along, which hides the steps.
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float forward = pow(max(dot(dir, to_light), 0.0), 5.0);
	float left = 1.0;
	vec3 sum = vec3(0.0);
	float t = from;
	float was_h = 0.0;
	float was_t = 0.0;
	float len = 0.3;
	for (int i = 0; i < STEPS; i++) {
		len = min(len, to - t);
		if (len <= 0.0) {
			break;
		}
		float at = t + len * jitter;
		vec3 p = eye + dir * at;
		float under;
		float h;
		float much = fog_at(p, at, under, h);
		float used = len;
		t += len;
		// The next step: longer far away, but short where the line drops quickly through the fog (onto a hillside),
		// and a leap where it is still well above it.
		float drop = i > 0 ? abs(h - was_h) / max(at - was_t, 0.01) : abs(dir.y);
		was_h = h;
		was_t = at;
		len = min(0.4 + 0.075 * t, 0.45 / max(drop, 0.02));
		len = max(max(len, 0.15 + 0.008 * t), (h - TOP) / (abs(dir.y) + 0.8));
		if (much < 0.002) {
			continue;
		}
		much *= smoothstep(0.8, 5.0, at) * (1.0 - smoothstep(reach * 0.55, reach * 0.95, at)) * apart(p);
		float stopped = 1.0 - exp(-much * thickness * used);
		vec3 c = mix(colour_lit, colour_shade, 1.0 - exp(-under * 1.3)) + glow * forward * exp(-under * 0.8);
		for (int l = 0; l < fires; l++) {
			vec3 d = fire_at[l].xyz - p;
			float near = max(1.0 - dot(d, d) / (fire_at[l].w * fire_at[l].w), 0.0);
			c += fire_colour[l] * near * near;
		}
		c = mix(air_colour, c, exp(-at * air_density));
		sum += c * stopped * left;
		left *= 1.0 - stopped;
		if (left < 0.02) {
			break;
		}
	}
	float solid = 1.0 - left;
	ALBEDO = sum / max(solid, 0.0001);
	ALPHA = solid;
}
