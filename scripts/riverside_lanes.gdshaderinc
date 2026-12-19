// Unfold the two clockwise approaches into (metres before junction,
// distance right of centre). Widen only the garden-facing carriageway.
// This stays on the same road surface as the rain, tire wear and lights.
vec2 riverside_paving(vec2 p, vec2 axis, float pixel, inout float turf, inout float avenue) {
	float before = 23.0 + sign(p.y-46.0) * (mod(p.x-161.0,46.0)-23.0);
	float flare = 2.30 * (1.0-smoothstep(22.0,36.0,before));
	float curb = min(axis.x,axis.y-flare);
	avenue = 1.0-smoothstep(4.35,4.43+pixel,curb);
	turf = smoothstep(6.75,7.8,curb);
	if (p.x > 207.0) {
		vec2 lot = abs(p-vec2(230.0,46.0));
		float stalls = max(lot.x-14.4,lot.y-10.0);
		float drive = min(stalls,lot.y-4.2);
		avenue = max(avenue,1.0-smoothstep(-0.02,0.02+pixel,drive));
		turf *= smoothstep(2.15,2.4,stalls);
	}
	return vec2(before,flare);
}

// Signed distances to a straight arrow and a quarter-circle turn arrow.
// Hence the tip remains legible at a grazing angle without a decal layer.
float lane_arrows(vec2 q) {
	vec2 a = q-vec2(0.0,1.66);
	float stem = max(abs(a.x-0.44)-1.28,abs(a.y)-0.145);
	float tip = max(a.x+0.69,abs(a.y)-0.52*(a.x+1.86));
	float straight = min(stem,tip);
	a = q-vec2(-0.38,4.64);
	stem = max(max(-a.x,a.x-2.1),abs(a.y)-0.145);
	vec2 arc = a-vec2(0.0,0.65);
	float bend = max(max(arc.x,arc.y),abs(length(arc)-0.65)-0.145);
	tip = max(0.58-a.y,abs(a.x+0.65)-0.69*(1.46-a.y));
	return min(straight,min(stem,min(bend,tip)));
}

float riverside_lines(vec2 p, vec2 axis, vec2 pocket, float pixel, float edge) {
	if (p.x > 207.0 && abs(p.y-46.0)<4.2) return 0.0;
	float before = pocket.x;
	float feather = clamp(pixel*0.6,0.012,0.19);
	if (before >= 36.0 || axis.y > 7.25) return edge;
	float curb = abs(axis.y-(4.03+pocket.y))-0.074;
	float mark = max(6.97-before,curb);
	// Dashes give way to a solid separator over the final 13 metres.
	float divider = max(7.2-before,abs(axis.y-3.32)-0.073);
	if (before>20.0) divider=max(divider,mod(before-20.0,3.0)-1.65);
	mark=min(mark,max(divider,before-30.65));
	if (before<23.0 && before>8.0) {
		mark=min(mark,lane_arrows(vec2(mod(before-8.0,7.5)-3.75,axis.y)));
	}
	if (before<7.5) {
		// Carry the existing zebra over the extra lane.
		float bars=max(abs(before-5.97)-0.61,0.48-fract(axis.y*1.25));
		mark=min(mark,max(bars,axis.y-6.28));
		float stop=max(abs(before-7.18)-0.145,abs(axis.y-3.32)-3.03);
		mark=min(mark,stop);
	}
	return 1.0-smoothstep(-feather,feather,mark);
}
