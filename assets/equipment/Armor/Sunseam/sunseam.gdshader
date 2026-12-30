shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D loom_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loom_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loom_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D findings_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D findings_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D findings_orm : filter_linear_mipmap_anisotropic;
instance uniform float grade = 0.0;
instance uniform float tucked = 0.;
instance uniform float dye = 0.0;
instance uniform vec2 trail = vec2(0.);
instance uniform float twist = 0.;
varying float hem;
void vertex() {
    // The tailor marks the mobile part in bind space. All layers share one displacement field.
    hem = clamp((UV2.y-.62)/.59,0.,1.);
    if (tucked>0. && UV2.y>0.) {
        // Under another coat, draw the waist in until it comes clear below the hem.
        float inset = 1.-smoothstep(.59,.87, UV2.y);
        VERTEX.xz -= vec2(VERTEX.x,VERTEX.z-.015)*vec2(.205,.29)*tucked*inset;
    }
    if (UV2.y < 0.) {
        float free_end = UV2.y*UV2.y;
        float sway = sin(3.5*TIME+5.*UV2.y+17.*VERTEX.x);
        VERTEX.x += free_end*(.003*sway+trail.x*.7+twist*.075);
        VERTEX.z += free_end*(.003+.002*sway+.4*abs(trail.y));
    }
    if (hem > 0.) {
        float a=twist*hem*hem;
        VERTEX.xz=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*VERTEX.xz;
        float ripple = sin(TIME*2.6 + VERTEX.x*13. + VERTEX.z*8. + hem*4.);
        float breath = sin(TIME*1.67+VERTEX.z*9.);
        VERTEX.xz += hem*hem*(trail+vec2(.005*breath,.006*ripple)*(1.+min(1.,length(trail)*25.)));
    }
}
void fragment() {
    float m = floor(UV2.x + .5);
    vec3 base;
    vec3 orm;
    vec3 bump;
    float baked = COLOR.a;
    float edge = clamp((COLOR.r-.72)*3.5,0.,1.);
    if (m==1.) {
        vec2 st=UV/.5;
        base=texture(findings_albedo,st).rgb;
        bump=texture(findings_normal,st).rgb;
        orm=texture(findings_orm,st).rgb;
        base *= mix(.58,1.28,edge)*mix(1.,.71,grade*.25);
        orm.g -= .07*edge;
    } else {
        // Coarse homespun through fine broadcloth. Keep the same plain cut at every grade.
        vec2 st = UV / mix(.54,.36,grade*.25);
        base=texture(loom_albedo,st).rgb;
        bump=texture(loom_normal,st).rgb;
        orm=texture(loom_orm,st).rgb;
        vec3 cloth = vec3(1.);
        if (dye>.5) {
            cloth=dye>1.5 ? vec3(5.7,.48,.32) : vec3(3.65,1.46,1.10);
        }
        if (m==4.) cloth *= vec3(.38,.35,.42);
        if (m==5.) cloth = vec3(16.,5.5,2.95);
        if (m==7.) cloth *= vec3(1.72,1.45,1.34);
        if (m!=5. && dye<.5) {
            if(grade<.5) cloth*=vec3(2.06,1.05,.87);
            if(grade>1.5 && grade<2.5) cloth*=vec3(.84,.9,.93);
            if(grade>2.5) cloth*=vec3(.63,.68,.86);
            if(grade>3.5) cloth*=vec3(.86,1.18,1.06);
        }
        base*=cloth;
        // Dirt wicks up from the boot line and collects in the low folds.
        float mud=smoothstep(.68,1.,hem)*(1.1-.45*baked);
        base=mix(base,base.b*vec3(.58,.4,.28),mud*.73);
        base=mix(base,base+vec3(.016,.013,.008),edge*.25);
        orm.g-=.025*grade;
        RIM=.115;
        RIM_TINT=.76;
    }
    ALBEDO=base*pow(max(COLOR.rgb,vec3(.15)),vec3(1.5))*mix(.55,1.,baked);
    AO=orm.r*baked;
    AO_LIGHT_AFFECT=.27;
    ROUGHNESS=clamp(orm.g,.24,.98);
    METALLIC=orm.b;
    NORMAL_MAP=bump;
    NORMAL_MAP_DEPTH=m==1. ? .85 : mix(1.,.71,grade*.25);
    if (!FRONT_FACING) { NORMAL=-NORMAL; BINORMAL=-BINORMAL; }
}
