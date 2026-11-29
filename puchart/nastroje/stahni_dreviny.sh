#!/bin/bash
# Zdroje generovaných dřevin a rostlin u vody (29. 11.: po stavbě od nuly v novém kontejneru chyběly – postup nebyl v gitu):
#  build/tex_cache/listy/LeafSetNNN/  ambientCG LeafSet (CC0) – listy stromů blender/havran/strom2.py (javor, jasan, habr, jilm)
#  build/tex_cache/kury/              Poly Haven kůry 1k (CC0) – strom2.py a keřová vrba v blender/rostliny_u_vody.py
#  build/stazene_rostliny/Foliage001/ ambientCG Foliage001 (CC0) – ostřice; dims/img/BurdockLeaf.png – „Dim's Arboretum“
#                                     (Dim, CC-BY 3.0, opengameart.org/content/dims-arboretum) – devětsil
#  build/padle_stromy/<id>/           Poly Haven dead_tree_trunk_02, dead_tree_trunk (CC0) glTF 1k – blender/padle_stromy.py
# Stahuje jen chybějící. Hlavička User-Agent: Poly Haven výchozí UA odmítá (403).
set -e
K=$(cd "$(dirname "$0")/.." && pwd); UA="puchart-stavba/1.0"; TC=$K/build/tex_cache; SR=$K/build/stazene_rostliny
st() { [ -s "$2" ] || { mkdir -p "$(dirname "$2")"; curl -sSfL -A "$UA" -o "$2.part" "$1" && mv "$2.part" "$2"; }; }
acg() {   # ambientCG sada 2K-PNG do adresáře $2
  [ -s "$2/$1_2K-PNG_Color.png" ] && return 0
  mkdir -p "$2"; st "https://ambientcg.com/get?file=$1_2K-PNG.zip" "$2/$1.zip"; (cd "$2" && unzip -oq "$1.zip" && rm -f "$1.zip")
}
for L in LeafSet001 LeafSet004 LeafSet010 LeafSet013 LeafSet014 LeafSet016 LeafSet018; do acg $L $TC/listy/$L; done
for B in bark_brown_02 jolcham_oak_bark_01 tree_bark_03 trident_maple_bark bark_willow japanese_zelkova_bark; do
  for M in diff nor_gl; do st "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/$B/${B}_${M}_1k.jpg" $TC/kury/${B}_${M}_1k.jpg; done
done
acg Foliage001 $SR/Foliage001
if [ ! -s $SR/dims/img/BurdockLeaf.png ]; then
  st https://opengameart.org/sites/default/files/dims_arboretum.zip $SR/dims.zip
  mkdir -p $SR/dims_x; (cd $SR/dims_x && unzip -oq ../dims.zip)
  mkdir -p $SR/dims/img   # textury jsou zabalené v dim_arboretum.blend
  /opt/bl/bin/python $K/blender/vybal_obrazek.py $SR/dims_x/dim_arboretum.blend BurdockLeaf.png $SR/dims/img/BurdockLeaf.png | grep VYBALENO
  rm -rf $SR/dims_x $SR/dims.zip
fi
for P in dead_tree_trunk_02 dead_tree_trunk; do   # glTF 1k podle seznamu souborů API (gltf + textury)
  [ -s $K/build/padle_stromy/$P/$P.gltf ] && continue
  curl -sSfL -A "$UA" https://api.polyhaven.com/files/$P | python3 -c "
import json,sys; g=json.load(sys.stdin)['gltf']['1k']['gltf']; print(g['url'], '$P.gltf')
for k,v in g['include'].items(): print(v['url'], k)" | while read u f; do st "$u" $K/build/padle_stromy/$P/$f; done
done
echo "DREVINY_ZDROJE OK"
