shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Filler grass (turf_field.gd): thousands of short blades that carpet the green ground between the tall tufts. Each
// blade stands itself on the ground here, on the graphics card:
//   height and ground type come from the terrain's own 1 m grid, so it grows exactly where the ground is painted green
//   its colour is the ground's colour under it (dark at the root, lighter at the tip), so it never looks stuck on
//   further away there are fewer blades and each is wider; a blade shrinks away before its patch swaps to a lighter mesh
// Blade data: VERTEX.xz = root, VERTEX.y = 0 root .. 1 tip, UV = (side -1..1, rank 0..1: high ranks go first),
// COLOR = (facing, height, hue, lean).

#include "turf_ground.gdshaderinc"

// The terrain material's own textures and numbers (copied by turf_field.gd).
uniform sampler2D grass_c : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D moss_c : source_color, repeat_enable, filter_linear_mipmap;
uniform float grass_scale = 0.22;
uniform vec3 grass_tint : source_color = vec3(0.42, 0.45, 0.39);

uniform sampler2D soil_tex : source_color, filter_linear, repeat_disable;   // the ground's colour, where it isn't the two above ...
uniform float soil_known = 0.0;    // ... 1 = use it (Blackthorn Vale)
uniform float tall = 0.125;        // metres, an average blade
uniform float wide = 0.0085;       // metres, half the width at the root
uniform vec3 tip_tint : source_color = vec3(0.19, 0.215, 0.15);   // the tall grass's tips, so the two belong together
uniform vec3 dry_tint = vec3(1.5, 1.22, 0.7);   // what the tips of dry, thin patches are multiplied by
uniform float sway = 0.03;
uniform vec4 feet[8];              // xyz = a body standing in the grass, w = how wide it presses the blades down
uniform int feet_count = 0;

varying vec3 v_col;
varying vec3 v_nrm;

void vertex() {
	vec2 root = VERTEX.xz;
	float t = VERTEX.y;
	float side = UV.x;
	float rank = UV.y;
	float facing = COLOR.r * TAU;
	vec2 out_dir = normalize(mat2(MODEL_MATRIX[0].xz, MODEL_MATRIX[2].xz) * vec2(cos(facing), sin(facing)));

	vec4 at = ground_at(root);
	vec3 up = at.xyz;
	float y = at.w;
	vec2 guv = (grid_at(root) + 0.5) / grid_n;
	vec4 w = ground_mix(root, guv);
	float n1 = noise_at(root * 0.011);
	float litter = clamp(textureLod(extra_tex, guv, 0.0).r * (0.7 + 0.6 * noise_at(root * 0.21 + vec2(0.6, 0.2))), 0.0, 1.0);
	vec2 open = textureLod(keep_tex, guv, 0.0).rg;
	float keep = smoothstep(0.05, 0.5, w.x) * (1.0 - 0.72 * litter) * open.r;

	// Patches a few metres across: cropped, thick, thin and rank, so it never reads as a lawn.
	float patch_a = noise_at(root * 0.031 + vec2(0.13, 0.57));
	float patch_b = noise_at(root * 0.13 + vec2(0.71, 0.09));
	float lush = smoothstep(0.3, 0.7, patch_a * 0.6 + patch_b * 0.4);
	keep *= mix(0.68, 1.0, smoothstep(0.28, 0.5, patch_b));
	// Trodden soil in the yards: a few thin, short patches.
	float yard = w.y * open.r * open.g * (0.1 + 0.42 * smoothstep(0.42, 0.66, patch_b)) * (1.0 - litter);
	float worn = clamp(yard - keep, 0.0, 1.0);
	keep = max(keep, yard);

	// Fewer, wider blades with distance.
	float d = distance(root, CAMERA_POSITION_WORLD.xz);
	float dens = dens_at(d);
	float grown = grown_at(dens, keep, rank);
	float far = smoothstep(thin.x, thin.w, d);
	float fat = min(1.0 / max(sqrt(dens), 0.22), 4.0) * (1.0 + 1.6 * far);

	// Mostly short, with ragged taller clumps that lead up to the big tufts.
	float height = tall * (mix(0.45, 1.35, COLOR.g) + 1.5 * smoothstep(0.76, 1.0, COLOR.g)) * mix(0.6, 1.45, lush) * mix(0.55, 1.0, smoothstep(0.1, 0.6, keep)) * mix(1.0, 1.25, far);
	height *= grown;

	// Wind: the same travelling gusts as the tall grass (grass.gdshader).
	float wave = sin(TIME * 1.3 - dot(root, vec2(0.21, 0.13)) * 1.6) * 0.5 + 0.5;
	float flutter = sin(TIME * 3.1 + root.x * 1.7 + root.y * 1.3 + COLOR.b * 6.0);
	vec2 bend = out_dir * mix(0.15, 0.95, COLOR.a) * height;
	bend += normalize(vec2(0.8, 0.45)) * (wave * 0.8 + 0.2 + 0.25 * flutter) * sway * height / tall;

	// Boots, paws and bodies press the blades down and outward.
	float press = 0.0;
	for (int i = 0; i < feet_count; i++) {
		vec2 away = root - feet[i].xz;
		float gone = length(away) / feet[i].w;
		float p = (1.0 - smoothstep(0.35, 1.0, gone)) * (1.0 - smoothstep(0.3, 0.9, abs(y - feet[i].y)));
		bend += away / max(length(away), 0.01) * p * height * 0.9;
		press = max(press, p);
	}
	height *= 1.0 - 0.72 * press;

	// The blade turns part-way to the camera, so it is never seen edge-on.
	vec3 to_cam = CAMERA_POSITION_WORLD - vec3(root.x, y, root.y);
	vec2 across = normalize(vec2(to_cam.z, -to_cam.x) + vec2(0.0001));
	vec2 flat_side = vec2(-out_dir.y, out_dir.x);
	flat_side *= dot(flat_side, across) < 0.0 ? -1.0 : 1.0;
	vec2 s = normalize(mix(flat_side, across, 0.55));

	float half_w = wide * fat * mix(1.15, 0.7, COLOR.g) * grown * (1.0 - 0.35 * t);
	vec3 p = vec3(root.x, y - 0.012, root.y);
	p.xz += s * side * half_w + bend * t * t;
	p += up * height * t;
	VERTEX = p;

	// Colour: the ground's own green here, a soft shadow at the root, the tall grass's grey-green toward the tip.
	vec3 grass = textureLod(grass_c, root * grass_scale, 3.5).rgb;
	vec3 moss = textureLod(moss_c, root * grass_scale * 1.3, 3.5).rgb;
	vec3 ground = mix(grass, moss, smoothstep(0.52, 0.72, n1) * 0.85) * grass_tint;
	ground = mix(ground, textureLod(soil_tex, guv, 0.0).rgb, soil_known) * (0.8 + 0.4 * n1);
	float hue = COLOR.b - 0.5;
	vec3 tip = mix(ground * 2.2, tip_tint, 0.38) * (1.0 + 0.6 * hue);
	tip = mix(tip, tip * dry_tint, clamp((0.45 - lush) * 1.4 + hue * 0.7 + worn, 0.0, 0.7));   // thin patches are drier
	vec3 blade = mix(ground * mix(0.85, 0.4, smoothstep(0.35, 0.9, keep)), tip, t * t * 0.55 + t * 0.45);
	blade = mix(blade, ground * mix(0.9, 1.25, t), 0.75 * far);   // and melts into the ground far off
	v_col = blade * (1.0 - 0.52 * wetness);
	v_nrm = normalize(up + vec3(bend.x, 0.0, bend.y) * (1.0 - far) * 2.0 + vec3(s.x, 0.0, s.y) * side * 0.25 * (1.0 - far));
	NORMAL = up;
}

void fragment() {
	ALBEDO = v_col;
	NORMAL = normalize((VIEW_MATRIX * vec4(v_nrm, 0.0)).xyz);   // lit like the ground on both faces
	ROUGHNESS = mix(0.9, 0.55, wetness);
	SPECULAR = 0.06;
}
