"""Original Aetherhunt costume/creature redesign over the existing CC0 animation rigs.
Run: blender -b -t 2 -P tools/art/build_characters.py. Outputs deterministic GLBs.
Coordinates are Blender metres; additions are rigid-weighted to the original bones.
"""
import bpy, math, json
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/assets/models/aether';OUT.mkdir(exist_ok=True)
def mat(name,color,metal=0.0,emit=0.0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*color,1);bs.inputs['Metallic'].default_value=metal;bs.inputs['Roughness'].default_value=.72
 if emit:bs.inputs['Emission Color'].default_value=(*color,1);bs.inputs['Emission Strength'].default_value=emit
 return m
def bind(o,bone,material):
 o.data.materials.clear();o.data.materials.append(material)
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 vg=o.vertex_groups.new(name=bone);vg.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
 mod=o.modifiers.new('AetherRig','ARMATURE');mod.object=ARM
 o.parent=ARM;o.matrix_parent_inverse=ARM.matrix_world.inverted()
 for poly in o.data.polygons:poly.use_smooth=True
 PARTS.append(o);o.select_set(False)
 return o
def ell(name,at,size,bone,material,faceted=False):
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=at)
 o=bpy.context.object;o.name=name;o.scale=size;bind(o,bone,material)
 if faceted:
  for poly in o.data.polygons:poly.use_smooth=False
 return o
def horn(name,points,radii,bone,material):
 vertices=[];faces=[];n=9
 for i,p in enumerate(points):
  axis=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])
  axis.normalize();u=axis.cross(Vector((0,1,0))).normalized();v=axis.cross(u)
  for k in range(n):vertices.append(Vector(p)+radii[i]*(u*math.cos(k*math.tau/n)+v*math.sin(k*math.tau/n)))
 for i in range(len(points)-1):
  for k in range(n):faces.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
 faces.extend([tuple(reversed(range(n))),tuple((len(points)-1)*n+k for k in range(n))])
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update()
 o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);bind(o,bone,material);return o
def bp(bone):return ARM.matrix_world@ARM.data.bones[bone].head_local
def off(bone,delta):return bp(bone)+Vector(delta)
def capsule_between(name,a,b,r,bone,material):
 a=Vector(a);b=Vector(b);o=ell(name,(a+b)/2,(r,r,(b-a).length/2+r*.35),bone,material)
 # ell has transforms applied already: rotate geometry around its centre.
 center=(a+b)/2;q=Vector((0,0,1)).rotation_difference((b-a).normalized())
 for v in o.data.vertices:v.co=center+q@(v.co-center)
 return o
for source,kind in [('hunter_hooded','hunter'),('monster_dino','bristleback'),('monster_dino','moss_golem')]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(ROOT/'game/assets/models'/(source+'.glb')))
 ARM=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 # glTF stores unanimated joint poses on nodes, separately from inverse bind matrices.
 # Blender's action exporter resets unkeyed channels: explicitly preserve those static poses.
 bpy.context.scene.frame_set(0);bpy.context.view_layer.update()
 baseline={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in ARM.pose.bones}
 original_action=ARM.animation_data.action
 for action in list(bpy.data.actions):
  slot=next((s for s in action.slots if s.target_id_type=='OBJECT'),None)
  if slot is None:continue
  ARM.animation_data.action=action;ARM.animation_data.action_slot=slot
  paths=set()
  for layer in action.layers:
   for strip in layer.strips:
    bag=strip.channelbag(slot)
    if bag:paths.update(fc.data_path for fc in bag.fcurves)
  for b in ARM.pose.bones:
   for prop,value in zip(['location','rotation_quaternion','scale'],baseline[b.name]):
    if b.path_from_id(prop) not in paths:
     setattr(b,prop,value);b.keyframe_insert(data_path=prop,frame=0,group=b.name)
 ARM.animation_data.action=original_action
 ARM.animation_data.action_slot=original_action.slots[0]
 ARM.data.pose_position='REST';PARTS=[]
 # Imported mesh data and bones use real metre-space after matrix_world is applied.
 bpy.context.view_layer.update()
 jade=mat('Aether_Jade',(0.035,.24,.24));ivory=mat('Aether_Ivory',(.72,.77,.67),.12);gold=mat('Aether_Gold',(.65,.39,.11),.25)
 dark=mat('Aether_Shadow',(.035,.065,.08));gem=mat('Aether_Crystal',(.08,.62,.67),.1,.7)
 stone=mat('Aether_Slate',(.24,.31,.32));moss=mat('Aether_Moss',(.18,.34,.19));hide=mat('Bristleback_Ochre',(.32,.13,.055));bone=mat('Bristleback_Ivory',(.82,.66,.39))
 if kind=='hunter':
  for m in list(bpy.data.materials):
   if m.name.startswith('Aether_'):continue
   target=jade if m.name in ['DarkBrown','Brown','LightBrown'] else (ivory if m.name.startswith('Metal') else None)
   if target:
    for o in bpy.context.scene.objects:
     if o.type=='MESH':
      for slot in o.material_slots:
       if slot.material==m:slot.material=target
  for side in ['L','R']:
   center=off('UpperArm.'+side,(0,0,.025))
   ell('Ivory_Pauldron_'+side,center,(.19,.22,.14),'UpperArm.'+side,ivory)
   ell('Gold_Pauldron_Rim_'+side,center+Vector((0,0,-.06)),(.20,.23,.045),'UpperArm.'+side,gold)
   ell('Aether_Inlay_'+side,center+Vector((0,-.18,.03)),(.055,.035,.06),'UpperArm.'+side,gem)
   ell('Ivory_Knee_'+side,off('LowerLeg.'+side,(0,-.065,-.02)),(.095,.075,.14),'LowerLeg.'+side,ivory)
  ell('Breastplate',off('Chest',(0,-.12,-.06)),(.19,.09,.23),'Chest',ivory)
  ell('Chest_Crystal',off('Chest',(0,-.215,.005)),(.055,.035,.09),'Chest',gem)
  # Layered cloak panels flare from the chest, with an asymmetric split hem.
  for x in [-.13,0,.13]:
   horn('Cloak', [off('Chest',(x,.13,.04)),off('Chest',(x*1.3,.21,-.26)),off('Chest',(x*1.6,.29,-.6))],[.085,.11,.035],'Chest',jade)
  for o in bpy.context.scene.objects:
   if o.type=='MESH' and o.name=='Sword':
    for v in o.data.vertices:v.co.x*=1.16
 elif kind=='bristleback':
  for o in bpy.context.scene.objects:
   if o.type=='MESH':
    for slot in o.material_slots:
     if slot.material and slot.material.name=='Dino_Main':slot.material=hide
     elif slot.material and slot.material.name in ['Dino_Secondary','Dino_Teeth']:slot.material=bone
  # A broad muzzle and swept ivory tusks give the beast a distinct huntable silhouette.
  ell('Bristle_Muzzle',off('Head',(0,-.34,-.04)),(.43,.42,.24),'Head',hide)
  ell('Bristle_Nose',off('Head',(0,-.69,-.01)),(.32,.10,.15),'Head',dark)
  for sign in [-1,1]:
   horn('Swept_Tusk',[off('Head',(sign*.29,-.43,-.13)),off('Head',(sign*.53,-.59,-.08)),off('Head',(sign*.60,-.52,.23)),off('Head',(sign*.48,-.40,.42))],[.12,.105,.065,.006],'Head',bone)
   ell('Brow_Plate',off('Head',(sign*.28,-.17,.31)),(.27,.20,.14),'Head',stone,True)
  for i in range(5):
   horn('Bristle_Crest',[off('Torso',(0,.25,.05-i*.16)),off('Torso',(0,.55,.25-i*.13)),off('Torso',(0,.75,.44-i*.14))],[.18,.12,.005],'Torso',bone)
 else:
  # Original stone body replaces the orc meshes; only its CC0 rig and animation remain.
  for o in list(bpy.context.scene.objects):
   if o.type=='MESH' and not o.hide_render:bpy.data.objects.remove(o,do_unlink=True)
  ell('Stone_Pelvis',off('Body',(0,0,.0)),(.56,.36,.40),'Body',stone,True)
  ell('Stone_Torso',off('Torso',(0,0,.02)),(.65,.38,.55),'Torso',stone,True)
  ell('Crystal_Heart',off('Torso',(0,-.37,.12)),(.20,.12,.25),'Torso',gem,True)
  ell('Plate_chest_plate',off('Torso',(0,-.45,.12)),(.33,.15,.32),'Torso',moss,True)
  ell('Stone_Head',off('Head',(0,0,.03)),(.38,.32,.36),'Head',stone,True)
  for sign,side in [(1,'L'),(-1,'R')]:
   ell('Plate_'+('left_plate' if side=='L' else 'right_plate'),off('UpperArm.'+side,(sign*.12,0,.06)),(.40,.41,.39),'UpperArm.'+side,moss,True)
   capsule_between('Stone_Upperarm',bp('UpperArm.'+side),bp('LowerArm.'+side),.23,'UpperArm.'+side,stone)
   end=bp('Middle1.'+side)
   capsule_between('Stone_Forearm',bp('LowerArm.'+side),end,.28,'LowerArm.'+side,stone)
   ell('Stone_Fist',end,(.39,.34,.40),'LowerArm.'+side,stone,True)
   capsule_between('Stone_Thigh',bp('UpperLeg.'+side),bp('LowerLeg.'+side),.25,'UpperLeg.'+side,stone)
   foot=bp('Foot.'+side)
   capsule_between('Stone_Shin',bp('LowerLeg.'+side),foot,.22,'LowerLeg.'+side,stone)
   ell('Stone_Foot',foot+Vector((0,-.12,.10)),(.30,.40,.20),'Foot.'+side,stone,True)
   ell('Crystal_Eye',off('Head',(sign*.14,-.31,.07)),(.09,.04,.045),'Head',gem)
   horn('Shoulder_Crystal',[off('UpperArm.'+side,(sign*.1,0,.32)),off('UpperArm.'+side,(sign*.22,0,.72))],[.16,.001],'UpperArm.'+side,gem)
  ell('Moss_Crown',off('Head',(0,0,.33)),(.40,.34,.11),'Head',moss,True)
 # Join new skin pieces into one skinned node. Existing material assignments retained.
 bpy.ops.object.select_all(action='DESELECT')
 join_parts=[o for o in PARTS if not o.name.startswith(('Swept_Tusk','Bristle_Crest','Plate_','Crystal_Heart'))]
 if join_parts:
  for o in join_parts:o.select_set(True)
  bpy.context.view_layer.objects.active=join_parts[0];bpy.ops.object.join();join_parts[0].name='Aether_'+kind
 ARM.data.pose_position='POSE'
 bpy.context.scene.frame_set(1)
 bpy.context.view_layer.update()
 # No reference bone shapes/cameras/lights are exported.
 for o in list(bpy.context.scene.objects):
  if o.type not in ['MESH','ARMATURE','EMPTY']:bpy.data.objects.remove(o,do_unlink=True)
 bpy.ops.export_scene.gltf(filepath=str(OUT/(kind+'.glb')),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_apply=False,export_yup=True)
 print('AETHER_EXPORT',kind, (OUT/(kind+'.glb')).stat().st_size)
