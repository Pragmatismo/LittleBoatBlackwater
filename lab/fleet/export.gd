extends SceneTree

func _initialize():
    var args := OS.get_cmdline_user_args()
    var mesh: ArrayMesh
    if args.size()>1 and args[1]=="tender":
        mesh=preload("res://fleet/tender.gd").new().build()
    elif args.size()==1:
        mesh=preload("res://fleet/bilge_cruiser.gd").new().build()
    else:
        mesh=preload("res://fleet/dinghy.gd").new().build(args[1]=="dart",args[2]=="sail")
    var arrays := mesh.surface_get_arrays(0)
    var file := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
    for i in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
        file.store_32(arrays[i].size())
        file.store_buffer(arrays[i].to_byte_array())
    quit()
