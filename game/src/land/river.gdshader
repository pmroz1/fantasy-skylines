shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

float ripple(vec2 p) {
	return sin(p.x*3.0+sin(p.y*4.2)) * cos(p.y*8.0+sin(p.x*.62));
}

void fragment() {
	vec2 p = pos.xz;
	float t = TIME * .28;
	float wave = ripple(p*vec2(5.,6.)-t) + ripple(p*vec2(3.,4.)-t*1.6);
	float banks = abs(UV.x*2.0-1.0);
	vec3 deep = vec3(.12,.29,.34);
	vec3 sky = vec3(.29,.49,.56);
	vec3 water = mix(deep,sky,.43+.15*wave+.2*sin(p.y*2.0+sin(p.x)));
	water += vec3(.31,.28,.22)*smoothstep(1.33,1.9,wave);
	water += vec3(.24,.23,.17)*smoothstep(.85,.99,banks+wave*.04);
	if (!OUTPUT_IS_SRGB) {water = pow(water, vec3(2.2));}
	ALBEDO = water;
	ROUGHNESS = .64;
}
