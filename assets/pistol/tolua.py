# Convierte pistol.obj -> pistol_mesh.lua (triangulado, normales planas, color por material)
V=[];out_v=[];out_n=[];out_c=[];tris=[]
col={"black_mat":(0.04,0.04,0.045),"grip_mat":(0.07,0.06,0.055),"metal_mat":(0.18,0.18,0.19)}
mat="black_mat"
def nrm(a,b,c):
    u=[b[i]-a[i] for i in range(3)];v=[c[i]-a[i] for i in range(3)]
    n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];l=sum(x*x for x in n)**.5 or 1
    return [x/l for x in n]
for l in open("pistol.obj"):
    p=l.split()
    if not p: continue
    if p[0]=="v": V.append(tuple(map(float,p[1:])))
    elif p[0]=="usemtl": mat=p[1]
    elif p[0]=="f":
        poly=[V[int(i)-1] for i in p[1:]]; n=nrm(*poly[:3]); b=len(out_v)
        for q in poly: out_v.append(q); out_n.append(n); out_c.append(col[mat])
        for k in range(1,len(poly)-1): tris+= [b,b+k+1,b+k]  # UE: orden horario visto de frente
f=open("pistol_mesh.lua","w")
f.write("-- generado por tolua.py desde pistol.obj (cm)\nreturn {\n")
f.write(" v={"+",".join("{%.3f,%.3f,%.3f}"%x for x in out_v)+"},\n")
f.write(" n={"+",".join("{%.3f,%.3f,%.3f}"%tuple(x) for x in out_n)+"},\n")
f.write(" c={"+",".join("{%.3f,%.3f,%.3f}"%x for x in out_c)+"},\n")
f.write(" t={"+",".join(map(str,tris))+"},\n}\n")
print(len(out_v),"verts",len(tris)//3,"tris")
