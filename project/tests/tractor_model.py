# Traktora (Collada .dae) pārvēršana par GLB: daļas apvieno pēc materiāla, pieliek krāsas tekstūras, mērogo līdz 3,1 m garumam.
# Lietošana: python3 tests/tractor_model.py <mape ar model.dae un textures/> <mērķis.glb>; pēc tam tests/import_tree.gd --name=tractor --raw
import sys, trimesh
from PIL import Image
from xml.etree import ElementTree as ET
src, out = sys.argv[1], sys.argv[2]
NS = '{http://www.collada.org/2005/11/COLLADASchema}'
owner = {}
for part in ET.parse(src+'/model.dae').getroot().iter(NS+'instance_geometry'):
    link = part.find('.//'+NS+'instance_material')
    owner[part.get('url')[1:]] = link.get('target')[1:] if link is not None else 'x'
scene = trimesh.load(src+'/model.dae', force='scene')
groups = {}
for node in scene.graph.nodes_geometry:
    matrix, name = scene.graph[node]
    mesh = scene.geometry[name].copy(); mesh.apply_transform(matrix)
    groups.setdefault(owner.get(name, 'x'), []).append(mesh)
low, high = scene.bounds
scale = 3.1/(high[2]-low[2])
result = trimesh.Scene()
for key, parts in groups.items():
    mesh = trimesh.util.concatenate(parts)
    mesh.apply_translation([-(low[0]+high[0])/2, -low[1], -(low[2]+high[2])/2]); mesh.apply_scale(scale)
    image = Image.open('%s/textures/%s_albedo.jpg' % (src, key)).convert('RGB').resize((512, 512))
    mesh.visual = trimesh.visual.TextureVisuals(uv=mesh.visual.uv, material=trimesh.visual.material.PBRMaterial(name=key, baseColorTexture=image, roughnessFactor=0.9, metallicFactor=0.0))
    result.add_geometry(mesh, geom_name=key)
result.export(out)
