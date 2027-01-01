"""blender -b --factory-startup --python tools/build_component_models.py

Board plane is XY, with +Y at the top. Export Z-up to Godot Y-up.
Run build_mosfets.py first if changing the TO-220 assets.
"""
import bpy
import math
from pathlib import Path
from math import sin, cos, pi

out = Path(__file__).resolve().parents[1] / 'assets/components'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
bpy.context.preferences.filepaths.save_version = 0


def mat(name, rgb, metal=0, rough=.42):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    m.diffuse_color = (*rgb, 1)
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    return m


steel = mat('Satin nickel', (.55,.60,.68), .52,.34)
chrome = mat('Polished edge', (.84,.87,.91), .45,.21)
dark = mat('Bakelite', (.018,.024,.032))
black = mat('Recess', (.004,.005,.009), 0,.85)
slate = mat('Graphite', (.064,.085,.11))
ivory = mat('Porcelain', (.83,.81,.72))
white = mat('Printing', (.95,.96,.93))
red = mat('Vermilion', (.78,.035,.012))
blue = mat('Cobalt', (.02,.14,.62))
aqua = mat('Enamel', (.01,.38,.43))
gold = mat('Brass', (.92,.49,.108), .42)
copper = mat('Magnet wire', (.83,.19,.035), .42,.24)
amber = mat('Amber', (1,.48,.015))
green = mat('Green', (.015,.59,.19))
origin = (0,0,0)


def finish(o, name, m, bevel=0):
    o.name = name
    o.data.materials.append(m)
    if bevel:
        b = o.modifiers.new('Radius','BEVEL')
        b.width, b.segments = bevel, 3
        b.harden_normals = True
        bpy.ops.object.modifier_apply(modifier=b.name)
    return o


def box(name, m, p, size, b=.005, angle=0):
    bpy.ops.mesh.primitive_cube_add(location=p)
    o = bpy.context.object
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler.z = angle
    return finish(o,name,m,b)


def disc(name,m,p,r,h,b=.005,axial=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=r, depth=h, location=p)
    o = bpy.context.object
    if axial:
        o.rotation_euler.y = pi/2
    for face in o.data.polygons:
        face.use_smooth = len(face.vertices)==4
    return finish(o,name,m,b)


def barrel(name,m,x,r,length,b=.006):
    return disc(name,m,(x,0,0),r,length,b,True)


def ring(name,m,p,r,t):
    bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=t,
                                    major_segments=48,minor_segments=8,location=p)
    return finish(bpy.context.object,name,m)


def print_on(s,m,p,w,h):
    bpy.ops.object.text_add(location=p)
    o = bpy.context.object
    o.data.body = s
    o.data.offset = .009
    o.data.resolution_u = 4
    o.data.align_x = o.data.align_y = 'CENTER'
    bpy.ops.object.convert(target='MESH')
    o.dimensions.x, o.dimensions.y = w,h
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(bpy.context.object,'Print '+s,m)


def screw(x,y,z,r=.036):
    disc('Pan head',steel,(x,y,z),r,.015,.006)
    box('Driver slot',dark,(x,y,z+.008),(r*1.52,r*.28,.002),0,.62)


def resistor():
    barrel('Ceramic',ivory,0,.135,.69,.045)
    for sign in (-1,1):
        barrel('Coating',ivory,sign*.275,.161,.182,.047)
        barrel('Ferrule',steel,sign*.372,.075,.045)
    for i,(x,m) in enumerate(zip([-.264,-.105,.016,.264],[copper,dark,red,gold])):
        barrel('Value band '+str(i),m,x,.164 if i in (0,3) else .138,.052,.002)


def battery():
    barrel('Steel cell',steel,0,.24,.895,.024)
    barrel('Sleeve',dark,.095,.244,.66)
    barrel('Copper top',copper,-.327,.245,.21)
    barrel('Separator',gold,-.218,.245,.012)
    barrel('Insulator',black,-.455,.182,.029)
    barrel('Anode',chrome,-.49,.088,.072)
    barrel('Contact',chrome,.448,.19,.028)
    print_on('+',white,(-.325,0,.248),.129,.129)
    print_on('-',white,(.336,0,.248),.096,.031)
    print_on('DC',ivory,(.042,0,.247),.285,.143)


def capacitor():
    box('Potted film',blue,origin,(.69,.408,.45),.048)
    box('Seal',slate,(0,0,-.198),(.69,.406,.049),.019)
    for s in [-1,1]:
        barrel('Feedthrough',steel,s*.38,.056,.111)
        box('Plate',white,(s*.042,.03,.228),(.025,.161,.004),0)
        box('Trace',white,(s*.135,.03,.228),(.18,.021,.004),0)
    print_on('FILM',white,(0,-.111,.228),.22,.058)


def diode():
    barrel('Epoxy package',dark,0,.154,.64,.029)
    barrel('Cathode',ivory,.214,.156,.085,.003)
    print_on('D',white,(-.05,0,.158),.105,.105)
    for s in (-1,1):
        barrel('Seal',slate,s*.338,.088,.056)
        barrel('Tin',steel,s*.368,.05,.06)


def current_source():
    disc('Body',aqua,origin,.349,.383,.03)
    disc('Face',dark,(0,0,.19),.298,.032)
    ring('Rim',steel,(0,0,.202),.30,.012)
    box('Arrow',white,(-.008,0,.211),(.384,.039,.006),0)
    for s in (-1,1):
        box('Chevron',white,(.13,.061*s,.211),(.184,.04,.006),0,-s*pi/4)
        screw(0,s*.227,.208,.025)


def switch():
    box('Housing',dark,origin,(.91,.488,.324),.04)
    box('Frame',steel,(0,0,.16),(.878,.45,.048),.018)
    box('Track',black,(0,0,.187),(.759,.357,.026),.012)
    for s,m in [(-1,green),(1,red)]:
        box('Window',m,(s*.18,0,.2),(.35,.293,.01),.004)
        print_on('I' if s<0 else 'O',white,(s*.18,0,.209),.035 if s<0 else .13,.15)
        screw(s*.408,0,.189,.024)
    slide = box('Slider',ivory,(-.18,0,.256),(.378,.337,.098),.025)
    for i in range(-2,3):
        ridge = box('Grip',steel,(i*.055,0,.05),(.022,.231,.016),.007)
        ridge.parent = slide


def inductor():
    barrel('Ferrite',slate,0,.137,.79)
    for s in (-1,1):
        barrel('Bobbin',dark,s*.364,.231,.082,.011)
        barrel('Terminal',gold,s*.41,.081,.043)
    curve = bpy.data.curves.new('Winding','CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth,curve.bevel_resolution = .030,2
    spline = curve.splines.new('POLY')
    spline.points.add(240)
    for i,pt in enumerate(spline.points):
        a = i*pi/12
        pt.co = (-.304+.608*i/240,.172*cos(a),.172*sin(a),1)
    coil = bpy.data.objects.new('Winding',curve)
    bpy.context.collection.objects.link(coil)
    coil.data.materials.append(copper)
    bpy.ops.object.select_all(action='DESELECT')
    coil.select_set(True)
    bpy.context.view_layer.objects.active = coil
    bpy.ops.object.convert(target='MESH')


def led():
    disc('Flange',dark,origin,.323,.124,.021)
    ring('Reflector',chrome,(0,0,.062),.273,.015)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=20, radius=.257,location=(0,0,.056))
    dome = finish(bpy.context.object,'Epoxy package',red)
    for f in dome.data.polygons:
        f.use_smooth = True
    for s in (-1,1):
        barrel('Pad',steel,s*.336,.068,.134)
    box('Cathode flat',ivory,(.294,0,.071),(.035,.19,.014))
    for u,v,r in [(-.095,.103,.038),(-.033,.143,.014)]:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=r,
            location=(u,v,.056+math.sqrt(.256**2-u*u-v*v)-r*.67))
        finish(bpy.context.object,'Lens reflection',white)


def meter(unit):
    barrel('Shunt housing',slate,0,.122,.78)
    for s,m in [(-1,red),(1,black)]:
        barrel('Jack',m,s*.408,.129,.135,.017)
        barrel('Collar',gold,s*.475,.072,.036)
    disc('Case',dark,origin,.379,.36,.025)
    ring('Rim',chrome,(0,0,.177),.345,.025)
    disc('Dial',ivory,(0,0,.18),.326,.024)
    for i in range(-10,11):
        a = i*.117
        box('Scale',red if i>7 else dark,(.265*sin(a),.265*cos(a),.194),
            (.010,.064 if i%5==0 else .035,.003),0,-a)
    print_on(unit,dark,(0,-.128,.195),.139,.142)
    box('Pointer',red,(-.081,.094,.199),(.016,.257,.008),.003,.716)
    disc('Pivot',slate,(0,0,.205),.035,.023)
    screw(0,0,.217,.022)


def motor():
    disc('Can',steel,origin,.416,.482,.027)
    ring('Seam',chrome,(0,0,.233),.387,.018)
    disc('End bell',slate,(0,0,.24),.354,.032)
    for i in range(12):
        a = i*pi/6
        if i%6:
            box('Vent',black,(.291*sin(a),.291*cos(a),.257),(.046,.083,.01),.004,-a)
        else:
            screw(0,.294*cos(a),.26)
    for s,m in [(-1,red),(1,dark)]:
        barrel('Brush',m,s*.437,.089,.129)
    disc('Bearing',gold,(0,0,.26),.201,.043)
    hub = disc('Rotor',chrome,(0,0,.311),.153,.068,.013)
    for i in range(3):
        a = 2*pi*i/3
        vane = box('Impeller',copper,(.13*sin(a),.13*cos(a),.035),(.073,.193,.038),.015,-a+.31)
        vane.parent = hub
    disc('Shaft',dark,(0,0,.362),.059,.061)


def potentiometer():
    box('Housing',blue,origin,(1.13,.888,.396),.054)
    disc('Recess',dark,(0,0,.199),.379,.019)
    for i in range(-6,7):
        a = i*pi/8
        box('Index',white,(.343*sin(a),.343*cos(a),.21),(.015,.05,.005),0,-a)
    knob = disc('Knob',ivory,(0,0,.247),.281,.104,.021)
    slot = box('Slot',dark,(0,0,.053),(.394,.052,.013))
    slot.parent = knob
    pointer = box('Wiper',red,(0,.178,.054),(.037,.148,.01))
    pointer.parent = knob
    for i in range(-1,2):
        box('Lug',gold,(i*.48,-.463,0),(.133,.14,.076))
        print_on('W' if i==0 else str(i+2),white,(i*.48,-.36,.205),.061,.064)
    for s in (-1,1):
        screw(s*.46,.328,.20,.051)


def board():
    box('Backing',slate,(0,0,-.064),(6.07,3.54,.085),.036)
    for s in (-1,1):
        box('Bank',ivory,(0,.613*s,.033),(6.06,1.097,.142),.027)
        box('Rail',ivory,(0,1.465*s,.033),(6.06,.573,.142),.027)
        for col in [1,5,10,15,20,25,30]:
            print_on(str(col),slate,((col-15.5)*.19,1.088*s,.106),.053*len(str(col)),.074)
    # Recessed square socket mouths as a single mesh with sloping walls.
    vertices, faces = [],[]
    for row,z in enumerate([-.95,-.76,-.57,-.38,-.19,.19,.38,.57,.76,.95,-1.30,-1.49,1.49,1.30]):
        n = 30 if row<10 else 25
        for sign in (-1,1):
            if row<10:
                print_on('JIHGFEDCBA'[row],slate,(2.913*sign,-z,.106),.06,.079)
            else:
                m = red if row%2==0 else blue
                print_on('+' if row%2==0 else '-',m,(2.82*sign,-z,.106),.103,.103 if row%2==0 else .024)
        if row>=10:
            box('Bus stripe',m,(0,-z+(.085 if row%2 else -.085),.106),(5.23,.019,.003),0)
        for col in range(n):
            x = (col-(n-1)/2)*.19
            start = len(vertices)
            for radius,h in [(.065,.105),(.041,.114)]:
                vertices.extend((x+radius*a,-z+radius*b,h) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)])
            for j in range(4):
                k = (j+1)%4
                faces.append(tuple(start+idx for idx in (j,k,k+4,j+4)))
            faces.append(tuple(start+idx for idx in range(4,8)))
    mesh = bpy.data.meshes.new('Sockets')
    mesh.from_pydata(vertices,[],faces)
    sockets = bpy.data.objects.new('Sockets',mesh)
    bpy.context.collection.objects.link(sockets)
    mesh.materials.append(mat('Socket rim',(.245,.238,.222)))
    mesh.materials.append(black)
    for face in mesh.polygons:
        face.material_index = int(face.index%5==4)


builders = dict(resistor=resistor,battery=battery,capacitor=capacitor,current_source=current_source,
                diode=diode,led=led,switch=switch,inductor=inductor,ammeter=lambda:meter('A'),
                voltmeter=lambda:meter('V'),motor=motor,potentiometer=potentiometer,breadboard=board)
for i,name in enumerate([*builders,'nmos','pmos']):
    old = set(bpy.data.objects)
    if name in builders:
        builders[name]()
    else:
        bpy.ops.import_scene.gltf(filepath=str(out/(name+'.glb')))
    items = set(bpy.data.objects)-old
    bpy.ops.object.select_all(action='DESELECT')
    for o in items:
        o.select_set(True)
    if name in builders:
        bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_animations=False)
    group = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(group)
    for o in items:
        for collection in list(o.users_collection):
            collection.objects.unlink(o)
        group.objects.link(o)
        o.name = name + ' ' + o.name
        if not o.parent:
            o.location.x += (i%4-1.5)*2 if i<12 else [-2,2.55,4.7][i-12]
            o.location.y += 3.6-i//4*1.65 if i<12 else -2.95
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out/'component_library.blend'))
