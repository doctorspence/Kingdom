shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, skip_vertex_transform;
// Fog that rolls over the ground in sheets (game/world/ground_fog.gd). A flat grid round the camera, drawn once
// for every sheet, is laid over the land by the ground picture; three layers of three sheets each. Each layer is
// torn by noise that slides on the wind at its own pace; its outer sheets keep only the thickest parts, so the
// wisps look rounded, and there is clear air between one layer and the next.
// skip_vertex_transform: vertex() already hands over VERTEX as the camera sees it. Without it the engine moves it a second
// time, the fades below go by a wrong place, and the fog jumps every time the grid follows the camera one cell.

uniform sampler2D ground : repeat_disable, filter_linear;  // height of the land (world metres), how much fog may lie there
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 area;  // west edge, north edge, width, depth (world metres)
uniform vec2 slide_low;  // how far each layer has blown, in tiles of the noise
uniform vec2 slide_mid;
uniform vec2 slide_high;
uniform vec2 slide_bank;
uniform float thickness = 1.0;
uniform float reach = 85.0;
uniform vec3 colour : source_color = vec3(0.6);

const float AT[3] = {0.35, 1.1, 1.95};      // height of each layer above the ground
const float TILE[3] = {34.0, 46.0, 62.0};  // metres one tile of its noise covers (ground_fog.gd has the same)
const float WEIGHT[3] = {1.0, 0.75, 0.5};
const float TORN[3] = {0.40, 0.47, 0.52};

varying vec3 at_world;
varying float may;
varying flat int layer;
varying flat float off;

void vertex() {
	layer = INSTANCE_ID / 3;
	off = float(INSTANCE_ID % 3) - 1.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = (w.xz - area.xy) / area.zw;
	vec2 land = textureLod(ground, uv, 0.0).rg;
	may = land.g;
	// The whole layer heaves slowly as it goes, so it rolls instead of lying flat.
	float heave = textureLod(noise, w.xz / 60.0 - slide_bank * 2.0, 0.0).r - 0.5;
	w.y = land.r + AT[layer] + off * 0.27 + heave * (0.8 + 0.3 * float(layer));
	at_world = w;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 p = at_world.xz;
	vec2 inside = (p - area.xy) / area.zw;
	if (inside.x < 0.0 || inside.y < 0.0 || inside.x > 1.0 || inside.y > 1.0) {
		discard;
	}
	vec2 slide = layer == 0 ? slide_low : (layer == 1 ? slide_mid : slide_high);
	vec2 uv = p / TILE[layer] - slide;
	// The big shapes, stretched and curled by a slower noise; then ragged edges that blow through them faster.
	float curl = texture(noise, p / TILE[layer] * 0.5 - slide + 0.13).r - 0.5;
	float big = texture(noise, uv + curl * 0.35).r;
	float small = texture(noise, uv * 3.0 - slide * 2.0 + curl * 0.6).r;
	float torn = TORN[layer] + abs(off) * 0.07;
	float shape = smoothstep(torn, torn + 0.3, big * 0.78 + small * 0.22);
	float bank = smoothstep(0.34, 0.6, texture(noise, p / 150.0 - slide_bank).r);
	float a = shape * mix(0.3, 1.0, bank) * WEIGHT[layer] * may;

	float far = length(VERTEX);
	a *= 1.0 - smoothstep(reach * 0.55, reach, far);
	// No hard line where a sheet meets the ground, a wall or a body, or where the camera is in it.
	float d = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	a *= smoothstep(0.0, 1.1, VERTEX.z - behind.z / behind.w);
	a *= smoothstep(1.0, 7.0, far) * smoothstep(0.1, 1.1, abs(CAMERA_POSITION_WORLD.y - at_world.y));
	// Close by, a sheet above your eyes would hang in the sky; far off it lies on a hill.
	a *= mix(1.0, smoothstep(8.0, 45.0, far), step(CAMERA_POSITION_WORLD.y, at_world.y));
	ALBEDO = colour;
	ALPHA = clamp(a * thickness, 0.0, 1.0);
}
