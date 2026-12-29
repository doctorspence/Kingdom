shader_type spatial;
// The Gullet's rock, one stone for everything: scanned cliffs keep their own colour and normal maps, the carved backing wears
// rock_face_03 and rock_08 laid by world position; all graded to one brown-grey, with rock_face_03 as fine grain up close, ochre and water stains, dirt in the crevices, pale knocked edges, and dust and a little moss where things settle.

// The grade (linear colour), shared with the ground so rock, stones and earth belong together.
const float ROCK_SATURATION = 0.17;                 // how much of the scan's own colour is left
const vec3 ROCK_TINT = vec3(1.00, 0.98, 0.95);      // then multiplied by this
const float ROCK_CONTRAST = 1.45;                   // about the texture's own mean
const float PALE_SATURATION = 0.15;                 // rock_08, the paler patches
const vec3 PALE_TINT = vec3(1.01, 0.99, 0.95);
const float TILE = 3.3;                             // metres to one repeat of rock_face_03
const float PALE_TILE = 1.9;
const vec3 ROCK_LEVEL = vec3(0.150, 0.137, 0.120);   // the brown-grey every rock's mean colour is brought to (linear)

uniform bool carved = true;
uniform bool scan = false;
uniform sampler2D scan_c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_r : hint_default_white, filter_linear_mipmap;   // r: occlusion, g: roughness
uniform bool holes = false;          // open the way in and the boarded window through this mesh
uniform mat4 to_mouth;
uniform float shade = 1.0;          // the side walls, kept in shadow
uniform sampler2D carve : hint_default_white, filter_linear_mipmap_anisotropic;   // object-space normal, ambient occlusion
uniform sampler2D marks : hint_default_black, filter_linear_mipmap_anisotropic;   // r: worn edges
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_r : hint_default_black, filter_linear_mipmap, repeat_enable;   // r: ambient occlusion, g: roughness
uniform sampler2D pale : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pale_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float detail = 1.0;

varying vec3 wp;
varying vec3 bx;
varying vec3 by;
varying vec3 bz;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bx = normalize(MODEL_MATRIX[0].xyz);
	by = normalize(MODEL_MATRIX[1].xyz);
	bz = normalize(MODEL_MATRIX[2].xyz);
}

vec3 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, vec2(p.z, -p.y)).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, vec2(p.x, -p.y)).rgb * w.z;
}

vec3 tri_data(sampler2D t, vec3 p, vec3 w) {
	return texture(t, vec2(p.z, -p.y)).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, vec2(p.x, -p.y)).rgb * w.z;
}

vec3 grade(vec3 c, vec3 mean, float sat, vec3 tint_c) {
	c = max(mean + (c - mean) * ROCK_CONTRAST, c * 0.3);
	return mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, sat) * tint_c;
}

vec3 bump(vec2 uv, float k, float patch_) {
	vec2 t = (mix(texture(rock_n, uv).xy, texture(pale_n, uv * TILE / PALE_TILE).xy, patch_) * 2.0 - 1.0) * k;
	return vec3(t, sqrt(max(1.0 - dot(t, t), 0.05)));
}

vec3 laid(vec3 p, vec3 n, vec3 w, float k, float patch_) {
	vec3 a = bump(vec2(p.z, -p.y), k, patch_);
	vec3 b = bump(p.xz, k, patch_);
	vec3 c = bump(vec2(p.x, -p.y), k, patch_);
	return normalize(vec3(a.z * n.x, n.y + a.y, n.z + a.x) * w.x
			+ vec3(n.x + b.x, b.z * n.y, n.z - b.y) * w.y
			+ vec3(n.x + c.x, n.y + c.y, c.z * n.z) * w.z);
}

void fragment() {
	if (holes) {
		vec3 q = (to_mouth * vec4(wp, 1.0)).xyz;
		if ((abs(q.x) < 1.76 && q.y < 3.66 && q.z > -9.0) || (abs(q.x - 6.5) < 1.55 && abs(q.y - 8.3) < 1.3 && q.z > -0.4)) {
			discard;
		}
	}
	float far = smoothstep(9.0, 28.0, length(VERTEX));
	vec4 sh = vec4(0.5, 0.5, 1.0, 1.0);
	float edge = 0.0;
	vec3 n;
	if (carved) {
		sh = texture(carve, UV);
		edge = smoothstep(0.56, 0.82, texture(marks, UV).r);
		vec3 o = sh.xyz * 2.0 - 1.0;
		n = normalize(bx * o.x + by * o.y + bz * o.z);
	} else if (scan) {
		vec2 t = (texture(scan_n, UV).xy * 2.0 - 1.0) * 1.2;
		vec3 v = TANGENT * t.x + BINORMAL * t.y + NORMAL * sqrt(max(1.0 - dot(t, t), 0.05));
		n = normalize((INV_VIEW_MATRIX * vec4(v, 0.0)).xyz);
		vec3 arm = texture(scan_r, UV).rgb;
		sh.a = mix(1.0, arm.r, 0.6);
	} else {
		n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p1 = wp / TILE;
	// the second sample is larger and turned, so neither shows its repeat
	vec3 p2 = wp.zxy / 10.7 + vec3(0.37, 0.61, 0.19);
	vec3 mean = textureLod(rock, vec2(0.5), 12.0).rgb;
	vec3 s = tri_data(stains, wp / 9.0, w);
	vec3 col = grade(tri(rock, p1, w), mean, ROCK_SATURATION, ROCK_TINT);
	col *= mix(vec3(1.0), tri(rock, p2, w.zxy) / mean, 0.45);
	float patch_ = smoothstep(0.47, 0.60, texture(stains, vec2(wp.x - wp.z, wp.y * 1.3) / 13.0 + vec2(0.3)).b + (s.r - 0.5) * 0.4);
	vec3 pale_c = grade(tri(pale, wp / PALE_TILE, w), textureLod(pale, vec2(0.5), 12.0).rgb, PALE_SATURATION, PALE_TINT);
	col = mix(col, pale_c, patch_ * 0.85);
	col *= ROCK_LEVEL / max(vec3(dot(grade(mean, mean, ROCK_SATURATION, ROCK_TINT), vec3(0.333))), vec3(0.01)) * 0.98;
	if (scan) {
		vec3 sm = textureLod(scan_c, vec2(0.5), 14.0).rgb;
		vec3 c = grade(texture(scan_c, UV).rgb, sm, ROCK_SATURATION * 0.85, ROCK_TINT);
		c *= ROCK_LEVEL / max(vec3(dot(grade(sm, sm, ROCK_SATURATION * 0.85, ROCK_TINT), vec3(0.333))), vec3(0.01));
		// the near grain: rock_face_03's light and dark, and a little of its colour
		float g = dot(tri(rock, p1, w), vec3(0.333)) / dot(mean, vec3(0.333));
		c *= mix(clamp(g, 0.55, 1.5), 1.0, far);
		c = mix(c, pale_c * 0.75, patch_ * 0.35);
		col = c;
		patch_ = 0.0;
	}
	float grain = clamp(dot(col, vec3(0.33)) * 6.0, 0.3, 1.8);
	float wide = texture(stains, vec2(wp.x + wp.z, wp.y * 1.7) / 31.0).r;
	col *= mix(0.72, 1.28, smoothstep(0.3, 0.7, wide));
	col *= mix(vec3(1.0), vec3(1.30, 1.04, 0.74), smoothstep(0.54, 0.72, s.r) * 0.8);
	float run = texture(stains, vec2((wp.x + wp.z * 0.7) / 6.0, wp.y / 9.0)).g;
	col *= mix(vec3(1.0), vec3(0.42, 0.38, 0.33), smoothstep(0.55, 0.72, run) * (1.0 - abs(n.y)));
	col = mix(col, col * 1.7 + vec3(0.025, 0.022, 0.016), edge * 0.6);
	float hollow = smoothstep(0.88, 0.4, sh.a);
	col *= mix(vec3(1.0), vec3(0.3, 0.24, 0.17), hollow);
	float up = smoothstep(0.55, 0.92, n.y);
	col = mix(col, vec3(0.19, 0.15, 0.10) * (0.6 + grain * 0.55), up * smoothstep(0.3, 0.62, s.b) * 0.65);
	col = mix(col, vec3(0.055, 0.07, 0.022) * (0.5 + grain * 0.8), smoothstep(0.3, 0.8, n.y) * smoothstep(0.56, 0.68, 1.0 - s.b + (s.r - 0.5) * 0.3));
	// earth splashed up the foot
	col = mix(col, vec3(0.085, 0.062, 0.042), smoothstep(1.1, 0.1, wp.y - 12.0 + (s.b - 0.5) * 1.6) * 0.65);
	// the tall crag behind the shelf is darker stone
	col *= mix(1.0, 0.8, smoothstep(5.8, 8.6, wp.y - 12.0 + (s.b - 0.5) * 1.5));
	ALBEDO = col * tint * shade;
	vec3 m = laid(p1, n, w, (scan ? mix(0.75, 0.15, far) : 1.15) * detail, patch_);
	if (!scan) {
		m = laid(wp / 9.4 + vec3(0.21, 0.43, 0.77), m, w, 0.55 * detail, 0.0);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(m, 0.0)).xyz);
	ROUGHNESS = clamp(tri_data(rock_r, p1, w).g + 0.05, 0.0, 1.0);
	SPECULAR = 0.3;
	AO = sh.a * mix(1.0, tri_data(rock_r, p1, w).r, 0.7);
	AO_LIGHT_AFFECT = 0.35;
}
