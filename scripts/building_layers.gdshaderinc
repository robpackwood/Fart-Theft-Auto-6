// Residential blocks and furnished rooms draw many finishes in one batch.
// Reserve three of the 16 GL texture units for lighting and reflections.
// Layer order is set in docs/surfaces/pack_buildings.gd.
#ifndef BUILDING_SAMPLES
#define BUILDING_SAMPLES
#ifdef PACKED_BUILDING
uniform sampler2DArray building_layers : repeat_enable, filter_linear_mipmap_anisotropic;
const float walnut = 0.;
const float glass_film = 1.;
const float terrazzo = 2.;
const float boucle = 3.;
const float runoff_map = 4.;
const float mineral_map = 5.;
const float kiln = 6.;
#define building_sample(layer,coord) texture(building_layers,vec3(coord,layer))
#define building_grad(layer,coord,dx,dy) textureGrad(building_layers,vec3(coord,layer),dx,dy)
#else
#define building_sample texture
#define building_grad textureGrad
#endif
#endif
