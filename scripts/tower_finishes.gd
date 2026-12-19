extends RefCounted

# One finish per address. The window coating, cladding, trim and simplified
# reflection all derive from this same swatch, including recessed upper floors.
# Brick mills, rendered apartments, then coated glass / anodised metal offices.
const FINISHES := [
	[Color("b85939"),Color("79c8d7"),Color("ffe1a8")],
	[Color("883749"),Color("92bedd"),Color("e8af68")],
	[Color("d38e51"),Color("65bbbd"),Color("3c5365")],
	[Color("955042"),Color("ffcb8f"),Color("92cebc")],
	[Color("f1ce8a"),Color("619cce"),Color("166980")],
	[Color("f2ad86"),Color("55b9be"),Color("f9e9c5")],
	[Color("89c9bb"),Color("6395d1"),Color("f2dfaf")],
	[Color("e9dfc3"),Color("57b9df"),Color("b46340")],
	[Color("126477"),Color("35c8da"),Color("9ef4ee")],
	[Color("33579a"),Color("62a7ff"),Color("c0ecff")],
	[Color("b3703b"),Color("ffc06e"),Color("ffe1a6")],
	[Color("2e7e74"),Color("41d7b6"),Color("f0cf7c")],
	[Color("923e34"),Color("ef956c"),Color("ffd493")],
	[Color("49627e"),Color("7fcdee"),Color("f0ddb6")],
	[Color("614769"),Color("b695e7"),Color("eca5a0")],
	[Color("e0cba5"),Color("4ab0c1"),Color("498a91")]
]

static func pick(tile:Vector2i, style:int, seed_value:float) -> int:
	var index:=floori(seed_value*89.)+tile.x*7+tile.y*13
	return (8+posmod(index,8)) if style==2 else (style*4+posmod(index,4))

static func bind(material:ShaderMaterial) -> void:
	# Numeric uniforms contain sRGB data. Convert just once in art_color,
	# after composing the swatch, on renderers that work in linear light.
	var names:=[&"cladding_colors",&"glazing_colors",&"trim_colors"]
	for part in names.size():
		var colors:=PackedVector4Array()
		for finish in FINISHES:
			var c:Color=finish[part]
			colors.append(Vector4(c.r,c.g,c.b,1.))
		material.set_shader_parameter(names[part],colors)
