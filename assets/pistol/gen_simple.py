# Pistola genérica low-poly (unidades: cm, eje X = cañón hacia adelante, Z arriba)
import math
V=[];F=[];G=[]  # verts, faces(idx), groups
def box(name,cx,cy,cz,sx,sy,sz,shear=0.0):
    b=len(V)
    for dx in(-1,1):
        for dy in(-1,1):
            for dz in(-1,1):
                x=cx+dx*sx/2+shear*dz*sz/2; V.append((x,cy+dy*sy/2,cz+dz*sz/2))
    i=lambda dx,dy,dz:b+((dx>0)*4+(dy>0)*2+(dz>0))+1
    q=[(i(-1,-1,-1),i(-1,1,-1),i(-1,1,1),i(-1,-1,1)),(i(1,-1,-1),i(1,-1,1),i(1,1,1),i(1,1,-1)),
       (i(-1,-1,-1),i(-1,-1,1),i(1,-1,1),i(1,-1,-1)),(i(-1,1,-1),i(1,1,-1),i(1,1,1),i(-1,1,1)),
       (i(-1,-1,-1),i(1,-1,-1),i(1,1,-1),i(-1,1,-1)),(i(-1,-1,1),i(-1,1,1),i(1,1,1),i(1,-1,1))]
    G.append((name,q))
def cyl(name,x0,x1,cy,cz,r,n=12):
    b=len(V)
    for x in(x0,x1):
        for k in range(n):
            a=2*math.pi*k/n; V.append((x,cy+r*math.cos(a),cz+r*math.sin(a)))
    q=[]
    for k in range(n):
        k2=(k+1)%n; q.append((b+k+1,b+k2+1,b+n+k2+1,b+n+k+1))
    q.append(tuple(b+k+1 for k in reversed(range(n)))); q.append(tuple(b+n+k+1 for k in range(n)))
    G.append((name,q))
# version simple: 9 piezas sin solapes coplanares
box("slide", 0.5,0,3.3, 19.0,2.6,2.2)
cyl("muzzle", 10.0,10.6,0,3.1,0.55,8)
box("frame", 2.5,0,1.5, 15.0,2.4,1.0)
box("grip", -6.6,0,-3.4, 4.4,2.8,9.0, shear=0.28)
box("magbase", -7.9,0,-8.2, 4.8,3.0,0.6)
box("tg_front", 1.6,0,-0.6, 0.6,0.9,3.2)
box("tg_bottom", -0.9,0,-2.0, 5.0,0.9,0.5)
box("trigger", -1.0,0,-0.2, 0.5,0.5,1.8, shear=-0.25)
box("sight_front", 9.4,0,4.65, 0.7,0.35,0.5)
box("sight_rear", -8.2,0,4.65, 0.8,1.6,0.5)
with open("pistol.obj","w") as f:
    f.write("# Pistola generica low-poly - SlenderHunter\nmtllib pistol.mtl\n")
    for v in V: f.write("v %.4f %.4f %.4f\n"%v)
    for name,q in G:
        mat="grip_mat" if name in("grip","magbase") else ("metal_mat" if name=="muzzle" else "black_mat")
        f.write(f"o {name}\nusemtl {mat}\n")
        for face in q: f.write("f "+" ".join(map(str,face))+"\n")
open("pistol.mtl","w").write("newmtl black_mat\nKd 0.04 0.04 0.045\nKs 0.25 0.25 0.25\nNs 60\n\nnewmtl grip_mat\nKd 0.07 0.06 0.055\nKs 0.05 0.05 0.05\nNs 10\n\nnewmtl metal_mat\nKd 0.18 0.18 0.19\nKs 0.6 0.6 0.6\nNs 120\n")
print(len(V),"verts",sum(len(q) for _,q in G),"faces")
