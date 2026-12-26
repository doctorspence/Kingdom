shader_type spatial;
// Old hand-forged iron for the chests (game/world/chest_models.gd): hammer facets, black fire-scale, rust
// in blooms, dirt, and a dull shine only where it has been rubbed. COLOR tints it (0.17 grey = plain iron).
#include "res://game/world/chest_grime.gdshaderinc"

varying vec3 op;
varying float up;

void vertex() {
	op = VERTEX;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	float px = length(fwidth(op));
	float tint = dot(COLOR.rgb, vec3(0.333)) / 0.167;
	float scale = fbm3(op * 23.0);
	float rust = smoothstep(0.53, 0.76, fbm3(op * 11.0 + 4.0) + (noise3(op * 90.0) - 0.5) * 0.22);
	float speck = mix(noise3(op * 260.0), 0.5, smoothstep(0.002, 0.008, px));
	vec3 iron = mix(vec3(0.018, 0.017, 0.016), vec3(0.058, 0.053, 0.048), scale) * clamp(tint, 0.2, 1.5);
	vec3 rc = mix(vec3(0.024, 0.013, 0.008), vec3(0.072, 0.034, 0.016), speck) * clamp(tint, 0.2, 1.2);
	vec3 col = mix(iron, rc, rust * 0.85);
	// A colour with more red than blue in it (OakCraft.RUSTED) is rusted all over: dull plum brown, orange in the pits.
	float old = smoothstep(0.2, 0.5, (COLOR.r - COLOR.b) / max(COLOR.r, 0.001));
	vec3 crust = mix(vec3(0.105, 0.060, 0.047), vec3(0.205, 0.108, 0.066), scale);
	crust = mix(crust, vec3(0.250, 0.105, 0.040), smoothstep(0.5, 0.72, fbm3(op * 17.0 + 8.0)) * 0.6) * mix(0.7, 1.25, speck);
	col = mix(col, crust * clamp(tint, 0.6, 1.4), old);
	rust = max(rust, old * 0.9);
	float dirt = (1.0 - old * 0.6) * smoothstep(0.45, 0.72, fbm3(op * 6.0 + 11.0));
	float dust = smoothstep(0.6, 0.95, up) * smoothstep(0.3, 0.7, fbm3(op * 14.0 + 2.0));
	col = mix(col, vec3(0.022, 0.017, 0.012), dirt * 0.65);
	col = mix(col, vec3(0.085, 0.072, 0.056), dust * 0.35);
	float rubbed = smoothstep(0.62, 0.8, fbm3(op * 8.0 + 29.0)) * (1.0 - rust) * (1.0 - dirt);
	col *= 1.0 + rubbed * 1.3;
	float hole = 1.0 - step(0.35, tint);     // keyholes and slots stay black
	col = mix(col, vec3(0.002), hole);
	ALBEDO = col;
	METALLIC = mix(0.55, 0.05, max(rust, dirt)) * (1.0 - hole);
	ROUGHNESS = clamp(mix(0.55, 0.95, max(rust, dirt * 0.8)) - rubbed * 0.2 + (speck - 0.5) * 0.15, 0.3, 1.0);
	// Hammer marks and pitting: tilt the surface by the slope of a noise field.
	float fade = 1.0 - smoothstep(0.003, 0.01, px);
	vec3 bend = vec3(noise3(op * 45.0), noise3(op * 45.0 + 17.0), noise3(op * 45.0 + 41.0)) - 0.5;
	bend += (vec3(noise3(op * 180.0), noise3(op * 180.0 + 5.0), noise3(op * 180.0 + 9.0)) - 0.5) * (0.3 + rust) * fade;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(bend, 0.0)).xyz * 0.45);
}
