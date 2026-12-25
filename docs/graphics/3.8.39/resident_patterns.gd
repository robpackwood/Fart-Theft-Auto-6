extends SceneTree
const Tailor:=preload("res://scripts/citizen_tailor.gd")
const DIR:="res://.build-tools/graphics/locals/"
const OUTPUT:="res://assets/detail/resident_cut.res"

func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var packed:=Resource.new()
	var dressed:="--dressed" in OS.get_cmdline_user_args()
	var compiling:="--compile" in OS.get_cmdline_user_args()
	for fit in 2:
		for build in range(-2,3):
			var key:="Form%d"%(fit*5+build+2)
			if compiling:
				var data:=FileAccess.get_file_as_bytes(DIR+key+".fit").to_float32_array()
				assert(data.size()==24*36*3)
				var offsets:=PackedVector3Array()
				for i in range(0,data.size(),3):
					offsets.append(Vector3(data[i],data[i+1],data[i+2]))
				packed.set_meta(key,offsets)
			else:
				var suit:=Tailor.new()
				suit.style=Tailor.Cut.TEE
				suit.size=clampf(float(build),-1.23,1.32)
				suit.taper=1. if build==1 else (-1. if build==2 else (-.55 if build==-1 else .0))
				suit.fitted=float(fit)
				if dressed:suit.drape_offset=Tailor.FORMS.get_meta(key)
				suit._body()
				var stream:=FileAccess.open(DIR+key+(".drape" if dressed else ".pattern"),FileAccess.WRITE)
				for point in suit.cloth.positions.slice(0,24*36):
					stream.store_float(point.x)
					stream.store_float(point.y)
					stream.store_float(point.z)
				stream.close()
	if compiling and ResourceSaver.save(packed,OUTPUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS resident patterns ",compiling)
	quit()
