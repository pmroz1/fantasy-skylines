shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec2 location;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex() {location=VERTEX.xz;}
void fragment(){
	vec2 p = location*vec2(8.,13.);
	p.x += floor(p.y)*.5;
	p += .05*sin(p.yx*2.7);
	float stone = hash(floor(p));
	vec2 f = abs(fract(p)-.5);
	float mortar = smoothstep(.34,.52,max(f.x,f.y));
	float wear = hash(floor(location*90.));
	vec3 col = mix(vec3(.48,.395,.32),vec3(.69,.60,.46),stone);
	col *= 1.0-mortar*.22+wear*.11;
	if (!OUTPUT_IS_SRGB) { col = pow(col,vec3(2.2)); }
	ALBEDO = col;
	ROUGHNESS = 1.;
}
