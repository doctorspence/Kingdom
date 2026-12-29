shader_type spatial;
render_mode cull_disabled;

uniform float deck_y;
varying vec2 grain;
varying float seed;
varying float height;
varying vec3 tint;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 pos = VERTEX * scale;
	vec2 axes = abs(NORMAL.x) > .9 ? pos.zy : (abs(NORMAL.y) > .9 ? pos.xz : pos.xy);
	vec2 span = abs(NORMAL.x) > .9 ? scale.zy : (abs(NORMAL.y) > .9 ? scale.xz : scale.xy);
	grain = span.x > span.y ? axes : axes.yx;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.)).y;
	tint = COLOR.rgb;
	seed = float(INSTANCE_ID) * 4.27;
}

float hash(vec2 p){
	vec3 v = fract(p.xyx * vec3(.113, .137, .119));
	v += dot(v, v.yzx + 17.71);
	return fract((v.x + v.z) * v.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 u = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}

void fragment() {
	vec2 uv = grain + vec2(mod(seed,43.), mod(seed,17.));
	float knot = noise(uv*vec2(1.8,5.0));
	uv.y += .044*knot + .009*sin(uv.x*3.8);
	float veins = noise(uv*vec2(2., 78.));
	float streak = noise(uv*vec2(.65, 14.));
	float wet = 1. - smoothstep(-.3, .5, height - deck_y + streak*.42);
	ALBEDO = tint * (.41 + .32*knot + .52*streak + .44*veins) * (1.-.32*wet);
	ROUGHNESS = clamp(.67 + veins*.26 - wet*.5, .18, 1.);
	SPECULAR = .36;
}
