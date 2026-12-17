shader_type spatial;
// Small blood marks where drops land (one MultiMesh for all of them). Custom data:
// x = when it lands (seconds, blood_fx.gd's clock), y = which picture (0-31), z = random.
// Wet and bright when it lands, dull and brown as it dries, gone at the end.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;

uniform sampler2D drops_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D drops_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float life = 180.0;
varying flat vec3 v_data;

void vertex() {
	v_data = INSTANCE_CUSTOM.xyz;
	float age = now - v_data.x;
	if (age < 0.0 || age > life) {
		VERTEX = vec3(0.0);
	} else {
		VERTEX *= mix(0.55, 1.0, smoothstep(0.0, 0.07, age));  // it hits and spreads
	}
	float cell = floor(v_data.y + 0.5);
	UV = (UV + vec2(mod(cell, 8.0), floor(cell / 8.0))) / vec2(8.0, 4.0);
	// Drawn as if a few cm nearer, so uneven paving and cobbles don't swallow it.
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 near = PROJECTION_MATRIX * vec4(vp.xyz * (1.0 - min(0.03 / max(length(vp.xyz), 0.1), 0.2)), 1.0);
	vec4 here = PROJECTION_MATRIX * vp;
	POSITION = vec4(here.xy, near.z / near.w * here.w, here.w);
}

void fragment() {
	float age = now - v_data.x;
	vec4 c = texture(drops_tex, UV);
	float dry = smoothstep(5.0, 75.0, age);
	ALBEDO = c.rgb * mix(vec3(1.25), vec3(0.55, 0.42, 0.40), dry);
	NORMAL_MAP = texture(drops_normal, UV).rgb;
	ROUGHNESS = mix(0.12, 0.8, dry);
	SPECULAR = 0.5;
	ALPHA = c.a * (1.0 - smoothstep(life - 12.0, life, age));
}
