"""Original combat motion/weapon authoring over the recorded CC0 humanoids.
blender -b -t 2 -P tools/art/build_hunter_motion.py
Inputs remain intact. Runtime integration selects the reviewed role-specific outputs.
"""
import bpy, math, sys, json, statistics
from pathlib import Path
from mathutils import Vector, Matrix, Euler, Quaternion
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(Path(__file__).resolve().parent))
from quadruped_motion import knee_point
import hunter_equipment
import hunter_head
FPS=60
OUT=ROOT/'game/assets/models/aether'
CATALOG={}
ARM=None
PARTS=[]
REST={}
BASE={}
BASE_WORLD={}
ADJUSTMENTS=[]
GRIP={}

def activate(action):
 ARM.animation_data.action=action
 if action and action.slots:ARM.animation_data.action_slot=action.slots[0]

def sample_action(action,seconds):
 activate(action)
 frame=float(action.frame_range[0])+seconds*FPS
 bpy.context.scene.frame_set(math.floor(frame),subframe=frame%1)
 bpy.context.view_layer.update()
 return {b.name:b.matrix_basis.copy() for b in ARM.pose.bones}

def restore(poses):
 for b in ARM.pose.bones:
  b.rotation_mode='QUATERNION';b.matrix_basis=poses[b.name]
 bpy.context.view_layer.update()

def world(name):return ARM.matrix_world@ARM.pose.bones[name].matrix

def set_world(name,m):
 ARM.pose.bones[name].matrix=ARM.matrix_world.inverted()@m
 bpy.context.view_layer.update()

def make_world(name,p,q):return Matrix.LocRotScale(Vector(p),q,REST[name].to_scale())

def rotate_world(name,angles):
 current=world(name)
 set_world(name,make_world(name,current.translation,Euler(angles).to_quaternion()@current.to_quaternion()))

def limb(upper,lower,end,target,hint,orientation=None):
 shoulder=world(upper).translation
 upper_len=(REST[lower].translation-REST[upper].translation).length
 lower_len=(REST[end].translation-REST[lower].translation).length
 offset=Vector(target)-shoulder
 d=offset.length
 if d<.001:offset=Vector((0,-1,0))*.001;d=.001
 clipped=max(abs(upper_len-lower_len)+.002,min(d,upper_len+lower_len-.002))
 if abs(clipped-d)>.025:ADJUSTMENTS.append((upper,round(d-clipped,4)))
 goal=shoulder+offset*(clipped/d)
 u=(goal-shoulder).normalized()
 v=Vector(hint)-u*Vector(hint).dot(u)
 if v.length<.001:v=u.cross(Vector((0,0,1)))
 v.normalize()
 a,h=knee_point(0,0,clipped,0,upper_len,lower_len)
 elbow=shoulder+u*a+v*h
 for name,child,start,end_pos in [(upper,lower,shoulder,elbow),(lower,end,elbow,goal)]:
  rest_vector=REST[child].translation-REST[name].translation
  rotation=rest_vector.rotation_difference(end_pos-start)@REST[name].to_quaternion()
  set_world(name,make_world(name,start,rotation))
 q=orientation if orientation is not None else BASE_WORLD[end].to_quaternion()
 set_world(end,make_world(end,goal,q))
 return goal

def material(name,color,metal=0,glow=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=.56;p.inputs['Metallic'].default_value=metal
 if glow:p.inputs['Emission Color'].default_value=(*color,1);p.inputs['Emission Strength'].default_value=glow
 return m

def bind(o,bone,mat):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 o.data.materials.append(mat)
 group=o.vertex_groups.new(name=bone);group.add(list(range(len(o.data.vertices))),1,'REPLACE')
 mod=o.modifiers.new('RigidWeaponRig','ARMATURE');mod.object=ARM
 o.parent=ARM;o.matrix_parent_inverse=ARM.matrix_world.inverted()
 PARTS.append(o)
 for polygon in o.data.polygons:polygon.use_smooth=True
 o.select_set(False)
 return o

def box(name,at,size,bone,mat,bevel=.02):
 bpy.ops.mesh.primitive_cube_add(size=1,location=at);o=bpy.context.object;o.name=name;o.scale=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  mod=o.modifiers.new('CraftedEdges','BEVEL');mod.width=bevel;mod.segments=2
  bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 return bind(o,bone,mat)

def sphere(name,at,size,bone,mat):
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=at);o=bpy.context.object;o.name=name;o.scale=size
 return bind(o,bone,mat)

def rod(name,at,length,radius,bone,mat):
 bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=radius,depth=length,location=at)
 o=bpy.context.object;o.name=name;return bind(o,bone,mat)

def join_parts(parts,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True)
 bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();parts[0].name=name
 return parts[0]

def weapons(role):
 global PARTS
 PARTS=[]
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH' and o.name=='Sword':bpy.data.objects.remove(o,do_unlink=True)
 jade=material('Weapon_Jade',(.055,.27,.27),.15)
 steel=material('Weapon_IvorySteel',(.68,.76,.72),.45)
 bronze=material('Weapon_Bronze',(.63,.40,.14),.4)
 wood=material('Weapon_DarkGrip',(.10,.12,.13))
 crystal=material('Weapon_Aether',(.10,.61,.65),.1,.6)
 grip=REST['Wrist.R'].translation+GRIP['R']
 if role=='sword_and_shield':
  rod('Grip',grip+Vector((0,0,-.07)),.27,.035,'Wrist.R',wood)
  box('Crossguard',grip+Vector((0,0,.13)),(.33,.07,.07),'Wrist.R',bronze)
  # A shaped taper, central fuller and inset crystal distinguish the original blade from a box.
  vertices=[];faces=[]
  for z,width in [(.16,.10),(.35,.115),(.90,.065),(1.08,.004)]:
   for x,y in [(-width,-.025),(width,-.025),(width,.025),(-width,.025)]:vertices.append(grip+Vector((x,y,z)))
  for i in range(3):
   for j in range(4):faces.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
  faces.extend([(3,2,1,0),(12,13,14,15)])
  mesh=bpy.data.meshes.new('Blade');mesh.from_pydata(vertices,[],faces);mesh.update();o=bpy.data.objects.new('Blade',mesh);bpy.context.collection.objects.link(o);bind(o,'Wrist.R',steel)
  box('Fuller',grip+Vector((0,-.028,.49)),(.028,.012,.55),'Wrist.R',jade,.005)
  sphere('BladeGem',grip+Vector((0,-.05,.20)),(.055,.025,.075),'Wrist.R',crystal)
 elif role=='aether_staff':
  rod('StaffGrip',grip+Vector((0,0,.16)),1.55,.035,'Wrist.R',wood)
  for z in [-.5,-.2,.4,.72]:rod('StaffBand',grip+Vector((0,0,z)),.07,.055,'Wrist.R',bronze)
  for side in [-1,1]:
   branch=box('CrownProng',grip+Vector((side*.12,0,.90)),(.07,.09,.38),'Wrist.R',jade)
   # Geometry only, retain the global rest-space positions while canting the prong.
   for vertex in branch.data.vertices:
    center=grip+Vector((side*.12,0,.90));vertex.co=center+Matrix.Rotation(-side*.23,3,'Y')@(vertex.co-center)
  sphere('StaffCrystal',grip+Vector((0,0,1.03)),(.11,.08,.20),'Wrist.R',crystal)
 elif role=='crusher':
  rod('HammerHaft',grip+Vector((0,0,.20)),1.02,.045,'Wrist.R',wood)
  for z in [-.22,.09,.38]:rod('HammerBand',grip+Vector((0,0,z)),.08,.065,'Wrist.R',bronze)
  box('HammerCore',grip+Vector((0,0,.78)),(.58,.40,.34),'Wrist.R',jade,.05)
  for side in [-1,1]:
   box('StrikingFace',grip+Vector((side*.32,0,.78)),(.12,.44,.38),'Wrist.R',steel,.04)
   sphere('HammerRune',grip+Vector((side*.39,-.005,.78)),(.025,.10,.09),'Wrist.R',crystal)
  rod('HammerCollar',grip+Vector((0,0,.59)),.13,.10,'Wrist.R',bronze)
 else:
  box('RifleStock',grip+Vector((0,0,-.23)),(.13,.20,.36),'Wrist.R',jade,.035)
  box('RifleReceiver',grip+Vector((0,0,.05)),(.15,.20,.33),'Wrist.R',steel,.025)
  rod('RifleBarrel',grip+Vector((0,0,.47)),.60,.035,'Wrist.R',wood)
  rod('MuzzleCrown',grip+Vector((0,0,.77)),.08,.060,'Wrist.R',bronze)
  box('RifleForegrip',grip+Vector((0,0,.27)),(.13,.17,.25),'Wrist.R',jade,.02)
  box('RifleSights',grip+Vector((0,-.13,.15)),(.06,.06,.26),'Wrist.R',bronze,.01)
  sphere('RifleAetherCell',grip+Vector((.085,-.02,.08)),(.025,.07,.09),'Wrist.R',crystal)
 # The imported palm lies in XY and its knuckles run along Y. Align the shaft with that grip axis.
 q=Vector((0,0,1)).rotation_difference(Vector((0,-1,0)))
 for part in PARTS:
  for vertex in part.data.vertices:vertex.co=grip+q@(vertex.co-grip)
 join_parts(PARTS,'Rifle' if role=='marksman' else 'Sword')
 if role=='sword_and_shield':
  PARTS=[];left=REST['Wrist.L'].translation+GRIP['L']
  sphere('ShieldWood',left+Vector((0,-.07,0)),(.35,.055,.43),'Wrist.L',jade)
  for side in [-1,1]:box('ShieldRim',left+Vector((side*.30,-.08,0)),(.06,.07,.59),'Wrist.L',bronze)
  box('ShieldSpine',left+Vector((0,-.14,0)),(.06,.045,.70),'Wrist.L',steel,.015)
  sphere('ShieldGem',left+Vector((0,-.17,.06)),(.095,.035,.13),'Wrist.L',crystal)
  q=Vector((0,-1,0)).rotation_difference(Vector((0,0,1)))
  for part in PARTS:
   for vertex in part.data.vertices:vertex.co=left+q@(vertex.co-left)
  join_parts(PARTS,'Shield')


def pose(right,direction,yaw=0,pitch=0,drop=0,left=None,shield=(0,-1,0)):
 return dict(right=Vector(right),direction=Vector(direction).normalized(),yaw=yaw,pitch=pitch,drop=drop,left=Vector(left) if left else None,shield=Vector(shield).normalized())

def ready(role):
 if role=='sword_and_shield':return pose((-.26,-.17,1.12),(-.12,.05,.99),left=(.27,-.20,1.20))
 if role=='aether_staff':return pose((-.16,-.23,1.22),(.1,-.1,.99))
 if role=='crusher':return pose((-.16,-.18,1.23),(-.15,-.15,.98),drop=-.035)
 return pose((-.10,-.22,1.39),(0,-1,.015))

def motion_keys(role,kind):
 a=ready(role)
 if kind=='SlashA':
  wind=pose((-.37,.05,1.46),(-.6,.5,.55),yaw=-.32,left=(.28,-.20,1.24))
  contact=pose((-.05,-.43,1.27),(.5,-.9,.06),yaw=.22,pitch=.10,left=(.27,-.22,1.25))
  follow=pose((.20,-.31,1.27),(.7,-.2,.2),yaw=.35,left=(.24,-.20,1.25))
 elif kind=='SlashB':
  wind=pose((.14,-.25,1.42),(.5,.2,.7),yaw=.32,left=(.27,-.20,1.20))
  contact=pose((-.22,-.42,1.26),(-.55,-.8,.2),yaw=-.18,pitch=.08,left=(.28,-.20,1.23))
  follow=pose((-.40,-.10,1.10),(-.9,.2,.1),yaw=-.32,left=(.28,-.20,1.20))
 elif kind in ['Bash','Charge']:
  wind=pose((-.28,-.12,1.20),(0,0,1),pitch=.08,left=(.31,-.16,1.30))
  contact=pose((-.26,-.16,1.18),(0,-.2,.98),pitch=.26,left=(.12,-.47,1.36))
  follow=pose((-.27,-.16,1.18),(0,0,1),pitch=.16,left=(.16,-.36,1.30))
 elif kind=='Cleave':
  wind=pose((-.37,.01,1.56),(-.7,.4,.6),yaw=-.45,left=(.28,-.20,1.28))
  contact=pose((-.02,-.43,1.26),(.5,-.85,.12),yaw=.20,pitch=.16,left=(.22,-.28,1.25))
  follow=pose((.17,-.30,1.18),(.8,-.1,.2),yaw=.46,pitch=.10,left=(.25,-.20,1.20))
 elif kind=='Slam':
  wind=pose((-.16,-.14,1.70),(0,.2,.98),pitch=-.10,left=(.16,-.15,1.65),shield=(0,-.2,1))
  contact=pose((-.26,-.26,1.15),(0,-.3,.95),pitch=.45,drop=-.45,left=(.14,-.37,1.15),shield=(0,-.8,-.6))
  follow=pose((-.25,-.25,1.18),(0,-.1,1),pitch=.25,drop=-.20,left=(.18,-.30,1.12))
 elif kind in ['Overhead','Sunder','Quake','Vault']:
  wind=pose((-.13,-.10,1.72),(0,.32,.95),pitch=-.12,drop=.015)
  contact=pose((-.10,-.40,1.20),(0,-.42,-.91),pitch=.30,drop=-.10 if kind in ['Sunder','Quake'] else -.04)
  follow=pose((-.10,-.34,1.17),(0,-.50,-.87),pitch=.20,drop=-.08)
 elif kind=='Sidewinder':
  wind=pose((-.22,-.10,1.42),(-.7,.5,.3),yaw=-.40,drop=-.02)
  contact=pose((-.08,-.41,1.26),(.55,-.8,-.15),yaw=.20,pitch=.16,drop=-.05)
  follow=pose((.13,-.29,1.19),(.9,-.15,-.05),yaw=.40,pitch=.12,drop=-.04)
 elif kind in ['Bolt','Pierce'] and role=='aether_staff':
  wind=pose((-.25,-.10,1.52),(-.3,.2,.93),yaw=-.16)
  contact=pose((-.10,-.36,1.36),(0,-.98,.18),pitch=.10)
  follow=pose((-.10,-.30,1.37),(0,-.90,.43),pitch=.06)
 elif kind=='Field':
  wind=pose((-.12,-.12,1.68),(0,0,1),pitch=-.10)
  contact=pose((-.10,-.35,1.37),(0,-.80,-.60),pitch=.14)
  follow=pose((-.12,-.31,1.34),(0,-.7,-.25),pitch=.08)
 elif kind in ['Shot','Implode','Pierce']:
  wind=pose((-.10,-.22,1.45),(0,-1,0),pitch=.04)
  contact=pose((-.10,-.25,1.45),(0,-1,.02),pitch=.05)
  follow=pose((-.10,-.14,1.48),(0,-.99,.14),pitch=-.025)
 elif kind=='Channel':
  if role=='marksman':
   wind=pose((-.10,-.23,1.46),(0,-1,0),pitch=.12)
   contact=pose((-.10,-.27,1.45),(0,-1,0),pitch=.14)
   follow=pose((-.10,-.14,1.48),(0,-.99,.15),pitch=-.03)
  elif role=='crusher':
   wind=pose((-.13,-.10,1.73),(0,.25,.96),pitch=-.12)
   contact=pose((-.10,-.34,1.30),(0,-.6,-.8),pitch=.24)
   follow=pose((-.10,-.28,1.30),(0,-.8,-.45),pitch=.12)
  else:
   wind=pose((-.13,-.12,1.72),(0,0,1),pitch=-.10)
   contact=pose((-.12,-.30,1.52),(0,-.45,.89),pitch=.06)
   follow=pose((-.13,-.25,1.45),(0,-.2,.98))
 elif kind=='Blink':
  wind=pose((-.12,-.26,1.35),(.7,-.3,.65),drop=-.12)
  contact=pose((-.12,-.26,1.35),(.7,-.3,.65),drop=-.12)
  follow=ready(role)
 else:wind=contact=follow=a
 return [(0,a),(.28,wind),(.4,contact),(.52,follow),(1,a)]

def interpolate(keys,t):
 for (ta,a),(tb,b) in zip(keys,keys[1:]):
  if t<=tb+1e-8:
   u=max(0,min(1,(t-ta)/(tb-ta)))
   if ta not in [.28,.4]:u=u*u*(3-2*u)
   result={}
   for k in a:
    if k in ['direction','shield']:result[k]=a[k].slerp(b[k],u)
    elif a[k] is None:result[k]=None
    elif isinstance(a[k],Vector):result[k]=a[k].lerp(b[k],u)
    else:result[k]=a[k]+(b[k]-a[k])*u
   return result
 return keys[-1][1]

def upper_pose(role,p):
 body_delta=world('Body').translation-BASE_WORLD['Body'].translation
 rotate_world('Torso',(p['pitch']*.55,0,p['yaw']*.5))
 rotate_world('Chest',(p['pitch']*.45,0,p['yaw']*.5))
 direction=p['direction'].normalized()
 delta=Vector((0,-1,0)).rotation_difference(direction)@Quaternion(Vector((0,-1,0)),math.pi)
 rq=delta@REST['Wrist.R'].to_quaternion()
 right=limb('UpperArm.R','LowerArm.R','Wrist.R',p['right']+body_delta,(-1,.2,-.25),rq)
 if role=='sword_and_shield':
  left=p['left']+body_delta
  left_delta=Vector((0,0,1)).rotation_difference(p['shield'])
  lq=left_delta@REST['Wrist.L'].to_quaternion()
 else:
  if role=='marksman':along=.18
  else:
   high=max(0,min(1,(right.z-body_delta.z-1.35)/.30));high=high*high*(3-2*high)
   along=-.15+(.35 if role=='aether_staff' else .29)*(1-high)*max(0,direction.z)
  left_delta=delta
  left=right+delta@GRIP['R']+direction*along-delta@GRIP['L']
  lq=left_delta@REST['Wrist.L'].to_quaternion()
 limb('UpperArm.L','LowerArm.L','Wrist.L',left,(1,.2,-.25),lq)
 curl_hand('R',delta)
 curl_hand('L',left_delta)

def curl_hand(side,delta):
 # Finger1 is the palm/metacarpal in this CC0 rig. Curl the three actual finger segments, not the palm.
 sign=1 if side=='L' else -1
 for finger in ['Index','Middle','Ring','Pinky']:
  for joint,degrees in [(1,0),(2,65),(3,135),(4,160)]:
   name=finger+str(joint)+'.'+side
   if name not in REST:continue
   rotation=delta@Quaternion(Vector((0,1,0)),sign*math.radians(degrees))@REST[name].to_quaternion()
   set_world(name,make_world(name,world(name).translation,rotation))
 for joint,degrees in [(1,0),(2,40),(3,65)]:
  name='Thumb'+str(joint)+'.'+side
  if name in REST:set_world(name,make_world(name,world(name).translation,delta@Quaternion(Vector((0,1,0)),sign*math.radians(degrees))@REST[name].to_quaternion()))

def marksman_costume():
 palette={'Grey':(.055,.20,.22),'White':(.62,.68,.63),'Brown':(.035,.075,.085),'Orange':(.5,.31,.12)}
 for m in bpy.data.materials:
  if m.name in palette:
   m.diffuse_color=(*palette[m.name],1)
   if m.use_nodes:m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(*palette[m.name],1)
 ivory=material('Marksman_Armor',(.62,.68,.63),.15)
 jade=material('Marksman_Coat',(.055,.20,.22))
 gold=material('Marksman_Trim',(.55,.35,.13),.3)
 for side,sign in [('L',1),('R',-1)]:
  at=REST['UpperArm.'+side].translation+Vector((sign*.04,0,.035))
  sphere('MarksmanPauldron',at,(.15,.17,.12),'UpperArm.'+side,ivory)
  sphere('MarksmanTrim',at+Vector((0,0,-.045)),(.16,.18,.045),'UpperArm.'+side,gold)
  sphere('MarksmanBracer',REST['LowerArm.'+side].translation,(.09,.10,.10),'LowerArm.'+side,jade)
 sphere('MarksmanVest',REST['Chest'].translation+Vector((0,-.10,-.07)),(.17,.07,.20),'Chest',jade)
 join_parts(PARTS,'Aether_Marksman_Costume')

def full_pose(role,p,t,air=False):
 body=BASE_WORLD['Body'].copy();body.translation+=Vector((0,0,p['drop']))
 set_world('Body',body)
 upper_pose(role,p)
 for side,sign in [('L',1),('R',-1)]:
  foot=BASE_WORLD['Foot.'+side].translation.copy()
  if role=='crusher':foot.x+=sign*.04
  if air and t<.4:foot+=Vector((0,.12,.20))*math.sin(math.pi*t/.4)
  limb('UpperLeg.'+side,'LowerLeg.'+side,'Foot.'+side,foot,(0,-1,.1))

def preserve_static_channels():
 bpy.context.scene.frame_set(0);bpy.context.view_layer.update()
 baseline={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in ARM.pose.bones}
 for action in list(bpy.data.actions):
  activate(action)
  if not action.slots:continue
  slot=ARM.animation_data.action_slot
  paths=set()
  for layer in action.layers:
   for strip in layer.strips:
    bag=strip.channelbag(slot)
    if bag:paths.update(curve.data_path for curve in bag.fcurves)
  for b in ARM.pose.bones:
   for prop,value in zip(['location','rotation_quaternion','scale'],baseline[b.name]):
    if b.path_from_id(prop) not in paths:setattr(b,prop,value);b.keyframe_insert(data_path=prop,frame=0,group=b.name)

def key_pose(action,frame):
 activate(action)
 for b in ARM.pose.bones:
  for prop in ['location','rotation_quaternion','scale']:b.keyframe_insert(data_path=prop,frame=frame,group=b.name)

def linear_keys(action):
 for layer in action.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for curve in bag.fcurves:
     for key in curve.keyframe_points:key.interpolation='LINEAR'

def nominal_speed(source):
 duration=float(source.frame_range[1]-source.frame_range[0])/FPS
 count=max(8,round(duration*FPS));feet={s:[] for s in ['L','R']}
 for i in range(count+1):
  sample_action(source,duration*i/count)
  for s in feet:feet[s].append(world('Foot.'+s).translation.copy())
 speeds=[]
 for points in feet.values():
  floor=min(p.z for p in points)
  for a,b in zip(points,points[1:]):
   if max(a.z,b.z)<floor+.035:
    speed=Vector((b.x-a.x,b.y-a.y)).length/(duration/count)
    if speed>.15:speeds.append(speed)
 return round(statistics.median(speeds),5) if speeds else 2.5

def build(role):
 global ARM,REST,BASE,BASE_WORLD,PARTS,ADJUSTMENTS,GRIP
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=FPS
 input_file='hunter_marksman.glb' if role=='marksman' else 'aether/hunter.glb'
 bpy.ops.import_scene.gltf(filepath=str(ROOT/'game/assets/models'/input_file))
 ARM=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 preserve_static_channels()
 sources={a.name.split('|')[-1]:a for a in bpy.data.actions}
 REST={b.name:ARM.matrix_world@b.matrix_local for b in ARM.data.bones}
 GRIP={side:REST['Middle2.'+side].translation-REST['Wrist.'+side].translation+Vector((0,0,-.035)) for side in ['L','R']}
 BASE=sample_action(sources['Idle_Gun' if role=='marksman' else 'Idle_Sword'],0)
 BASE_WORLD={b.name:world(b.name).copy() for b in ARM.pose.bones}
 ARM.data.pose_position='REST';activate(None);bpy.context.view_layer.update();weapons(role)
 if role=='marksman':PARTS=[];marksman_costume()
 equipment=hunter_equipment.build(role,ARM,REST)
 head=hunter_head.build(role,ARM,REST)
 ARM.data.pose_position='POSE'
 attacks={'sword_and_shield':['SlashA','SlashB','Bash','Cleave','Charge','Slam'],
          'aether_staff':['Bolt','Field','Pierce','Channel','Blink'],
          'crusher':['Overhead','Sidewinder','Sunder','Quake','Vault','Channel'],
          'marksman':['Shot','Implode','Pierce','Channel']}[role]
 metadata={'path':'res://assets/models/aether/hunter_'+role+'.glb','contacts':{},'locomotion_mps':{},'loops':[]}
 ADJUSTMENTS=[]
 for kind in attacks+['Ready']+(['Guard'] if role=='sword_and_shield' else []):
  action=bpy.data.actions.new('Aether_'+kind);activate(action)
  seconds=2.0 if kind in ['Ready','Guard'] else 1.0
  frames=round(seconds*FPS)
  for frame in range(frames+1):
   restore(BASE)
   t=frame/frames
   if kind=='Guard':p=pose((-.27,-.16,1.18),(-.1,.1,1),pitch=.07,left=(.10,-.39,1.48))
   elif kind=='Ready':p=ready(role)
   else:p=interpolate(motion_keys(role,kind),t)
   if kind in ['Ready','Guard']:p['drop']+=.006*math.sin(t*math.tau)
   full_pose(role,p,t,kind in ['Slam','Vault'])
   key_pose(action,frame)
  linear_keys(action)
  if kind in ['Ready','Guard']:metadata['loops'].append(action.name)
  else:metadata['contacts'][action.name]=0.0 if kind=='Channel' else .4
 for source_name in ['Run','Walk','Run_Back','Run_Left','Run_Right']:
  source=sources[source_name]
  duration=float(source.frame_range[1]-source.frame_range[0])/FPS
  speed=nominal_speed(source)
  for guard in ([False,True] if role=='sword_and_shield' else [False]):
   name='Aether_'+('Guard_' if guard else '')+source_name
   action=bpy.data.actions.new(name);frames=max(1,round(duration*FPS))
   for frame in range(frames+1):
    poses=sample_action(source,duration*frame/frames);restore(poses)
    p=pose((-.27,-.16,1.18),(-.1,.1,1),pitch=.07,left=(.10,-.39,1.48)) if guard else ready(role)
    upper_pose(role,p)
    key_pose(action,frame)
   linear_keys(action);metadata['loops'].append(name);metadata['locomotion_mps'][name]=speed
 # The exported default is the role's actual ready stance, not a transient authoring pose.
 activate(bpy.data.actions['Aether_Ready']);bpy.context.scene.frame_set(0);bpy.context.view_layer.update()
 path=OUT/('hunter_'+role+'.glb')
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_yup=True)
 from split_gear_slots import split
 split(path)
 metadata['equipment']=equipment
 metadata['head']=head
 metadata['authoring_reach_adjustments_over_25mm']=len(ADJUSTMENTS)
 metadata['max_authoring_reach_adjustment_m']=max([abs(x[1]) for x in ADJUSTMENTS],default=0)
 CATALOG[role]=metadata
 print('HUNTER_MOTION_EXPORT',role,path.stat().st_size,metadata['locomotion_mps'],'reach',metadata['authoring_reach_adjustments_over_25mm'],metadata['max_authoring_reach_adjustment_m'])

selected=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--role=')),None)
if selected:
 CATALOG=json.loads((ROOT/'game/client/hunter/motion_catalog.gd').read_text().split('const DATA := ',1)[1])
for role in ['sword_and_shield','aether_staff','crusher','marksman']:
 if selected is None or selected==role:build(role)
(ROOT/'game/client/hunter/motion_catalog.gd').write_text('extends RefCounted\n## Generated by tools/art/build_hunter_motion.py; keep source and model exports together.\nconst DATA := '+json.dumps(CATALOG,indent=2)+'\n')
