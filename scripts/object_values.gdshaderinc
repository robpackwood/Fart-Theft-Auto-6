// The GL uniform block can be as small as 64 KiB. Keep city-scale
// variation on ordinary material uniforms there. Forward+ retains
// native instancing and the shared slot layout on multi-surface meshes.
#ifndef GAS_OBJECT_VALUES
#define GAS_OBJECT_VALUES
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define OBJECT_VALUE uniform
#define OBJECT_SLOT(n)
#else
#define OBJECT_VALUE instance uniform
#define OBJECT_SLOT(n) : instance_index(n)
#endif
#endif
