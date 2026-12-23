import bpy, json, sys, os
from mathutils import Quaternion, Matrix, Vector
D=json.load(open(sys.argv[-1],encoding='utf-8'))
sys.path.insert(0, os.path.join(os.environ["APPDATA"],"Blender Foundation","Blender","5.2","scripts","addons"))
import motion_lens as ml
ml.register()
sc=bpy.context.scene; sc.render.fps=60
sc.motion_lens_analyze_color=False
C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def pose(r):
    p=C@Vector(r[0:3]); q=(C@Quaternion(r[3:7]).to_matrix()@C.transposed()).to_quaternion(); return p,q,(r[7],r[9],r[8])
res={}
for name,rows in D.items():
    me=bpy.data.meshes.new(name); me.from_pydata([(-.5,0,-.7),(.5,0,-.7),(.5,0,.7),(-.5,0,.7)],[],[(0,1,2,3)])
    ob=bpy.data.objects.new("obj_"+name,me); sc.collection.objects.link(ob); ob.rotation_mode='QUATERNION'
    for i,r in enumerate(rows):
        p,q,s=pose(r); ob.location=p; ob.rotation_quaternion=q; ob.scale=s
        for d in("location","rotation_quaternion","scale"): ob.keyframe_insert(d,frame=i+1)
    sc.frame_start,sc.frame_end=1,len(rows)
    bpy.context.view_layer.objects.active=ob
    a=ml.analyze_motion(bpy.context,profile="STYLIZED_CARTOON",use_cache=False,max_issues=99)
    line={"objeto":[a.overall_score,a.issue_count_total,a.contract["notes"][0]]}
    arm=bpy.data.objects.new("rig_"+name,bpy.data.armatures.new(name)); sc.collection.objects.link(arm)
    bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
    b=arm.data.edit_bones.new("Card"); b.head=(0,0,0); b.tail=(0,0,.7); bpy.ops.object.mode_set(mode='POSE')
    pb=arm.pose.bones[0]; pb.rotation_mode='QUATERNION'; rest=arm.data.bones[0].matrix_local
    prev=None
    for i,r in enumerate(rows):
        p,q,s=pose(r); m=rest.inverted()@Matrix.LocRotScale(p,q,Vector(s))@rest; l,rq,ss=m.decompose()
        if prev and prev.dot(rq)<0: rq=-rq
        prev=rq.copy(); pb.location=l; pb.rotation_quaternion=rq; pb.scale=ss
        for d in("location","rotation_quaternion","scale"): pb.keyframe_insert(d,frame=i+1)
    bpy.ops.object.mode_set(mode='OBJECT')
    for role in("nome_livre","RightHand"):
        try:
            a=ml.analyze_motion(bpy.context,armature_name=arm.name,bone_map=json.dumps({("Card" if role=="nome_livre" else role):"Card"}),profile="STYLIZED_CARTOON",use_cache=False,max_issues=99)
            kinds={}
            for x in a.all_issues: kinds[x.kind]=kinds.get(x.kind,0)+1
            line[role]=[a.overall_score,{k:round(v.score) for k,v in a.category_scores.items()},kinds]
        except Exception as e: line[role]=repr(e)
    print("ML",name,len(rows),json.dumps(line,ensure_ascii=False))
    if name=="Giro_0":
        for fn in("analyze_strike","analyze_exaggeration","create_smear_meshes"):
            try: print("FN",fn,str(getattr(ml,fn)(bpy.context))[:400])
            except Exception as e: print("FN",fn,"ERRO",e)
