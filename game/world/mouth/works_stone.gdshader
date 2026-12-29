shader_type spatial;
// Quarried stone of the works (tools/gullet_mouth/works_stone.py): carved shape maps, scanned limestone laid round them.
// Works on MultiMesh copies: the normal is turned with each copy's own matrix.

uniform sampler2D carve : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D marks : hint_default_black, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile = 1.7;

varying vec3 op;
varying mat3 turn;
varying vec3 shift;
varying float foot;

void vertex() {
	op = VERTEX;
	turn = mat3(MODEL_MATRIX);
	shift = fract(MODEL_MATRIX[3].xyz * 0.173) * 4.0;
	foot = VERTEX.y;
}

void fragment() {
	vec4 c = texture(carve, UV);
	vec4 k = texture(marks, UV);
	vec3 n = normalize(c.xyz * 2.0 - 1.0);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = (op + shift) / tile;
	vec3 s = texture(grain, p.zy).rgb * w.x + texture(grain, p.xz).rgb * w.y + texture(grain, p.xy).rgb * w.z;
	vec3 wide = texture(grain, (p.xz + p.y) * 0.23).rgb;
	float lum = dot(s, vec3(0.3, 0.6, 0.1));
	vec3 col = mix(vec3(lum), s, 0.35) * tint * (0.75 + 1.3 * wide.g);
	float edge = smoothstep(0.53, 0.75, k.r);
	col *= 1.0 + edge * 0.45;                       // fresh pale breaks
	col *= mix(0.42, 1.0, smoothstep(0.35, 0.95, c.a));
	float up = smoothstep(0.55, 0.95, (turn * n).y / length(turn * n));
	col = mix(col, vec3(0.2, 0.175, 0.14), up * smoothstep(0.04, 0.2, wide.r) * 0.55);        // trodden dust on top
	col = mix(col, col * vec3(0.9, 0.78, 0.62), smoothstep(0.06, 0.3, wide.b) * 0.45);        // brown weathering in patches
	col *= mix(0.55, 1.0, smoothstep(0.0, 0.34, foot + 0.5 * (wide.r - 0.14)));                // damp at the foot
	ALBEDO = col;
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
	AO = c.a;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(turn * n, 0.0)).xyz);
}
