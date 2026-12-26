## Disposable visual proxy. Waterline at y=0, centre amidships, bow along -Z.
extends Node3D

func _ready():
    var hull := CSGPolygon3D.new()
    hull.polygon = PackedVector2Array([Vector2(-.92,-2.4),Vector2(.92,-2.4),Vector2(1,1),Vector2(.68,2),Vector2(0,2.88),Vector2(-.68,2),Vector2(-1,1)])
    hull.depth = 0.82
    hull.rotation.x = -PI/2
    hull.position.y = .50
    var green := StandardMaterial3D.new()
    green.albedo_color = Color("306357")
    hull.material = green
    add_child(hull)
    var deck := hull.duplicate()
    deck.depth = .12
    deck.position.y = .60
    var ivory := StandardMaterial3D.new()
    ivory.albedo_color = Color("efe2bd")
    deck.material = ivory
    add_child(deck)
    block(Vector3(0,.68,-.46),Vector3(1.62,.28,2.34),"decfaa")
    block(Vector3(0,.98,-.55),Vector3(1.47,.43,1.84),"325261")
    block(Vector3(0,1.24,-.55),Vector3(1.68,.14,2.14),"fff2d0")
    block(Vector3(0,.63,1.44),Vector3(1.52,.09,1.54),"966038")
    block(Vector3(0,.76,1.85),Vector3(1.55,.18,.31),"e5d2a8")

func block(at: Vector3, dimensions: Vector3, paint: String):
    var b := MeshInstance3D.new()
    b.mesh = BoxMesh.new()
    b.mesh.size = dimensions
    b.material_override = StandardMaterial3D.new()
    b.material_override.albedo_color = Color(paint)
    b.position = at
    add_child(b)
