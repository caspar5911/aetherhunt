"""Original Aetherhunt quadruped, authored in metres. No imported meshes/motions.
blender -b -t 2 -P tools/art/build_bristleback.py
Exports the reviewed original quadruped; rendered inspection/contracts gate publication.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector, Matrix, Quaternion
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(Path(__file__).resolve().parent))
from quadruped_motion import foot_target, knee_point
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=60
PARTS=[]
def mat(name, color, rough=.8):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough
 return m
hide=mat('Ochre hide',(.35,.155,.065));warm=mat('Shoulder highlights',(.48,.24,.095));dark=mat('Charcoal bristles',(.075,.055,.045));ivory=mat('Old ivory',(.86,.73,.45));hoof=mat('Split hooves',(.055,.06,.055));nose=mat('Dark muzzle',(.20,.095,.075));eye=mat('Amber eyes',(1,.48,.065),.35);black=mat('Eyes and nostrils',(.012,.018,.015),.45);moss=mat('Moss green',(.18,.28,.12))
# All joints exist before any clips are authored. Root is fixed; leg IK is baked in-place.
joints=[('Root',(0,0,0),(0,0,.5),None),('Torso',(0,0,1.6),(0,-.6,1.6),'Root'),('Head',(0,-1.2,1.8),(0,-2,1.8),'Torso'),('Tail',(0,1.7,1.8),(0,2.4,1.8),'Torso')]
LEGS=[]
for fore,y in [(True,-.95),(False,1.15)]:
 for side,x in [('L',.87),('R',-.87)]:
  u=('UpperArm.' if fore else 'UpperLeg.')+side;l=('LowerArm.' if fore else 'LowerLeg.')+side;f=('Hand.' if fore else 'Foot.')+side
  k=knee_point(y,1.25,y,.18,.78,.72,1 if fore else -1)
  joints.extend([(u,(x,y,1.25),(x,*k),'Root'),(l,(x,*k),(x,y,.18),u),(f,(x,y,.18),(x,y-.3,.18),l)])
  LEGS.append(dict(fore=fore,side=side,x=x,y=y,u=u,l=l,f=f))
a=bpy.data.armatures.new('BristlebackSkeleton');ARM=bpy.data.objects.new('BristlebackRig',a);bpy.context.collection.objects.link(ARM);bpy.context.view_layer.objects.active=ARM;ARM.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for name,h,t,parent in joints:
 b=a.edit_bones.new(name);b.head=h;b.tail=t
 if parent:b.parent=a.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT');ARM.select_set(False)
def bind(o,bone,material):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 o.data.materials.append(material);g=o.vertex_groups.new(name=bone);g.add(list(range(len(o.data.vertices))),1,'REPLACE')
 mod=o.modifiers.new('Skin','ARMATURE');mod.object=ARM;o.parent=ARM
 for p in o.data.polygons:p.use_smooth=True
 PARTS.append(o);o.select_set(False);return o
def mesh(name,vs,fs,bone,material):
 m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);return bind(o,bone,material)
def loft(name,rings,bone,material,n=16):
 # y,z centre and horizontal/vertical radii; deliberate shoulder/rump/head profiles.
 vs=[];fs=[]
 for y,z,rx,rz in rings:
  for j in range(n):
   q=math.tau*j/n;vs.append((rx*math.cos(q),y,z+rz*math.sin(q)))
 for i in range(len(rings)-1):
  for j in range(n):fs.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
 fs.extend([tuple(reversed(range(n))),tuple((len(rings)-1)*n+j for j in range(n))]);return mesh(name,vs,fs,bone,material)
def ell(name,p,s,bone,material):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=1,location=p);o=bpy.context.object;o.name=name;o.scale=s;return bind(o,bone,material)
def tube(name,points,radii,bone,material,n=10):
 vs=[];fs=[]
 for i,p in enumerate(points):
  axis=(Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])).normalized();ref=Vector((0,0,1)) if abs(axis.z)<.95 else Vector((0,1,0));u=axis.cross(ref).normalized();v=axis.cross(u)
  for j in range(n):vs.append(Vector(p)+radii[i]*(math.cos(math.tau*j/n)*u+math.sin(math.tau*j/n)*v))
 for i in range(len(points)-1):
  for j in range(n):fs.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
 fs.extend([tuple(reversed(range(n))),tuple((len(points)-1)*n+j for j in range(n))]);return mesh(name,vs,fs,bone,material)
def box(name,p,s,bone,material):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.name=name;o.scale=s
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 bevel=o.modifiers.new('Soft edges','BEVEL');bevel.width=.045;bevel.segments=2;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=bevel.name);return bind(o,bone,material)
loft('Shoulder-led torso',[(1.95,1.55,.25,.35),(1.65,1.55,.78,.72),(.8,1.65,1.02,.91),(-.15,1.75,1.2,1.03),(-.9,1.78,1.18,1.04),(-1.4,1.76,.75,.72)],'Torso',hide)
loft('Wedge head',[(-1.05,1.65,.73,.72),(-1.5,1.65,.8,.67),(-1.95,1.48,.66,.53),(-2.5,1.2,.52,.34),(-2.78,1.18,.5,.28)],'Head',hide)
ell('Nose pad',(0,-2.8,1.18),(.5,.12,.28),'Head',nose)
for sign in [-1,1]:
 ell('Nostril',(sign*.24,-2.904,1.2),(.105,.025,.065),'Head',black)
 ell('Cheek',(sign*.59,-1.9,1.42),(.24,.5,.38),'Head',warm)
 ell('Eye socket',(sign*.69,-1.73,1.93),(.15,.26,.18),'Head',dark)
 ell('Amber eye',(sign*.78,-1.84,1.95),(.06,.12,.10),'Head',eye)
 ell('Pupil',(sign*.822,-1.86,1.96),(.025,.055,.07),'Head',black)
 tube('Brow ridge',[(sign*.72,-1.46,2.06),(sign*.81,-1.8,2.14),(sign*.61,-2.04,2.02)],[.11,.14,.03],'Head',warm)
 tube('Swept_Tusk_'+str(sign),[(sign*.47,-2.36,1.0),(sign*.80,-2.65,1.02),(sign*1.0,-2.77,1.3),(sign*1.01,-2.7,1.65),(sign*.85,-2.59,1.91)],[.19,.18,.125,.075,.008],'Head',ivory)
 # Ears have a dark inner leaf, swept outwards rather than spherical knobs.
 tube('Ear',[(sign*.6,-1.23,2.08),(sign*1.03,-1.10,2.46),(sign*1.15,-.90,2.59)],[.26,.20,.012],'Head',hide)
 tube('Ear inset',[(sign*.74,-1.29,2.16),(sign*1.02,-1.14,2.43)],[.13,.02],'Head',nose)
 # Broad shoulder fur plates break up the barrel contour.
 for j in range(3):
  tube('Shoulder fur',[(sign*1.02,-.8+j*.38,2.25),(sign*1.22,-.38+j*.38,2.02),(sign*1.18,-.14+j*.38,1.71)],[.23,.19,.015],'Torso',warm)
for i in range(9):
 y=-1.25+i*.34;z=2.45+.3*math.sin(math.pi*(i+.5)/10)
 tube('Bristle_Crest_'+str(i),[(0,y,z-.22),(0,y+.08,z+.38),(0,y+.44,z+.48)],[.30,.22,.008],'Torso',dark,n=7)
 # Small pale edges distinguish individual bristle blades from dark foliage.
 if i<5:tube('Bristle_Crest_tip_'+str(i),[(0,y+.12,z+.31),(0,y+.44,z+.48)],[.115,.007],'Torso',ivory,n=7)
tube('Tail',[(0,1.7,1.8),(.12,2.15,1.83),(.26,2.45,1.65),(.18,2.58,1.48)],[.12,.10,.075,.025],'Tail',hide)
ell('Tail tuft',(.18,2.57,1.48),(.17,.18,.22),'Tail',dark)
for leg in LEGS:
 x,y=leg['x'],leg['y'];k=knee_point(y,1.25,y,.18,.78,.72,1 if leg['fore'] else -1)
 tube('Upper limb',[(x,y,1.3),(x,*k)],[.36,.22],leg['u'],hide)
 ell('Knee',(x,*k),(.24,.25,.24),leg['l'],warm)
 tube('Lower limb',[(x,*k),(x,y,.18)],[.20,.16],leg['l'],hide)
 for cleft in [-1,1]:box('Cloven hoof',(x+cleft*.115,y-.09,.16),(.21,.43,.28),leg['f'],hoof)
# Keep all visibly breakable shells as separate nodes; join the remaining skin to limit draw calls.
bpy.ops.object.select_all(action='DESELECT');joined=[o for o in PARTS if not o.name.startswith(('Swept_Tusk','Bristle_Crest'))]
for o in joined:o.select_set(True)
bpy.context.view_layer.objects.active=joined[0];bpy.ops.object.join();joined[0].name='Bristleback_Body'
REST={b.name:b.matrix_local.copy() for b in ARM.data.bones}
def set_matrix(name,matrix):
 ARM.pose.bones[name].matrix=matrix;bpy.context.view_layer.update()
def pose_bone(name,offset=(0,0,0),angles=(0,0,0)):
 from mathutils import Euler
 b=ARM.pose.bones[name];b.location=offset;b.rotation_mode='QUATERNION';rest_rot=ARM.data.bones[name].matrix_local.to_quaternion();b.rotation_quaternion=rest_rot.inverted()@Euler(angles).to_quaternion()@rest_rot
def solve_leg(leg,forward=0,up=0,bob=0):
 x,y=leg['x'],leg['y'];hip=(x,y,1.25+bob);foot=(x,y-forward,.18+up);k=knee_point(hip[1],hip[2],foot[1],foot[2],.78,.72,1 if leg['fore'] else -1);knee=(x,*k)
 for name,p,q in [(leg['u'],hip,knee),(leg['l'],knee,foot)]:
  rot=Vector((0,1,0)).rotation_difference(Vector(q)-Vector(p));set_matrix(name,Matrix.LocRotScale(Vector(p),rot,Vector((1,1,1))))
 set_matrix(leg['f'],Matrix.Translation(Vector(foot)-ARM.data.bones[leg['f']].head_local)@REST[leg['f']])
CLIPS={'Idle':(3,True),'Graze':(3,True),'Walk':(.9,True),'Run':(.62,True),'ChargeWindup':(1,False),'SweepWindup':(1,False),'Sweep':(.22,False),'StompWindup':(1,False),'Stomp':(.18,False),'Recover':(1,False),'SweepRecover':(1,False),'ChargeRecover':(1,False),'HitReact':(.4,False),'Rest':(3,True),'Death':(1.1,False)}
ARM.animation_data_create()
for name,(duration,loop) in CLIPS.items():
 action=bpy.data.actions.new(name);ARM.animation_data.action=action
 frames=round(duration*60)
 for frame in range(frames+1):
  t=frame/frames
  for b in ARM.pose.bones:b.matrix_basis=Matrix.Identity(4);b.rotation_mode='QUATERNION'
  bob=.025*math.sin(t*math.tau) if loop else 0;head=(0,0,0);torso=(0,0,0)
  if name in ('Walk','Run'):bob=(.045 if name=='Walk' else .09)*math.sin(t*math.tau*2)
  if name=='Graze':head=(.25+.1*math.sin(t*math.tau),0,.05*math.sin(t*math.tau))
  if name=='ChargeWindup':head=(.22,0,.025*math.sin(t*math.tau*5));bob=-.09*t
  if name=='SweepWindup':
   pull=min(t/.84,1);release=max(0,(t-.84)/.16);head=(.18*pull,0,-.65*pull*(1-release))
  if name=='Sweep':head=(.18*(1-t),0,.75*t)
  stomp_lift=min(t/.7,1)*(1-max(0,(t-.82)/.18))
  if name=='StompWindup':bob=.25*stomp_lift;torso=(-.23*stomp_lift,0,0)
  if name=='Stomp':bob=-.09*math.sin(math.pi*t)
  if name=='HitReact':head=(.15*math.sin(math.pi*t),0,.2*math.sin(math.tau*t))
  if name=='Rest':bob=-.18+.025*math.sin(t*math.tau);head=(.2,0,0)
  if name=='SweepRecover':head=(0,0,.75*(1-t))
  if name=='ChargeRecover':head=(.22*(1-t),0,0)
  pose_bone('Torso',(0,0,bob),torso);pose_bone('Head',angles=head);pose_bone('Tail',angles=(0,0,.12*math.sin(t*math.tau)))
  bpy.context.view_layer.update()
  for leg in LEGS:
   forward=0;up=0
   if name in ('Walk','Run'):
    offset=(0 if leg['fore']==(leg['side']=='L') else .5)
    forward,up=foot_target(t+offset,1.1 if name=='Walk' else 1.6,.2 if name=='Walk' else .32)
   if name=='StompWindup' and leg['fore']:up=.55*stomp_lift
   if name=='Stomp' and leg['fore']:up=0
   solve_leg(leg,forward,up,bob if name!='Death' else 0)
  if name=='Death':
   pivot=Vector((0,0,1.6));fall=Matrix.Translation(Vector((0,0,-.4*t)))@Matrix.Translation(pivot)@Matrix.Rotation(1.3*t,4,'Y')@Matrix.Translation(-pivot)
   original={leg[key]:ARM.pose.bones[leg[key]].matrix.copy() for leg in LEGS for key in ['u','l','f']}
   set_matrix('Torso',fall@REST['Torso'])
   for leg in LEGS:
    for key in ['u','l','f']:
     set_matrix(leg[key],fall@original[leg[key]])
  for b in ARM.pose.bones:
   for prop in ['location','rotation_quaternion','scale']:b.keyframe_insert(data_path=prop,frame=frame,group=b.name)
 # Linear samples are already baked at 60 Hz; never overshoot foot/contact keys.
 for layer in action.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for curve in bag.fcurves:
     for key in curve.keyframe_points:key.interpolation='LINEAR'
ARM.animation_data.action=bpy.data.actions['Idle'];bpy.context.scene.frame_set(0);bpy.context.view_layer.update()
out=ROOT/'game/assets/models/aether/bristleback.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_yup=True)
print('BRISTLEBACK_CANDIDATE',out.stat().st_size,'bytes',len(CLIPS),'clips')
