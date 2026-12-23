extends "res://scripts/venue_mesh.gd"

# Replace only the wall of an accessible address. Keep the same unit cube,
# model matrix and normals used by the facade shaders on the rest of the block.
func _panel(center:Vector3,r:Vector3,u:Vector3)->void:
	_face(center-r-u,center+r-u,center+r+u,center-r+u,Color.WHITE,MAT)

func open_wall(transform:Transform3D,out:Vector3)->ArrayMesh:
	var size:=transform.basis.get_scale()
	for n:Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN]:
		var u:=Vector3.UP if n.y==.0 else Vector3.FORWARD
		var r:=u.cross(n)
		var center:=n*.5
		if out!=n:
			_panel(center,r*.5,u*.5)
			continue
		var side:=.797/absf(size.dot(r))
		var sill:=(.137-transform.origin.y)/size.y
		var head:=(2.13-transform.origin.y)/size.y
		for sign_x:float in [-1.,1.]:
			_panel(center+r*sign_x*(.5+side)*.5,r*(.5-side)*.5,u*.5)
		_panel(center+u*(sill-.5)*.5,r*side,u*(sill+.5)*.5)
		_panel(center+u*(head+.5)*.5,r*side,u*(.5-head)*.5)
	return bake()
