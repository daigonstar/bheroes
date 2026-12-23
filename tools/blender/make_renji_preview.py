import bpy, math, os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'art_source', 'previews', 'renji_model')
os.makedirs(OUT, exist_ok=True)

bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    pass

# Materials: a restrained cutscene-friendly palette echoing Renji's sprite.
def mat(name, color, metallic=0.0, rough=0.65, emission=None, strength=0.0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF'); bs.inputs['Base Color'].default_value=(*color,1)
    bs.inputs['Metallic'].default_value=metallic; bs.inputs['Roughness'].default_value=rough
    if emission:
        bs.inputs['Emission Color'].default_value=(*emission,1); bs.inputs['Emission Strength'].default_value=strength
    return m

coat=mat('Midnight charcoal coat',(0.035,0.045,0.075),.15,.48)
coat_hi=mat('Coat edge blue black',(0.075,0.10,0.15),.18,.48)
cloth=mat('Inner graphite cloth',(0.09,0.105,0.14),0,.8)
strap=mat('Harness leather',(0.20,0.12,0.09),0,.75)
metal=mat('Gunmetal fittings',(0.10,0.16,0.20),.75,.3)
orange=mat('Thermal orange',(0.95,0.20,0.035),.35,.28,(1.0,.12,.015),1.8)
cyan=mat('Beacon cyan',(0.03,.55,.72),.25,.25,(.02,.55,.85),1.4)
skin=mat('Warm skin',(0.50,.27,.18),0,.7)
hair=mat('Ink black hair',(0.018,.022,.035),.05,.5)
boot=mat('Reinforced boots',(0.025,.03,.045),.35,.42)

# geometry helpers
def cube(name, loc, scale, material, bevel=.04, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); o=bpy.context.object; o.name=name
    o.dimensions=scale; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rot: o.rotation_euler=rot
    o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new('Soft tailored edges','BEVEL'); mod.width=bevel; mod.segments=2
        o.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL')
    return o

def uv(name, loc, scale, material, seg=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=1, location=loc)
    o=bpy.context.object; o.name=name; o.scale=scale; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(material)
    for p in o.data.polygons:p.use_smooth=True
    return o

def between(name, a, b, radius, material, vertices=12, radius2=None):
    a,b=Vector(a),Vector(b); d=b-a
    if radius2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=d.length, location=(a+b)*.5)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius2, depth=d.length, location=(a+b)*.5)
    o=bpy.context.object;o.name=name;o.rotation_euler=d.to_track_quat('Z','Y').to_euler();o.data.materials.append(material)
    mod=o.modifiers.new('Edge glint','BEVEL');mod.width=.025;mod.segments=2
    o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return o

def poly(name, verts, faces, material):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.materials.append(material);mesh.update()
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
    bevel=obj.modifiers.new('Sewn edge','BEVEL');bevel.width=.035;bevel.segments=2
    obj.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return obj

# Stylized, unrigged static action-ready pose. Front faces camera along negative Y.
# Body / long coat, z from boots 0 to hair 3.3.
uv('Torso silhouette',(0,0,2.12),(.48,.30,.72),coat)
cube('Coat front panel',(0,-.275,2.05),(.60,.10,1.15),coat,.10)
# split coat tails flare behind and to sides
poly('Left split coat tail',[(-.36,.02,1.78),(-.05,.02,1.74),(-.20,.20,.48),(-.58,.18,.30),(-.50,.02,1.0)],[(0,1,2,3,4)],coat)
poly('Right split coat tail',[(.05,.02,1.74),(.37,.02,1.78),(.48,.02,1.0),(.59,.18,.32),(.20,.20,.48)],[(0,1,2,3,4)],coat)
# angular lapels and raised neck guard
poly('Left lapel',[(-.31,-.34,2.78),(0,-.37,2.55),(-.12,-.39,2.27),(-.43,-.31,2.57)],[(0,1,2,3)],coat_hi)
poly('Right lapel',[(.31,-.34,2.78),(0,-.37,2.55),(.14,-.39,2.29),(.43,-.31,2.57)],[(0,1,2,3)],cloth)
cube('High collar',(0,-.02,2.82),(.56,.42,.36),coat_hi,.07)
# layered shoulder panels
for side in (-1,1):
    x=side*.48
    uv('Armoured shoulder',(x,-.01,2.62),(.32,.34,.24),coat_hi)
    cube('Shoulder orange seam',(x,-.31,2.64),(.27,.025,.045),orange,.015)
# arms: bent, guarded; asymmetric silhouette
# left arm hangs outward then bends inward
between('Upper left sleeve',(-.58,0,2.56),(-.82,-.02,2.12),.19,coat_hi)
between('Left forearm',(-.82,-.02,2.12),(-.48,-.29,1.86),.15,coat)
uv('Left glove',(-.46,-.30,1.82),(.14,.13,.13),boot)
# right arm extends across chest toward katana grip
between('Upper right sleeve',(.57,0,2.55),(.78,-.08,2.22),.19,coat_hi)
between('Right forearm',(.78,-.08,2.22),(.45,-.37,2.02),.15,coat)
uv('Right glove',(.43,-.39,2.02),(.14,.12,.13),boot)
# torso details: harness, belt, small buckles
between('Diagonal harness',(-.36,-.34,2.67),(.34,-.34,1.76),.045,strap,8)
cube('Utility belt',(0,-.31,1.60),(.76,.12,.12),strap,.035)
cube('Belt buckle',(0,-.39,1.60),(.16,.045,.14),metal,.02)
for x in (-.28,.28):
    cube('Small utility pouch',(x,-.36,1.52),(.16,.13,.18),coat_hi,.025)
# legs in broad planted stance
between('Left thigh',(-.23,.01,1.56),(-.43,-.01,.78),.20,cloth)
between('Left shin',(-.43,-.01,.78),(-.52,-.13,.24),.135,coat)
between('Right thigh',(.23,.01,1.56),(.46,-.01,.80),.20,cloth)
between('Right shin',(.46,-.01,.80),(.57,-.13,.24),.135,coat)
# knee guards and boots
uv('Left knee guard',(-.43,-.15,.79),(.16,.09,.13),metal)
uv('Right knee guard',(.46,-.15,.81),(.16,.09,.13),metal)
cube('Left boot',(-.53,-.20,.15),(.34,.50,.22),boot,.07)
cube('Right boot',(.60,-.20,.15),(.34,.50,.22),boot,.07)
for x in (-.53,.60):
    cube('Boot toe plate',(x,-.45,.18),(.25,.05,.075),metal,.02)
# head and face
uv('Head',(0,-.025,3.10),(.27,.25,.34),skin,24,16)
# swept dark hair cap and sculpted locks
uv('Hair cap',(0,.005,3.34),(.30,.28,.20),hair,24,16)
for x,z,ang in [(-.20,3.24,-.35),(-.08,3.18,-.15),(.10,3.22,.15),(.22,3.27,.32)]:
    lock=uv('Swept hair lock',(x,-.08,z),(.12,.18,.22),hair,16,10); lock.rotation_euler[1]=ang
# fringe leaves eyes readable
poly('Angular fringe',[(-.26,-.20,3.31),(-.06,-.27,3.35),(.20,-.20,3.30),(.10,-.24,3.12),(-.02,-.25,3.24),(-.18,-.23,3.13)],[(0,1,2,3,4,5)],hair)
# readable face details: focused brows, small eyes, nose bridge, and mouth
face_ink=mat('Face linework',(.055,.028,.025),0,.85)
uv('Left eye',(-.095,-.254,3.12),(.032,.018,.018),face_ink,12,8)
uv('Right eye',(.095,-.254,3.12),(.032,.018,.018),face_ink,12,8)
uv('Left amber iris',(-.096,-.271,3.12),(.010,.008,.011),orange,10,6)
uv('Right amber iris',(.094,-.271,3.12),(.010,.008,.011),orange,10,6)
between('Left brow',(-.16,-.25,3.18),(-.045,-.27,3.20),.018,face_ink,8,.012)
between('Right brow',(.045,-.27,3.20),(.16,-.25,3.18),.012,face_ink,8,.018)
uv('Nose bridge',(0,-.267,3.075),(.028,.025,.055),skin,12,8)
between('Mouth line',(-.055,-.258,2.99),(.055,-.258,2.99),.009,face_ink,8)
# tech earpiece and neck
uv('Neck',(0,-.01,2.82),(.14,.16,.15),skin)
uv('Beacon earpiece',(.27,-.08,3.04),(.07,.07,.08),cyan,12,8)
# Katana held diagonally across the front, orange thermal blade
# hilt at lower left to blade tip upper right
between('Katana grip',(-.48,-.45,1.86),(-.18,-.47,2.08),.055,strap,10)
for t in (.2,.45,.7):
    p=Vector((-.48,-.455,1.86)).lerp(Vector((-.18,-.475,2.08)),t)
    uv('Grip wrap',p,(.065,.06,.035),metal,12,8)
between('Katana guard',(-.20,-.48,2.04),(-.10,-.48,2.17),.035,orange,8)
between('Thermal katana blade',(-.14,-.48,2.12),(.93,-.46,2.90),.045,orange,6,.008)
# blade inset edge as finer bright line
between('Blade hot edge',(-.11,-.515,2.17),(.90,-.495,2.92),.012,mat('Blade core',(1,.56,.18),.1,.25,(1,.35,.05),2.2),5,.002)
# small thermal insignia and seam details
cube('Renji chest insignia',(0,-.345,2.36),(.13,.035,.18),orange,.018)
# slim blue luminous piping on coat
between('Coat cyan piping',(-.35,-.34,2.55),(-.28,-.35,1.85),.012,cyan,6,.006)

# Stage, backdrop and camera utilities
floor=mat('Studio floor',(0.012,.018,.035),.25,.5)
world=bpy.context.scene.world or bpy.data.worlds.new('Night studio');bpy.context.scene.world=world
world.use_nodes=True;world.node_tree.nodes['Background'].inputs['Color'].default_value=(.018,.028,.06,1);world.node_tree.nodes['Background'].inputs['Strength'].default_value=.32
cube('Display plinth',(0,0,-.10),(1.8,1.4,.20),metal,.08)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.22));bpy.context.object.name='Studio floor';bpy.context.object.data.materials.append(floor)

def point(obj, target): obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(name,loc,color,power,size,target):
    bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.name=name;o.data.energy=power;o.data.color=color;o.data.shape='DISK';o.data.size=size;point(o,target)
area('Warm key',(-3,-4,5),(1,.58,.32),500,4,(0,0,1.7))
area('Cool fill',(3,-2,3.8),(.20,.62,1),420,3,(0,0,1.8))
area('Cyan rim',(1,2,4),(.12,.65,1),650,3,(0,0,1.7))
area('Amber rim',(-2,1,2.8),(1,.22,.055),280,2,(0,0,1.8))

def camera(name,loc,target,lens=55):
    bpy.ops.object.camera_add(location=loc);o=bpy.context.object;o.name=name;o.data.lens=lens;point(o,target);return o
scene=bpy.context.scene
scene.render.engine='BLENDER_EEVEE';scene.eevee.taa_render_samples=64
scene.render.resolution_x=900;scene.render.resolution_y=1125;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.film_transparent=False
scene.view_settings.view_transform='AgX'
scene.render.image_settings.color_mode='RGBA'
# Save the standalone, unrigged source before rendering alternate views.
cam=camera('Beauty camera',(4.2,-8.5,4.25),(0,-.05,1.65),58);scene.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'renji_unrigged_preview.blend'))
for name,loc,target in [
    ('01_front_3quarter',(4.2,-8.5,4.25),(0,-.05,1.65)),
    ('02_front',(0,-9.5,3.15),(0,-.05,1.65)),
    ('03_profile',(8.7,-4.8,3.25),(0,0,1.65)),
    ('04_portrait',(2.0,-6.0,4.15),(0,-.05,2.45)),
]:
    cam.location=loc;point(cam,target);cam.data.lens=58 if name!='04_portrait' else 72
    scene.camera=cam
    if name=='04_portrait': scene.render.resolution_x=900;scene.render.resolution_y=900
    else: scene.render.resolution_x=900;scene.render.resolution_y=1125
    scene.render.filepath=os.path.join(OUT,name+'.png')
    bpy.ops.render.render(write_still=True)
