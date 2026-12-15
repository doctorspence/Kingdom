shader_type spatial;
varying vec2 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 float t=TIME;
 vec2 q=p+vec2(sin(p.y*.61+t*.42),cos(p.x*.43-t*.6))*.21;
 vec2 ripples=vec2(sin(dot(q,vec2(2.,5.))+t*1.9)+sin(dot(q,vec2(11.,4.))+t*2.8),
                   cos(dot(q,vec2(-2.,8.))-t*2.1)+sin(q.y*19.+t*3.4));
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(ripples.x*.045,1.,ripples.y*.042));
 float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
 ALBEDO=mix(vec3(.008,.054,.064),vec3(.08,.14,.26),edge);
 ROUGHNESS=.17;
 METALLIC=.3;
}
