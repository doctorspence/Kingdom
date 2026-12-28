shader_type spatial;
render_mode cull_disabled;
// The Throne Hall's painted windows from inside (tools/keep/pieces/light_windows.py). The picture's colour is what the glass lets through, its alpha
// the lead, the iron and the paint. keep_daylight.gd sets `light` (what stands behind the glass) from the sun; at night only the fires glint on it.

uniform sampler2D glass : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D haze : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 light = vec3(1.0);        // the sky behind this window
uniform vec3 sun = vec3(0.0);          // the sun's own colour when it stands on this side
uniform vec3 ray = vec3(-0.7, -0.6, 0.3);   // the way it shines

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 g = texture(glass, UV);
	float solid = g.a;
	vec2 px = vec2(1.0 / 768.0, 1.0 / 3156.0) * 1.5;
	vec2 rise = vec2(texture(glass, UV + vec2(px.x, 0.0)).a - texture(glass, UV - vec2(px.x, 0.0)).a, texture(glass, UV + vec2(0.0, px.y)).a - texture(glass, UV - vec2(0.0, px.y)).a);
	vec2 uneven = texture(haze, UV * vec2(2.0, 8.2)).rg - 0.5;
	float wave = texture(haze, UV * vec2(5.0, 20.5) + 0.37).r - 0.5;
	vec3 view = normalize(wp - CAMERA_POSITION_WORLD);
	// Clouds and brightness of the sky behind, then the sun itself, softened by the thick glass, where you look toward it.
	float sky = 0.82 + 0.75 * (texture(haze, UV * vec2(0.18, 0.75) + vec2(TIME * 0.0015, 0.1)).r - 0.5) + 0.22 * UV.y * -1.0 + 0.11;
	float toward = pow(clamp(dot(view, -ray), 0.0, 1.0), 10.0);
	vec3 back = light * sky + sun * (0.85 + 1.2 * toward);
	vec3 col = g.rgb * (1.0 + 0.35 * wave);
	ALBEDO = mix(col * 0.10 + 0.004, vec3(0.030, 0.029, 0.028), solid);
	EMISSION = col * (1.0 - solid) * back;
	ROUGHNESS = mix(0.16, 0.62, solid);
	SPECULAR = 0.5;
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL.x == 0.0 && NORMAL.y == 0.0 ? vec3(0.0, 0.0, 1.0) : (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
	vec3 bend = t * (-rise.x * 0.9 + uneven.x * 0.5 * (1.0 - solid)) + vec3(0.0, 1.0, 0.0) * (rise.y * 0.9 + wave * 0.45 * (1.0 - solid));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bend, 0.0)).xyz);
}
