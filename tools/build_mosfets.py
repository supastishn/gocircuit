"""Run blender -b --factory-startup --python tools/build_mosfets.py
Optional argument after -- is a path for an editable Blender library.
Coordinates are in the board plane, with the tab toward +Y (Godot -Z).
"""
import math
from pathlib import Path
import sys
import tempfile

import bpy
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'assets/components'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
tmp = tempfile.TemporaryDirectory()
rng = np.random.default_rng(220)
axis = np.linspace(-1, 1, 512)
x, y = np.meshgrid(axis, axis)
noise = rng.normal(size=x.shape)


def material(name, color, metallic=0, rough=.6, pixels=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Metallic'].default_value = metallic
    shader.inputs['Roughness'].default_value = rough
    shader.inputs['Base Color'].default_value = (*color, 1)
    if pixels is not None:
        image = bpy.data.images.new(name, 512, 512, alpha=True)
        rgba = np.ones((*x.shape, 4), dtype=np.float32)
        rgba[:, :, :3] = pixels[:, :, None].clip(.01, 1) * color
        image.pixels.foreach_set(rgba.ravel())
        image.filepath_raw = str(Path(tmp.name) / (name + '.png'))
        image.file_format = 'PNG'
        image.save()
        image.pack()
        tex = nodes.new('ShaderNodeTexImage')
        tex.image = image
        mat.node_tree.links.new(tex.outputs['Color'], shader.inputs['Base Color'])
    return mat


# Soft directional variation keeps brushed metal readable without an environment map.
brush = rng.normal(0, .036, (512, 1)) + noise * .024
glint = .72 + .26*np.cos(6*x + 1.6*y) + .09*x + brush
falloff = 1 - .5*np.exp(-12*(y+1))
nickel = material('Nickel', (.88, .91, .94), .27, .49, glint*falloff)
epoxy = material('Epoxy', (.038, .041, .045), 0, .76,
                 .63 + .13*y - .09*x + .105*noise)
tin = material('Tin', (.67, .7, .74), .6, .39)
seam = material('Parting line', (.012, .013, .014))
ink = material('Laser etch', (.76, .75, .68))
lot = material('Trace code', (.40, .39, .355))
blue = material('N print', (.12, .64, .93))
amber = material('P print', (.99, .43, .105))


def prism(name, outline, bottom, top, mat, inset=0):
    count = len(outline)
    vertices = [(u * scale, v * scale, z)
                for scale, z in [(1, bottom), (1-inset, top)] for u, v in outline]
    faces = [tuple(reversed(range(count))), tuple(range(count, 2*count))]
    for i in range(count):
        j = (i+1) % count
        faces.append((i, j, count+j, count+i))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(mat)
    return obj


def cut(obj, center, radius, depth):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=radius, depth=depth, location=center)
    tool = bpy.context.object
    mod = obj.modifiers.new('Bore', 'BOOLEAN')
    mod.operation = 'DIFFERENCE'
    mod.object = tool
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(tool, do_unlink=True)


def finish(obj, width, mapping=None):
    bpy.context.view_layer.objects.active = obj
    bevel = obj.modifiers.new('Edge break', 'BEVEL')
    bevel.width = width
    bevel.segments = 3
    bevel.use_clamp_overlap = False
    bevel.harden_normals = True
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    if mapping:
        mesh = obj.data
        uv = mesh.uv_layers.new()
        for loop in mesh.loops:
            a, b, _ = mesh.vertices[loop.vertex_index].co
            uv.data[loop.index].uv = (.5 + a/1.76, np.clip((b-mapping[0])/mapping[1], .01, .99))


def body():
    tab = prism('Heat spreader', [(-.73,-.59),(.73,-.59),(.73,.82),(.786,.88),
                (.786,1.51),(.692,1.61),(-.692,1.61),(-.786,1.51),
                (-.786,.88),(-.73,.82)], -.33, -.124, nickel)
    cut(tab, (0, 1.148, -.22), .286, .65)
    finish(tab, .018, (.70, .94))
    outline = [(-.78,-.75),(.78,-.75),(.833,-.697),(.833,.675),
               (.76,.748),(-.76,.748),(-.833,.675),(-.833,-.697)]
    finish(prism('Lower mold', outline, -.318, -.042, epoxy), .024, (-.79, 1.58))
    finish(prism('Flash', outline, -.052, -.018, seam), .006)
    cap = prism('Upper mold', outline, -.029, .344, epoxy, .045)
    for u in [-.625, .625]:
        cut(cap, (u,.544,.378), .092, .106)
    cut(cap, (-.632,-.524,.371), .047, .10)
    finish(cap, .008, (-.79, 1.58))
    # Trimmed leads with dam-bar shoulders and clipped tips.
    edge = [(.122,-.71),(.122,-.952),(.143,-.952),(.143,-1.02),(.11,-1.02),
            (.11,-1.094),(.065,-1.15),(.065,-1.924),(.046,-1.946)]
    for name, pos in zip('GDS', [-.414, 0, .414]):
        path = edge + [(-u,v) for u,v in reversed(edge)]
        lead = prism(name, [(pos+u,v) for u,v in reversed(path)], -.071, .018, tin)
        finish(lead, .009)


def print_line(name, text, cx, cy, width, height, mat):
    bpy.ops.object.text_add()
    obj = bpy.context.object
    obj.name = name
    obj.data.body = text
    obj.data.space_character = 1.09
    obj.data.resolution_u = 5
    obj.data.offset = .008
    obj.data.materials.append(mat)
    bpy.ops.object.convert(target='MESH')
    corners = np.array(obj.bound_box)
    center = corners.mean(axis=0)
    for vert in obj.data.vertices:
        vert.co.x = cx + (vert.co.x-center[0])*width/obj.dimensions.x
        vert.co.y = cy + (vert.co.y-center[1])*height/obj.dimensions.y
        vert.co.z = .346


def markings(kind, accent, code):
    print_line('Marking', kind, 0, .286, 1.19, .26, ink)
    print_line('Batch', code, 0, -.135, .94, .118, lot)
    for letter, u in zip('GDS', [-.414, 0, .414]):
        print_line('Pin '+letter, letter, u, -.508, .169, .182, ink)
    for u, w in [(-.59, .081), (-.45,.081), (.117, .95)]:
        prism('Stripe', [(u-w/2,.016),(u+w/2,.016),(u+w/2+.033,.079),
                         (u-w/2+.033,.079)], .344, .346, accent)


# Reuse identical packaging between exports.
body()
base = list(bpy.context.scene.objects)
for kind, accent, code in [('NMOS', blue, 'GC  26N47'), ('PMOS', amber, 'GC  26P47')]:
    if kind == 'PMOS':
        for obj in base:
            clone = obj.copy()
            clone.location.x = 0
            bpy.context.collection.objects.link(clone)
    markings(kind, accent, code)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in bpy.context.scene.objects:
        if obj.location.x == 0:
            obj.select_set(True)
            obj.name = obj.name.split('.')[0].removeprefix('NMOS ')
    group = list(bpy.context.selected_objects)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (kind.lower()+'.glb')),
                              use_selection=True, export_animations=False)
    for obj in group:
        obj.name = kind + ' ' + obj.name
        obj.location.x = -1.16 if kind == 'NMOS' else 1.16
if '--' in sys.argv:
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index('--')+1])
