shader_type spatial;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable;
uniform sampler2D mud : source_color, repeat_enable;
uniform sampler2D road : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 n;
void vertex(){
 world=VERTEX;
 n=NORMAL;
 TANGENT=normalize(cross(NORMAL,vec3(0.,0.,1.)));
 BINORMAL=cross(TANGENT,NORMAL);
}
void fragment(){
 vec2 p=world.xz;
 vec3 tint=texture(grass,p*.044).rgb;
 vec3 moss=texture(grass,p*.27).rgb*vec3(.19,.48,.48);
 vec3 earth=texture(mud,p*.36).rgb;
 vec3 ground=mix(earth,moss,smoothstep(1.3,4.0,world.y))*(.52+tint*2.4);
 vec3 cliff=mix(texture(stone,world.zy*.14).rgb,texture(stone,world.xy*.14).rgb,abs(n.z));
 ground=mix(ground,cliff*.65,smoothstep(.07,.28,1.-n.y+tint.g*.25));
 float worn=smoothstep(.15,.91,COLOR.r+earth.r*.73);
 vec2 uv=p*.32+tint.rg*.04;
 ground=mix(ground,earth*1.25,max(COLOR.g,smoothstep(.02,.24,COLOR.r)));
 vec3 blocks=texture(road,uv).rgb*vec3(.34,.44,.47);
 ALBEDO=mix(ground,blocks*(.65+2.*tint.g),worn);
 NORMAL_MAP=mix(vec3(.5,.5,1.),texture(relief,uv).rgb,worn);
 NORMAL_MAP_DEPTH=.87;
 ROUGHNESS=mix(.83,.32+.22*tint.g,worn);
}
