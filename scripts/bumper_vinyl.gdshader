shader_type spatial;

uniform vec4 ink : source_color;
uniform bool garden_permit = false;
uniform bool air_shipping_label = false;
uniform bool transit_display = false;
uniform bool newspaper = false;
uniform bool return_label = false;
uniform bool laundry_label = false;
uniform bool forecast_label = false;
uniform bool photo_label = false;
uniform bool shop_window_label = false;
uniform bool silence_label = false;
uniform bool lunch_label = false;
uniform bool coast_label = false;
uniform int single=0;
uniform bool title_belt = false;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX.xy + vec2(0.5);
}

void fragment() {
	vec2 edge = min(sheet, vec2(1.0) - sheet);
	vec2 cell = floor(sheet * vec2(230.0, 40.0));
	float grain = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float wear = 1.0 - smoothstep(0.0, 0.037, min(edge.x * 4.0, edge.y));
	float peel = wear * smoothstep(0.62, 0.99, grain);
	float scratch = smoothstep(0.91, 0.99, grain) * smoothstep(0.0, 0.36, sheet.y) * 0.13;
	ALBEDO = mix(ink.rgb * (0.91 + grain * 0.12), vec3(0.55, 0.47, 0.34), peel * 0.65 + scratch);
	if (single>0){
		vec2 p=vec2((sheet.x-.091)*6.5,sheet.y-.5);
		float r=length(p);
		float rim=1.-smoothstep(.022,.045,abs(edge.y-.09));
		float inked=1.-smoothstep(.353,.397,r);
		float grooves=sin(r*123.)*.086;
		float glint=pow(abs(dot(normalize(p+.0001),vec2(.8,.6))),4.);
		vec3 tint=single==1?vec3(.15,.92,.81):vec3(1.,.61,.14);
		ALBEDO=mix(ALBEDO,tint,rim);
		ALBEDO=mix(ALBEDO,tint*(.8+grooves+.35*glint),inked);
		ALBEDO=mix(ALBEDO,vec3(.15,.064,.12),1.-smoothstep(.105,.153,r));
		METALLIC=inked*.46;
	}
	if (coast_label){
		vec2 square=floor(vec2(edge.x*26.+.44*sheet.y,sheet.y*4.));
		float rim=1.-smoothstep(.044,.073,edge.y);
		if(edge.x<.109)ALBEDO=mix(vec3(.015,.06,.11),vec3(.91,.98,.91),mod(square.x+square.y,2.));
		ALBEDO=mix(ALBEDO,vec3(.13,.92,.71),rim);
	}
	if (title_belt) {
		vec2 p=vec2((edge.x-.102)*6.5,sheet.y-.5);
		float ring=1.-smoothstep(.012,.033,abs(length(p)-.304));
		float star=1.-smoothstep(.114,.157,length(p)-.055*cos(5.*atan(p.x+.0001,p.y)));
		float rim=1.-smoothstep(.008,.029,abs(edge.y-.076));
		ALBEDO=mix(ALBEDO,vec3(.98,.61,.153),max(max(ring,star),rim));
		METALLIC=max(ring,star)*.56;
	}
	if (lunch_label) {
		vec2 p = (sheet-vec2(.108,.485))*vec2(6.5,1.);
		float ring = 1.-smoothstep(.016,.035,abs(length(p)-.356));
		float pot = 1.-smoothstep(.0,.024,max(abs(p.x)-.19-p.y*.18,abs(p.y+.081)-.098));
		float lid = 1.-smoothstep(.0,.024,max(abs(p.x)-.226,abs(p.y-.075)-.014));
		float knob = 1.-smoothstep(.04,.063,length(p-vec2(.0,.135)));
		float check = step(.5,fract(floor(sheet.x*56.)*.5+floor(sheet.y*8.)*.5));
		float race = (1.-smoothstep(.093,.115,edge.y))*check;
		float enamel = max(max(ring,pot),max(lid,knob));
		ALBEDO = mix(ALBEDO,vec3(.98,.81,.51),max(enamel,race*.89));
	}
	if (garden_permit) {
		vec3 foil = vec3(0.64, 0.49, 0.22) * (0.92 + grain * 0.14);
		float margin = min(edge.x * 6.5, edge.y);
		float border = 1.0 - smoothstep(0.012, 0.027, abs(margin - 0.085));
		float seal_radius = length((sheet - vec2(0.118, 0.5)) * vec2(6.5, 1.0));
		float seal = 1.0 - smoothstep(0.30, 0.33, seal_radius);
		ALBEDO = mix(ALBEDO, foil, max(seal, border * 0.78) * (1.0 - peel * 0.42));
	}
	ROUGHNESS = 0.47 + wear * 0.32;
	if (shop_window_label) {
		vec2 frame_at = (sheet - vec2(0.117, 0.50)) * vec2(6.5, 1.0);
		float side = max(abs(frame_at.x), abs(frame_at.y));
		float window_mask = 1.0 - smoothstep(0.30, 0.34, side);
		float bars = 1.0 - smoothstep(0.016, 0.031, min(abs(frame_at.x), abs(frame_at.y)));
		float rim = max(smoothstep(0.23, 0.28, side), bars);
		float glint = 1.0 - smoothstep(0.02, 0.08, abs(frame_at.y + frame_at.x * 0.75 - 0.05));
		vec3 glass = mix(vec3(0.17, 0.38, 0.45), vec3(0.57, 0.75, 0.71), glint);
		ALBEDO = mix(ALBEDO, mix(glass, vec3(0.78, 0.62, 0.33), rim), window_mask);
	}
	if (silence_label) {
		vec2 badge = (sheet - vec2(0.112, 0.5)) * vec2(6.5, 1.0);
		float radius = length(badge);
		float ring = 1.0 - smoothstep(0.021, 0.047, abs(radius - 0.30));
		float sound = sin(badge.x * 28.0) * max(0.0, 1.0 - abs(badge.x) * 4.5) * 0.12;
		float wave = (1.0 - smoothstep(0.017, 0.033, abs(badge.y - sound))) * (1.0 - smoothstep(0.17, 0.213, abs(badge.x)));
		float slash = (1.0 - smoothstep(0.022, 0.047, abs(badge.y + badge.x))) * (1.0 - smoothstep(0.26, 0.31, radius));
		vec3 foil = mix(vec3(0.79, 0.62, 0.33), vec3(0.83, 0.31, 0.15), slash);
		ALBEDO = mix(ALBEDO, foil, max(ring, max(wave, slash)) * (1.0 - peel * 0.42));
	}
	if (air_shipping_label) {
		float stripe = step(0.49, fract((sheet.x * 6.5 + sheet.y) * 5.0));
		float strip_mask = step(0.035, sheet.x) * step(sheet.x, 0.19) * step(0.16, sheet.y) * step(sheet.y, 0.84);
		float border = 1.0 - smoothstep(0.012, 0.027, abs(min(edge.x * 6.5, edge.y) - 0.075));
		vec3 label_ink = vec3(0.76, 0.66, 0.40) * (0.88 + grain * 0.14);
		ALBEDO = mix(ALBEDO, label_ink, max(stripe * strip_mask, border * 0.70) * (1.0 - peel * 0.4));
	}
	if (transit_display) {
		float divider = 1.0 - smoothstep(0.003, 0.008, abs(sheet.x - 0.20));
		float row = 1.0 - smoothstep(0.10, 0.23, abs(fract(sheet.y * 14.0) - 0.5));
		ALBEDO = mix(ALBEDO * (0.53 + row * 0.19), vec3(0.48, 0.28, 0.078), divider * step(0.14, edge.y));
	}
	if (newspaper) {
		float rule = 1.0 - smoothstep(0.012, 0.025, abs(edge.y - 0.12));
		float inset = smoothstep(0.025, 0.052, edge.x);
		float dot_ink = smoothstep(0.18, 0.34, length(fract(sheet * vec2(124.0, 19.0)) - vec2(0.5)));
		ALBEDO *= 0.94 + dot_ink * 0.10;
		ALBEDO = mix(ALBEDO, vec3(0.67, 0.53, 0.33), rule * inset * 0.72);
	}
	if (return_label) {
		float barcode = step(0.45, fract(floor(sheet.x * 150.0) * 0.618));
		float barcode_area = step(0.055, sheet.x) * step(sheet.x, 0.235) * step(0.24, sheet.y) * step(sheet.y, 0.76);
		float rule = (1.0 - smoothstep(0.008, 0.023, abs(edge.y - 0.12))) * smoothstep(0.035, 0.06, edge.x);
		ALBEDO = mix(ALBEDO, vec3(0.76, 0.66, 0.44), max(barcode_area * (0.24 + barcode * 0.59), rule * 0.63));
	}
	if (laundry_label) {
		float hem = 1.0 - smoothstep(0.021, 0.041, abs(edge.y - 0.10));
		float stitch = smoothstep(0.16, 0.30, abs(fract(sheet.x * 53.0) - 0.5));
		float side_hem = (1.0 - smoothstep(0.021, 0.041, abs(edge.x * 6.5 - 0.10))) * step(0.10, edge.y);
		float side_stitch = smoothstep(0.16, 0.30, abs(fract(sheet.y * 8.0) - 0.5));
		vec2 p = (vec2(abs(sheet.x - 0.5), sheet.y) - vec2(0.391, 0.5)) * vec2(6.50, 1.0);
		float cuff = max(abs(p.x - 0.045) - 0.115, abs(p.y - 0.07) - 0.19);
		float foot = length((p - vec2(-0.043, -0.11)) * vec2(0.80, 1.20)) - 0.14;
		float sock = 1.0 - smoothstep(-0.014, 0.019, min(cuff, foot));
		float stripe = smoothstep(0.15, 0.19, p.y) * (1.0 - smoothstep(0.20, 0.24, p.y));
		float seam = max(hem * stitch, side_hem * side_stitch);
		ALBEDO = mix(ALBEDO, vec3(0.77, 0.64, 0.42), max(sock * (1.0 - stripe * 0.58), seam * 0.76));
	}
	if (forecast_label) {
		vec2 p = (vec2(abs(sheet.x - 0.5), sheet.y) - vec2(0.39, 0.51)) * vec2(6.5, 1.0);
		float crown = min(length(p - vec2(-0.087, 0.012)) - 0.11, length(p - vec2(0.026, 0.068)) - 0.15);
		float base = max(abs(p.x) - 0.16, abs(p.y + 0.05) - 0.075);
		float cloud = 1.0 - smoothstep(-0.018, 0.018, min(base, crown));
		float gold_rule = 1.0 - smoothstep(0.014, 0.04, abs(edge.y - 0.095));
		ALBEDO = mix(ALBEDO, vec3(0.69, 0.63, 0.43), max(cloud, gold_rule * 0.73));
	}
	if (photo_label) {
		vec2 p = (sheet - vec2(0.115, 0.50)) * vec2(6.5, 1.0);
		float body_edge = max(abs(p.x) - 0.28, abs(p.y) - 0.18);
		float finder = max(abs(p.x + 0.10) - 0.09, abs(p.y - 0.20) - 0.055);
		float camera_ink = 1.0 - smoothstep(-0.015, 0.02, min(body_edge, finder));
		float lens_edge = length(p) - 0.12;
		float lens_hole = 1.0 - smoothstep(-0.014, 0.01, lens_edge);
		float lens_ring = 1.0 - smoothstep(0.012, 0.028, abs(lens_edge + 0.045));
		float border = 1.0 - smoothstep(0.012, 0.03, abs(min(edge.x * 6.5, edge.y) - 0.095));
		float gold = max(camera_ink * (1.0 - lens_hole), max(lens_ring * 0.7, border * 0.45));
		ALBEDO = mix(ALBEDO, vec3(0.74, 0.59, 0.34), gold);
	}
}
