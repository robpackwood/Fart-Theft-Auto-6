extends RefCounted

# One finish per address. The window coating, cladding, trim and simplified
# reflection all derive from this same swatch, including recessed upper floors.
# Brick mills, rendered apartments, then coated glass / anodised metal offices.
const FINISHES := [
	[Color("a66245"),Color("93aeb9"),Color("e1c49e")],
	[Color("834a38"),Color("8da8be"),Color("b09974")],
	[Color("c78c61"),Color("86acab"),Color("3c505c")],
	[Color("915645"),Color("d4b293"),Color("779d93")],
	[Color("d3b791"),Color("7a96ac"),Color("42616c")],
	[Color("d59472"),Color("689998"),Color("d8c8aa")],
	[Color("8faea0"),Color("7187a7"),Color("dfc792")],
	[Color("dfd0b3"),Color("76a4b9"),Color("935338")],
	[Color("31555f"),Color("69939f"),Color("9cb6ba")],
	[Color("455b76"),Color("7e9fc3"),Color("b5cdda")],
	[Color("956843"),Color("c3ac92"),Color("c7b693")],
	[Color("3e655e"),Color("69a295"),Color("b69d6a")],
	[Color("8a5247"),Color("c5987d"),Color("d3b491")],
	[Color("495767"),Color("88a9bf"),Color("c6b897")],
	[Color("645361"),Color("978d9f"),Color("b28974")],
	[Color("b4a888"),Color("6794a1"),Color("4e6f78")]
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
