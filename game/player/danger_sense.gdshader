shader_type canvas_item;
// Danger (danger_sense.gd): colour drains and the edges close in, in time with the heart.
// Strong reds keep their colour, so a red (unblockable) attack still reads.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float level : hint_range(0.0, 1.0) = 0.0;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	float red = smoothstep(0.12, 0.35, c.r - max(c.g, c.b));
	c = mix(c, vec3(grey), level * 0.8 * (1.0 - red));
	float edge = smoothstep(0.35, 0.95, length((SCREEN_UV - 0.5) * vec2(1.25, 1.15)));
	c *= 1.0 - edge * level * (0.6 + 0.25 * pulse);
	c.r += edge * level * 0.035 * (0.4 + pulse);
	COLOR = vec4(c, 1.0);
}
