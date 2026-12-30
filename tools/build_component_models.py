"""Rebuild with: blender --background --factory-startup --python tools/build_component_models.py"""
from pathlib import Path
import math
import bpy

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "components"
OUTPUT.mkdir(parents=True, exist_ok=True)
# Run in a fresh background Blender, never in the user's working scene.
for obj in list(bpy.data.objects):
    bpy.data.objects.remove(obj, do_unlink=True)

def material(name, color, metal=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Roughness'].default_value = 0.32 if metal else 0.48
    return mat

silver = material('Brushed nickel', (0.62, 0.68, 0.76), 0.8)
black = material('Graphite casing', (0.035, 0.045, 0.065))
gold = material('Gold terminal', (0.83, 0.52, 0.12), 0.65)
cream = material('Ceramic', (0.76, 0.57, 0.32))
brown = material('Brown band', (0.20, 0.065, 0.02))
red = material('Red band', (0.7, 0.035, 0.025))
blue = material('Blue insulation', (0.025, 0.20, 0.60))
teal = material('Teal source', (0.015, 0.40, 0.38))
white = material('Ivory markings', (0.9, 0.93, 0.96))
copper = material('Copper wrapper', (0.68, 0.23, 0.055), 0.35)

def finish(obj, name, pos, mat, bevel=0.015):
    obj.name = name
    # Work in the existing component's Godot coordinates, convert to Blender Z-up.
    obj.location = (pos[0], -pos[2], pos[1])
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new('Soft edges', 'BEVEL')
        mod.width = bevel
        mod.segments = 3
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj

def box(name, size, pos, mat, bevel=0.015):
    bpy.ops.mesh.primitive_cube_add()
    obj = bpy.context.object
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, name, pos, mat, bevel)

def cylinder(name, radius, length, pos, mat, axial=True, bevel=0.008):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius, depth=length)
    obj = bpy.context.object
    if axial:
        obj.rotation_euler.y = math.pi / 2
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    for face in obj.data.polygons:
        face.use_smooth = len(face.vertices) == 4
    return finish(obj, name, pos, mat, bevel)

def export(name, build):
    before = set(bpy.data.objects)
    build()
    parts = set(bpy.data.objects) - before
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / (name + '.glb')), use_selection=True)
    # Arrange the editable source library without changing individual exports.
    index = ['resistor', 'battery', 'capacitor', 'current_source', 'diode', 'switch'].index(name)
    for obj in parts:
        obj.location.y += index * 1.1

def resistor():
    cylinder('Ceramic body', .14, .68, (0, 0, 0), cream)
    for x in [-.28, .28]:
        cylinder('Rounded end', .165, .13, (x, 0, 0), cream)
    for x, mat in [(-.15, brown), (-.04, black), (.07, red), (.23, gold)]:
        cylinder('Value band', .148 if x < .2 else .17, .045, (x, 0, 0), mat, bevel=.002)

def battery():
    box('Cell casing', (.84, .38, .48), (0, 0, 0), black, .035)
    box('Positive wrapper', (.24, .385, .485), (-.29, 0, 0), copper, .025)
    cylinder('Positive button', .08, .10, (-.46, 0, 0), gold)
    box('Plus horizontal', (.12, .008, .025), (-.28, .197, 0), white, .002)
    box('Plus vertical', (.025, .008, .12), (-.28, .197, 0), white, .002)
    box('Minus', (.10, .008, .025), (.28, .197, 0), white, .002)

def capacitor():
    box('Film capacitor', (.46, .42, .50), (0, 0, 0), blue, .045)
    for x in [-.34, .34]:
        cylinder('Lead shoulder', .045, .25, (x, 0, 0), silver)
    for x in [-.07, .07]:
        box('Plate symbol', (.018, .008, .25), (x, .214, 0), white, .002)

def current_source():
    cylinder('Current source module', .32, .34, (0, 0, 0), teal, axial=False)
    cylinder('Inset lid', .275, .012, (0, .176, 0), black, axial=False, bevel=.002)
    box('Arrow shaft', (.28, .008, .035), (-.025, .188, 0), white, .002)
    for z, angle in [(-.045, -math.pi/4), (.045, math.pi/4)]:
        obj = box('Arrow head', (.13, .008, .035), (.12, .188, z), white, .002)
        obj.rotation_euler.z = angle

def diode():
    cylinder('Epoxy package', .16, .68, (0, 0, 0), black)
    cylinder('Cathode stripe', .163, .09, (.21, 0, 0), silver, bevel=.002)

def switch():
    box('Switch housing', (.90, .24, .50), (0, -.045, 0), black, .04)
    box('Recess', (.79, .035, .36), (0, .08, 0), silver, .015)
    green = material('Closed indicator', (.025, .68, .16))
    box('On window', (.36, .02, .30), (-.18, .103, 0), green, .009)
    box('Off window', (.36, .02, .30), (.18, .103, 0), red, .009)
    box('Slider', (.38, .17, .33), (-.18, .20, 0), white, .03)

for name, builder in [('resistor', resistor), ('battery', battery), ('capacitor', capacitor), ('current_source', current_source), ('diode', diode), ('switch', switch)]:
    export(name, builder)
bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT / 'component_library.blend'))
print('Exported six component models to', OUTPUT)
