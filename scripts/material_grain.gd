extends RefCounted

# One mip chain for fabric dye, brushed finishes and molded speaker cases.
# The repeating base layer is sampled in each object's own rest space.
static var detail: NoiseTexture2D

static func grain() -> NoiseTexture2D:
	if detail == null:
		var source := FastNoiseLite.new()
		source.seed = 17632
		source.frequency = 0.065
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.fractal_octaves = 5
		source.fractal_gain = 0.59
		detail = NoiseTexture2D.new()
		detail.width = 512
		detail.height = 512
		detail.seamless = true
		detail.generate_mipmaps = true
		detail.noise = source
	return detail
