"""Blender 4.3 Cycles studio plates, using the indexed mesh exported by Godot."""
import sys
import bpy
import numpy as np
from mathutils import Vector

source, dest, *study = sys.argv[sys.argv.index('--')+1:]
def read(f, cols, dtype='<f4'):
    n = int(np.fromfile(f, '<i4', 1)[0])
    return np.fromfile(f, dtype, n*cols).reshape(n,cols)

with open(source,'rb') as f:
    vertices = read(f,3)
    colours = read(f,4)[:,:3]
    triangles = read(f,1,'<i4').reshape(-1,3)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.use_denoising = False
scene.render.film_transparent = True
scene.render.image_settings.color_mode = 'RGBA'
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.world = bpy.data.worlds.new('Overcast')
scene.world.color = (0.72,0.78,0.86)
mesh = bpy.data.meshes.new('C1')
mesh.from_pydata((vertices[:,[0,2,1]]*[1,-1,1]).tolist(),[],triangles[:,::-1].tolist())
palette, ids = np.unique(colours,axis=0,return_inverse=True)
for rgb in palette:
    mat = bpy.data.materials.new('Paint')
    mat.diffuse_color = (*((rgb+.055)/1.055)**2.4,1)
    mat.roughness = .47
    mesh.materials.append(mat)
mesh.polygons.foreach_set('material_index',ids[triangles[:,0]].astype('i').ravel())
model = bpy.data.objects.new('C1',mesh)
scene.collection.objects.link(model)
for pos,watts,size in [((4,-5,9),1450,6),((-3,6,5),1200,5),((0,-4,-2),150,5)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp=bpy.context.object
    lamp.data.energy=watts
    lamp.data.shape='DISK'
    lamp.data.size=size
    lamp.rotation_euler=(-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
cam = scene.camera = bpy.context.object
cam.data.type='ORTHO'
def render(name, direction, z, width, height, scale):
    cam.location = Vector((0,0,z))+Vector(direction)
    cam.rotation_euler=(-Vector(direction)).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=scale
    scene.render.resolution_x=width
    scene.render.resolution_y=height
    scene.render.filepath=dest+'/'+name+'.png'
    bpy.ops.render.render(write_still=True)
if study == ['tender']:
    render('tender', (7,-12,9), .28, 1200, 700, 3.17)
    render('thwarts', (0,-0.001,12), .28, 1200, 620, 2.94)
elif study:
    kind, trim = study
    if trim == 'sail':
        render(kind, (-7,-19,3.4), 2.97, 810, 1215, 7.96)
    else:
        render(kind+'_yard', (-11,-16,11), .21, 1040, 684, 5.56)
else:
    render('cruiser',(10,-18,1.7),.85,1500,788,8.25)
    render('feet',(19,-6,-3),.57,920,752,5.2)
    render('rig',(-6,-20,3),4.1,1060,1450,11.25)
