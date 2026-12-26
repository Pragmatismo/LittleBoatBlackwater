## One offline Estuary Laboratory snapshot. Nearest-cell queries in metres.
## The north-west corner is (0, 0, 0). +X east, +Y up (ODN), +Z south.
extends RefCounted

var frame: Dictionary = {}


func load_frame(path: String) -> Error:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return FileAccess.get_open_error()
    var data = JSON.parse_string(file.get_as_text())
    if not data is Dictionary or data.get("version") != 1:
        return ERR_FILE_UNRECOGNIZED
    if data.get("width") != 320 or data.get("height") != 200 or data.get("cell_m") != 20:
        return ERR_INVALID_DATA
    for key in ["bed", "depth", "east", "north", "wet"]:
        if not data.get(key) is Array or data[key].size() != 64000:
            return ERR_INVALID_DATA
        for value in data[key]:
            if typeof(value) != TYPE_FLOAT or not is_finite(value):
                return ERR_INVALID_DATA
    frame = data
    return OK


func sample(position: Vector3) -> Dictionary:
    if frame.is_empty():
        return {}
    var x := floori(position.x / float(frame.cell_m))
    var row := floori(position.z / float(frame.cell_m))
    if x < 0 or x >= frame.width or row < 0 or row >= frame.height:
        return {}
    var i := row * int(frame.width) + x
    return {
        "bed_m": frame.bed[i],
        "depth_m": frame.depth[i],
        "surface_m": frame.bed[i] + frame.depth[i] if frame.wet[i] != 0 else null,
        "tidal": frame.wet[i] == 1,
        "pool": frame.wet[i] == 2,
        "current_m_s": Vector3(frame.east[i], 0, -frame.north[i]),
    }
