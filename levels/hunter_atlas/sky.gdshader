shader_type sky;
float hash(vec2 p){
 vec3 q=fract(p.xyx*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
 vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void sky(){
 vec3 d=EYEDIR;
 vec2 p=d.xz/(max(d.y,0.)+.18)*2.+vec2(TIME*.016,0.);
 float mass=0.;
 for(int i=0;i<6;i++){
  mass+=cloud(p)*exp2(-float(i)-1.);
  p=mat2(vec2(1.74,1.1),vec2(-1.1,1.74))*p;
 }
 float moon=max(0.,dot(d,normalize(vec3(.28,.52,-1.))));
 vec2 s=d.xz/(1.+abs(d.y))*125.;
 float star=smoothstep(.974,1.,hash(floor(s)))*(1.-smoothstep(.015,.17,length(fract(s)-.5)));
 vec3 col=vec3(.009,.007,.042)+star+vec3(.3,.42,.88)*pow(moon,37.)+smoothstep(.9991,.9993,moon)*2.;
 vec3 veil=mix(vec3(.028,.019,.068),vec3(.14,.15,.42),pow(moon,6.))*(1.5-mass);
 col=mix(col,veil,smoothstep(.28,.69,mass));
 COLOR=mix(vec3(.06,.085,.16),col,smoothstep(.0,.38,d.y));
}

