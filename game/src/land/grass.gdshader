shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying vec3 position;
varying vec3 tint;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 uv = fract(p);
	uv = uv*uv*(3.0-2.0*uv);
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),uv.x),
			mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),uv.x),uv.y);
}

void vertex(){
	position = VERTEX;
	tint = COLOR.rgb;
}

void fragment(){
	vec2 p = position.xz;
	float n = noise(p*1.6)+.60*noise(p*6.4)+.43*noise(p*14.0);
	float detail = noise(p*45.)-.5;
	float earth = smoothstep(1.31,1.73,n);
	vec3 col = mix(tint,vec3(.54,.44,.29),earth*.66);
	float light = smoothstep(.2,.8,noise(p*.32)+.28*noise(p*.6));
	col *= .55+.24*light+.16*n+.21*detail;
	if (!OUTPUT_IS_SRGB) { col = pow(col,vec3(2.2)); }
	ALBEDO = col;
	ROUGHNESS = 1.;
}
