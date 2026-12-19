// Continuous world-space changes of phase and material. Distorting the UVs
// gently keeps colour, relief and the normals registered at patch boundaries.
vec2 ground_drift(vec2 p) {
	return vec2(mineral_field(p*0.108+3.8),mineral_field(p.yx*0.149-2.7))-0.5;
}

// Rotate the second scan to stop its stones and blades following the first.
vec2 cross_grain(vec2 p) {
	return vec2(p.x*0.8-p.y*0.6,p.y*0.8+p.x*0.6);
}

vec3 unrotate_grain(vec3 n) {
	vec2 v = n.xy-0.5;
	return vec3(vec2(v.x*0.8+v.y*0.6,v.y*0.8-v.x*0.6)+0.5,n.z);
}

// Older grey pours, sun-bleached sand-coloured concrete and cooler
// replacements. Block-level variation survives when fine seams mip out.
vec3 cement_tint(vec2 block_id, float pour) {
	float warm = mineral_hash(block_id+7.2);
	vec3 cast = mix(vec3(0.89,0.95,1.03),vec3(1.12,1.02,0.88),warm);
	return cast * (0.90+0.2*pour);
}
