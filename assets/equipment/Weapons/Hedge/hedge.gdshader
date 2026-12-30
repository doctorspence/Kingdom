shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
    vec4 g = texture(grain, UV);
    float iron = step(.4,COLOR.a);
    float horn = step(.8,COLOR.a);
    float fiber = 1.-step(.12,COLOR.a);
    vec3 base = pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.2));
    ALBEDO = base * clamp(1.+(g.r-.58)*mix(.6,2.3,fiber)+(g.a-.53)*.55,.25,1.75);
    ALBEDO *= 1.-.77*horn;
    METALLIC = .78*iron*(1.-horn);
    ROUGHNESS = clamp(.79-.29*iron+(g.a-.53),.32,.95);
    NORMAL_MAP = vec3(clamp(g.gb,vec2(.22),vec2(.78)),1.);
    NORMAL_MAP_DEPTH = mix(.32,.83,fiber);
    float flame = max(0.,1.-abs(UV.y-.27)*5.);
    flame *= flame;
    EMISSION = horn*base*(.38+1.35*flame)*(1.+.06*sin(TIME*5.1)+g.r-.58);
}
