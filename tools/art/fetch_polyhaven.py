# Downloads the chosen Poly Haven models (CC0, 1k glTF) with previews and logs them in ASSET_LICENSES.csv.
import json, os, csv, urllib.request
PICKS = [  # need, asset id, pick/backup
 ('chalkboard','standing_chalkboard_01','pick'), ('tube light','mounted_fluorescent_lights','pick'),
 ('hostel bed','vintage_day_bed','pick'), ('hostel bed','old_bed_frame','backup'),
 ('cupboard','painted_wooden_cabinet_02','pick'), ('cupboard','painted_wooden_cabinet','backup'),
 ('canteen vessel','brass_pot_01','pick'), ('canteen vessel','pot_enamel_01','backup'), ('canteen pan','brass_pan_01','pick'),
 ('compound gate','large_iron_gate','pick'), ('dumpster','metal_trash_can','pick'),
 ('storage rack','worn_metal_rack','pick'), ('night tree','dead_tree_trunk','pick'),
]
def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent':'asset-fetch/1.0'}), timeout=60).read()
def save(path, url):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if not os.path.exists(path): open(path,'wb').write(get(url))
have = open('ASSET_LICENSES.csv').read()
info_all = json.loads(get('https://api.polyhaven.com/assets?t=models'))
for need, aid, kind in PICKS:
    try:
        g = json.loads(get('https://api.polyhaven.com/files/'+aid))['gltf']['1k']['gltf']
        d = f'art_source/downloads/polyhaven/{aid}'
        save(f'{d}/{aid}.gltf', g['url'])
        for rel, f in g.get('include', {}).items():
            assert not rel.startswith('/') and '..' not in rel
            save(f'{d}/{rel}', f['url'])
        save(f'art_source/downloads/_previews/{aid}.png', f'https://cdn.polyhaven.com/asset_img/thumbs/{aid}.png?height=256')
        inf = info_all[aid]; tris = inf.get('polycount')
        if d not in have:
            csv.writer(open('ASSET_LICENSES.csv','a')).writerow([f'{d}/{aid}.gltf', f'https://polyhaven.com/a/{aid}', ', '.join(inf['authors']), 'CC0', '2026-12-14', f'{need} ({kind}); {tris} tris' + (' - DECIMATE' if tris and tris>3000 else '')])
        print('ok', need, aid, tris, kind)
    except Exception as e:
        print('FAIL', need, aid, type(e).__name__, e)
