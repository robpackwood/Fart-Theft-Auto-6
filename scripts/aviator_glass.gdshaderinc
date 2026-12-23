// Heartbreaker's two convex lenses pick up separate stretches of the
// waterfront. Work in lens coordinates, moving the horizon with the view.
vec3 aviator_glass(vec3 ray, vec3 local) {
	float side = sign(local.x);
	vec2 p = vec2((abs(local.x) - .034) / .028, (local.y - .104) / .024);
	p += vec2(.215 * side * ray.x + .044, .252 * ray.y + .084 * p.x * p.x);
	float pixel = max(fwidth(p.x), fwidth(p.y));
	float aa = clamp(.64 * pixel, .004, .21);
	float detail = 1. - smoothstep(.046, .162, pixel);
	float h = p.y - .117 - .023 * side * p.x;
	float dusk = exp(-abs(h) * 5.7);
	vec3 sky = mix(vec3(.07,.059,.084), vec3(.102,.187,.266), smoothstep(-.06,.86,h));
	sky += vec3(.241,.115,.044) * dusk;

	// Soft, uneven roof lines and narrow bands of light from occupied floors.
	float block = 5.12 * p.x + .72 * side + .114 * sin(9. * p.x);
	float tower = fract(sin(floor(block) * 31.78 + side) * 417.16);
	float roof = .094 + .413 * tower * tower;
	float column = abs(fract(block) - .5);
	float building = mark(max((column - .48) * .195, h - roof), aa);
	vec3 smoke = vec3(.058,.054,.082) + vec3(.121,.063,.033) * dusk;
	vec3 glass = mix(sky, smoke, building);
	float floor_lit = abs(fract(h * 13.5 + .41 * tower) - .5);
	float windows = mark(max((column - .247) * .195, (floor_lit - .12) * .074), aa);
	glass += vec3(.124,.186,.242) * windows * detail * building * step(.58,tower) * smoothstep(.04,.16,h);

	// The lamps recede in an arc. Their soft reflection falls away into
	// smoked glass instead of repeating the skyline below the horizon.
	float row = p.x * 6.24 + .29 * side;
	float lamp = fract(sin(floor(row) * 73.36 + side) * 189.53);
	vec2 bulb = vec2((fract(row) - .5) * .16, h - .061 * lamp);
	float bloom = exp(-dot(bulb, bulb) * 158.);
	float flare = mark(length(bulb) - .013 - lamp * .013, aa);
	glass += vec3(.93,.623,.333) * (.24 + .76 * lamp) * (.145 * bloom + flare) * detail;
	vec3 street = mix(vec3(.064,.06,.069), vec3(.124,.094,.083), dusk);
	float sheen = h + .272 + side * p.x * .107 - .115 * ray.y;
	street += vec3(.038,.031,.027) * exp(-sheen * sheen * 21.) * smoothstep(-.73,.31,p.x);
	glass = mix(street, glass, smoothstep(-.134,-.013,h));

	// A cool sign and a warm window catch both lenses at the same slant.
	// Fade the fine cores before they can flicker at gameplay distance.
	vec2 sign_uv = vec2((p.x + .205) * side + .18 * (p.y - .72), p.y - .72);
	vec2 spread = sign_uv * vec2(5.4, 3.36);
	float halo = exp(-dot(spread, spread));
	float pane = length(max(abs(sign_uv) - vec2(.039,.103), vec2(.0))) - .022;
	float strip = max(abs(sign_uv.x + .151) - .018, abs(sign_uv.y + .024) - .114);
	glass += vec3(.214,.348,.413) * halo;
	glass += vec3(.419,.532,.582) * mark(pane, aa + .038) * (.46 + .54 * detail);
	glass += vec3(.574,.42,.32) * mark(strip, aa + .019) * detail;
	return glass;
}
