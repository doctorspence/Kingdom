shader_type sky;
uniform float storm : hint_range(0.,1.) = 1.;
float hash(vec2 p){
 vec3 q=fract(p.xyx*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
 vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float folds(vec2 p){
 float value=0.;
 for(int i=0;i<6;i++){
  value+=cloud(p)*exp2(-float(i)-1.);
  p=mat2(vec2(1.74,1.1),vec2(-1.1,1.74))*p;
 }
 return value;
}
void sky(){
 vec3 d=EYEDIR;
 float t=TIME*.027;
 vec2 p=d.xz/(max(d.y,0.)+.18)*2.5+vec2(t,.25*t);
 float warp=folds(p*.73-vec2(t,0.));
 float mass=folds(p+vec2(warp,warp*.52)*1.6);
 float moon=max(0.,dot(d,normalize(vec3(.28,.52,-1.))));
 vec2 s=d.xz/(1.+abs(d.y))*128.;
 float star=smoothstep(.946,1.,hash(floor(s)))*(1.-smoothstep(.015,.19,length(fract(s)-.5)));
 vec3 col=vec3(.007,.003,.032)+star+vec3(.25,.35,.96)*pow(moon,39.)+smoothstep(.9991,.9993,moon)*2.;
 float cover=smoothstep(.39-.13*storm,.64-.12*storm,mass);
 float edge=smoothstep(.28,.43,mass)*(1.-smoothstep(.43,.59,mass));
 vec3 veil=mix(vec3(.022,.016,.065),vec3(.06,.06,.21),pow(moon,7.))*(1.55-mass);
 col=mix(col,veil,cover)+vec3(.25,.32,.68)*edge*(.024+pow(moon,14.));
 COLOR=mix(vec3(.06,.085,.16),col,smoothstep(.0,.36,d.y));
}
