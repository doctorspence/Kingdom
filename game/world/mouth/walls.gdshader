shader_type spatial;
render_mode cull_back;
// The quarry walls' rock (walls.gd): each scan keeps its own colour and normal maps, graded to the same brown-grey as the mouth's
// crag (rock.gdshader) and the terrain's quarry layer (terrain_pbr.gdshader), with rock_face_03 laid by world position as near grain.

uniform sampler2D scan_c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_r : hint_default_white, filter_linear_mipmap;   // r: occlusion, g: roughness
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float bright = 1.0;   // the north wall stands with its back to the sun
uniform vec3 fire = vec3(0.0, -1000.0, 0.0);   // the campfire: its orange on grey stone looks like paint, so the stone near it is cooler
uniform float fill = 0.0;     // ...and its hollows get a little of their own light, so rock shows in them
global uniform float wetness;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, vec2(p.z, -p.y)).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, vec2(p.x, -p.y)).rgb * w.z;
}

vec3 grade(vec3 c, vec3 mean) {
	c = max(mean + (c - mean) * 1.4, c * 0.3);
	return mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 0.16) * vec3(1.0, 0.98, 0.95);
}

void fragment() {
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 mean = textureLod(scan_c, vec2(0.5), 14.0).rgb;
	vec3 col = grade(texture(scan_c, UV).rgb, mean);
	col *= vec3(0.112, 0.100, 0.086) / max(vec3(dot(grade(mean, mean), vec3(0.333))), vec3(0.01));
	float far = smoothstep(14.0, 34.0, length(VERTEX));
	vec3 rm = textureLod(rock, vec2(0.5), 12.0).rgb;
	float g = dot(tri(rock, wp / 3.3, w), vec3(0.333)) / max(dot(rm, vec3(0.333)), 0.01);
	col *= mix(clamp(g, 0.55, 1.5), 1.0, far);
	vec2 su = vec2(wp.x + wp.y * 0.71, wp.z - wp.y * 0.67);
	float a = texture(noise_tex, su / 23.0).r;
	float b = texture(noise_tex, su / 9.0 + vec2(0.41, 0.13)).r;
	col *= mix(0.68, 1.18, smoothstep(0.3, 0.7, a));
	col *= COLOR.rgb * bright;   // the wedge holes of the cut faces
	col *= mix(vec3(1.0), vec3(1.18, 1.03, 0.82), smoothstep(0.55, 0.74, b) * 0.8);
	vec3 arm = texture(scan_r, UV).rgb;
	col *= mix(vec3(1.0), vec3(0.4, 0.34, 0.27), smoothstep(0.9, 0.4, arm.r));
	vec2 t = (texture(scan_n, UV).xy * 2.0 - 1.0) * mix(1.0, 0.5, far);
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * sqrt(max(1.0 - dot(t, t), 0.05)));
	float up = dot(normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz), vec3(0.0, 1.0, 0.0));
	// knocked, dusty tops catch the sun; earth splashed up the foot; the high face a little darker
	col = mix(col, vec3(0.115, 0.095, 0.068) * (0.7 + dot(col, vec3(2.0))), smoothstep(0.55, 0.9, up) * 0.55);
	col = mix(col, vec3(0.085, 0.062, 0.042), smoothstep(13.3, 12.1, wp.y + (b - 0.5) * 1.6) * 0.6);
	col *= mix(1.0, 0.82, smoothstep(18.0, 24.0, wp.y + (a - 0.5) * 4.0));
	// round the campfire no stain or earth keeps any colour: the firelight turns it to orange paint
	float by_fire = smoothstep(13.0, 9.0, distance(wp, fire));
	col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * vec3(1.09, 0.98, 0.86), by_fire);
	ALBEDO = col * (1.0 - 0.35 * wetness);
	NORMAL = n;
	ROUGHNESS = clamp(max(arm.g, 0.88) - wetness * 0.35, 0.0, 1.0);
	SPECULAR = 0.12;
	AO = mix(arm.r, 1.0, fill * 5.0);
	EMISSION = ALBEDO * fill * (0.5 + 0.5 * arm.r);
	AO_LIGHT_AFFECT = 0.5;
}
