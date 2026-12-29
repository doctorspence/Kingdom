shader_type spatial;
// Strand hair on layered locks. tex_strands: R = each strand's own lightness, G = how deep it lies in the lock, A = the strands.
// TANGENT runs along the hair. COLOR: r = how open to the light, g = the lock's own shade, b = root to tip.
// The shine is a band across the hair, as on real strands: a white one off the surface and a coloured one from within.
render_mode cull_disabled, depth_prepass_alpha;

uniform sampler2D tex_strands : filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(0.07, 0.036, 0.02);
uniform float shine = 1.0;

varying vec3 along;
varying float shift;
varying float open;
varying float gloss;

void vertex() {
	// the shadow comes from a slightly smaller head of hair, so the outer locks do not blacken each other
	if (IN_SHADOW_PASS) {
		VERTEX -= NORMAL * 0.006;
	}
}

void fragment() {
	vec4 t = texture(tex_strands, UV);
	vec2 px = UV * vec2(textureSize(tex_strands, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = clamp(t.a * (1.0 + mip * 0.13), 0.0, 1.0) * smoothstep(0.0, 0.26, COLOR.b + 0.03);
	open = COLOR.r * mix(0.60, 1.0, t.g);
	vec3 c = tint * mix(0.60, 1.45, t.r) * mix(0.94, 1.06, COLOR.g);
	c = mix(c, c * vec3(1.45, 1.28, 1.10), COLOR.b * COLOR.b * 0.6);	// the sun has bleached the ends
	ALBEDO = c * mix(0.62, 1.0, open);
	gloss = open * smoothstep(0.22, 0.65, COLOR.b);
	along = normalize(TANGENT);
	shift = (t.r - 0.5) * 0.22 + (COLOR.g - 0.5) * 0.05;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.75;
	SPECULAR = 0.12;
	AO = open;
	AO_LIGHT_AFFECT = 0.15;
}

float band(vec3 t, vec3 h, float power) {
	float d = dot(t, h);
	return smoothstep(-1.0, 0.0, d) * pow(max(1.0 - d * d, 0.0), power * 0.5);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = clamp((nl + 0.30) / 1.69, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float lit = clamp(nl * 1.4 + 0.25, 0.0, 1.0) * ATTENUATION * gloss * shine;
	float one = band(normalize(along + NORMAL * (shift - 0.10)), h, 95.0);
	float two = band(normalize(along + NORMAL * (shift + 0.14)), h, 22.0);
	SPECULAR_LIGHT += (vec3(0.040) * one + ALBEDO * 0.75 * two) * lit * LIGHT_COLOR;
	// light from behind glows through the thin outer hair
	SPECULAR_LIGHT += ALBEDO * pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 6.0) * ATTENUATION * open * 0.8 * LIGHT_COLOR;
}
