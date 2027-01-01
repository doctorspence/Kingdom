// How living skin takes light, shared by the head (face_skin.gdshader) and the body (body_skin.gdshader).
// Light that enters skin comes out again a little further on, red furthest of all: so red wraps past the edge of the
// shadow and does not see the pores, blue stays where it hit. The shine is one broad, weak layer.

varying vec3 smooth_n;   // the shape without the pores
varying float thin;      // how much light comes through from behind (ears, nostrils, lids)
varying float scatter;   // how far light spreads (less on hands than on the face)

// Dry, matte skin (owner, 2026-12-30: "less shiny"). One place for every face, neck and hand, so they always match.
const float SKIN_SHINE = 0.010;     // how strongly it mirrors a lamp or the sun
const float SKIN_SPECULAR = 0.10;   // the same for the sky and the room around it

float dry_skin(float rough) {   // no spot is glossier than soft cloth, but nose and lips still differ a little from the cheeks
	return mix(rough, 1.0, 0.55);
}

float skin_ggx(float nh, float nl, float nv, float r) {
	float a = r * r;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float k = a * 0.5;
	return a2 / (PI * d * d) * 0.25 / (mix(nl, 1.0, k) * mix(nv, 1.0, k));
}

void skin_light(vec3 n, vec3 v, vec3 l, vec3 light, float att, bool sun, float rough, vec3 albedo, float spec, inout vec3 diffuse, inout vec3 specular) {
	vec3 wrap = vec3(0.20, 0.090, 0.045) * scatter;
	vec3 nl3 = vec3(dot(mix(smooth_n, n, 0.35), l), dot(mix(smooth_n, n, 0.70), l), dot(mix(smooth_n, n, 0.92), l));
	vec3 d = clamp((nl3 + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	vec3 seen = vec3(att);
	if (sun) {   // the edge of a cast shadow bleeds red as well
		seen = mix(vec3(att), vec3(smoothstep(0.0, 0.80, att), att, att * att * 0.3 + att * 0.7), scatter);
	}
	diffuse += d * seen * light / PI;
	float back = pow(clamp(dot(v, -normalize(l + smooth_n * 0.35)), 0.0, 1.0), 2.5) * 0.9 + clamp(-dot(smooth_n, l) + 0.25, 0.0, 1.0) * 0.45;
	diffuse += back * thin * vec3(0.95, 0.20, 0.09) * att * light / PI;
	float nl = clamp(dot(n, l), 0.0, 1.0);
	if (nl > 0.0) {
		vec3 h = normalize(l + v);
		float nh = clamp(dot(n, h), 0.0, 1.0);
		float nv = clamp(dot(n, v), 0.02, 1.0);
		float f = spec + min(1.0, spec * 36.0) * pow(1.0 - clamp(dot(l, h), 0.0, 1.0), 5.0);
		float s = skin_ggx(nh, nl, nv, rough);
		specular += min(s * f * nl, 4.0) * att * light;
	}
}
