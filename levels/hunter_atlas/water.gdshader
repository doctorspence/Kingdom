shader_type spatial;

uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec2 p;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}

void fragment(){
	vec2 drift=vec2(.009,-.004)*TIME;
	vec2 broad=texture(waves,p*vec2(.033,.062)+drift).rg*2.0-1.0;
	vec2 fine=texture(waves,p.yx*vec2(.12,.078)-drift.yx+broad*.006).gr*2.0-1.0;
	vec2 tilt=(broad*.16+fine*.085)*(1.0-smoothstep(20.0,95.0,length(VERTEX)));
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(tilt.x,1.0,tilt.y));
	float edge=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);

	// Convert the gap along the camera ray to vertical water depth.
	float depth=textureLod(scene_depth,SCREEN_UV,0.0).r;
	vec3 ndc=vec3(SCREEN_UV*2.0-1.0,mix(CLIP_SPACE_FAR,1.0,depth));
	vec4 bed=INV_PROJECTION_MATRIX*vec4(ndc,1.0);
	float water_depth=max(0.0,(VERTEX.z-bed.z/max(.00001,bed.w))/max(.001,VIEW.z)
		*abs((mat3(INV_VIEW_MATRIX)*VIEW).y));
	float deep=smoothstep(.0,1.35,water_depth);
	vec3 body=mix(vec3(.065,.10,.074),vec3(.009,.046,.055),deep);
	ALBEDO=mix(body,vec3(.067,.114,.18),edge);
	ROUGHNESS=.34;
	SPECULAR=.32;
	ALPHA=mix(.08,.98,smoothstep(.0,.74,water_depth));
}
