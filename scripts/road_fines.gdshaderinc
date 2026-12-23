// Sharp bits of exposed aggregate, tiny pits and discarded chips. Work in
// metres so the grain and raised paint read consistently on both road meshes.
// xy are normal perturbations. z is brightness and w is paint loss.
vec4 road_fines(vec2 p, float footprint, float shoulder) {
	if (footprint>=0.033) return vec4(0.0);
	vec2 at=vec2(p.x*0.8+p.y*0.6,p.y*0.8-p.x*0.6)*23.7;
	vec2 cell=floor(at);
	float seed=mineral_hash(cell);
	float speck=mineral_hash(cell.yx+31.5);
	vec2 d=fract(at)-0.5+vec2(seed-0.5,speck-0.5)*0.31;
	d.x+=d.y*(seed-0.5)*0.74;
	d.y*=1.0+0.72*speck;
	float radius=0.061+0.18*speck;
	float size=length(d);
	float aa=0.03+min(0.15,footprint*10.0);
	float fade=1.0-smoothstep(0.005,0.031,footprint);
	float stone=(1.0-smoothstep(radius-aa,radius+aa,size))*fade;
	float chip=smoothstep(0.64-shoulder*0.22,0.98,seed);
	float pit=1.0-smoothstep(0.04,0.31,seed);
	vec2 gradient=vec2(0.8*d.x-0.6*d.y,0.6*d.x+0.8*d.y);
	return vec4(gradient*(chip-pit)*stone*0.81,stone*(0.44*chip-0.58*pit),stone*pit);
}
