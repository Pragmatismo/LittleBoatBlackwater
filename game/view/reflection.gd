## Shared-world planar reflection. Only this pass uses a below-water camera.
extends SubViewport

const WATER_LAYER := 2
var eye := Camera3D.new()

func install(parent: Node, material: ShaderMaterial):
    name = "WaterReflection"
    render_target_update_mode = UPDATE_ALWAYS
    positional_shadow_atlas_size = 0
    parent.add_child(self)
    eye.cull_mask &= ~WATER_LAYER
    add_child(eye)
    eye.current = true
    material.set_shader_parameter("mirror",get_texture())

func follow(camera: Camera3D, level: float):
    var full := camera.get_viewport().get_visible_rect().size
    var target := Vector2i((full*minf(.55,960.0/maxf(1,full.x))).round())
    if target.x>0 and target.y>0 and size!=target:
        size = target
    eye.near = camera.near
    eye.far = camera.far
    eye.fov = camera.fov
    var t := camera.global_transform
    var origin := t.origin
    origin.y = 2.0*level-origin.y
    var flip := Vector3(1,-1,1)
    eye.global_transform = Transform3D(Basis(t.basis.x*flip,-t.basis.y*flip,t.basis.z*flip),origin)
