shader_type spatial;
// Broken rubble before the Gullet: the scanned boulders' shapes, half faceted, with the cliff's own scanned stone
// (rock_face_03, Poly Haven, CC0) and its normals laid round them, dusty tops and dark earth round the foot. COLOR: tint.

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;

varying vec3 op;
varying vec3 on;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
varying float above;
varying float up;

void vertex() {
	// in metres, and a different patch of the scan for every stone
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * size + fract(MODEL_MATRIX[3].xyz * 0.37) * 2.7;
	on = normalize(NORMAL / size);
	ax = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	ay = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	az = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
	up = normalize((MODEL_MATRIX * vec4(NORMAL / (size * size), 0.0)).xyz).y;
}

vec2 tilt(vec2 uv) {
	return texture(relief, uv).xy * 2.0 - 1.0;
}

void fragment() {
	vec3 n = normalize(on);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = op / 0.9;
	vec3 g = texture(grain, q.zy).rgb * w.x + texture(grain, q.xz).rgb * w.y + texture(grain, q.xy).rgb * w.z;
	float lum = dot(g, vec3(0.3, 0.55, 0.15));
	// the crag's own grey-brown (rock.gdshader ROCK_LEVEL), the scan giving only its light and dark
	float mean = dot(textureLod(grain, vec2(0.5), 12.0).rgb, vec3(0.3, 0.55, 0.15));
	vec3 col = mix(vec3(lum), g, 0.17) / max(mean, 0.01) * vec3(0.150, 0.137, 0.120) * vec3(0.97, 0.985, 1.0);
	col = max(vec3(0.150, 0.137, 0.120) + (col - vec3(0.150, 0.137, 0.120)) * 1.25, col * 0.4) * COLOR.rgb * 1.15;
	col *= mix(0.85, 1.18, smoothstep(0.35, 0.95, up));
	// dark where it meets the earth (the tint's alpha: the ground line over the stone's own middle)
	col *= mix(0.3, 1.0, smoothstep(-0.01, 0.055, above - (COLOR.a - 0.5)));
	ALBEDO = col * mix(1.0, 0.65, wetness);
	ROUGHNESS = 1.0 - wetness * 0.35;
	SPECULAR = 0.02 + wetness * 0.2;
	vec2 tx = tilt(q.zy);
	vec2 ty = tilt(q.xz);
	vec2 tz = tilt(q.xy);
	n = normalize(n + (vec3(0.0, tx.y, tx.x) * w.x + vec3(ty.x, 0.0, ty.y) * w.y + vec3(tz.x, tz.y, 0.0) * w.z) * 0.8);
	// half the smooth shape, half the broken face
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	face *= sign(dot(face, VIEW) + 0.0001);
	NORMAL = normalize(mix(normalize(ax * n.x + ay * n.y + az * n.z), face, 0.35));
}
