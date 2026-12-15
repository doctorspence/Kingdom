shader_type spatial;
uniform sampler2D grass : source_color, repeat_enable;
uniform sampler2D stone : source_color, repeat_enable;
uniform sampler2D mud : source_color, repeat_enable;
uniform sampler2D road : source_color, repeat_enable;
varying vec3 world;
varying vec3 n;
void vertex(){
 world=VERTEX;
 n=NORMAL;
}
void fragment(){
 vec2 p=world.xz;
 vec3 moss=texture(grass,p*.27).rgb*vec3(.24,.54,.52);
 vec3 earth=texture(mud,p*.36).rgb;
 vec3 tint=texture(grass,p*.044).rgb;
 vec3 ground=mix(earth,moss,smoothstep(1.3,4.0,world.y))*(.64+tint*2.0);
 vec3 cliff=mix(texture(stone,world.zy*.14).rgb,texture(stone,world.xy*.14).rgb,abs(n.z));
 ground=mix(ground,cliff*.74,smoothstep(.1,.32,1.-n.y+tint.g*.25));
 ground=mix(ground,earth*1.5,COLOR.g);
 ground=mix(ground,texture(road,p*.25).rgb*.51,COLOR.r);
 ALBEDO=ground;
 ROUGHNESS=mix(.82,.43,COLOR.r);
}

