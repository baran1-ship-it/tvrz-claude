#!/bin/bash
# Celá stavba podkladů výseku od nuly (nový kontejner): DMR 5G -> mřížky -> toky -> maska -> dlaždice -> textury -> import.
# bash nastroje/postav_vse.sh   (~5 min; stahuje ~80 MB z ČÚZK a ~10 MB z Poly Haven)
set -e
K=$(cd "$(dirname "$0")/.." && pwd)
G=/opt/godot47/Godot_v4.7.2-stable_linux.x86_64   # 13. 11.: godot z PATH je 4.4.1 – importy ve špatném formátu
B=$K/build; mkdir -p $B/dmr
pip install -q pyproj "laspy[lazrs]" numpy scipy pillow pysheds affine 2>/dev/null || true
for s in $(python3 -c "import json;print(' '.join(json.load(open('$K/pravidla/svet/zdroje_dat.json'))['dmr5g_listy']))"); do
	[ -f $B/dmr/$s.laz ] || { curl -sS -o $B/dmr/$s.zip https://openzu.cuzk.gov.cz/opendata/DMR5G/epsg-5514/$s.zip && unzip -oq $B/dmr/$s.zip -d $B/dmr && rm $B/dmr/$s.zip; }
done
cd $B
V=$(python3 -c "import json;v=json.load(open('$K/pravidla/svet/svet.json'))['vysek']['sjtsk'];print(v['x0'],v['y0'],v['x1'],v['y1'])")
O=$(python3 -c "import json;v=json.load(open('$K/pravidla/svet/svet.json'))['obzor']['sjtsk'];print(v['x0'],v['y0'],v['x1'],v['y1'])")
python3 $K/nastroje/dmr_mrizka.py dmr vysek1m $V 1
python3 $K/nastroje/dmr_mrizka.py dmr obzor10m $O 10
python3 $K/nastroje/dmr_mrizka.py dmr prehled5m $O 5
# osy toků (pravidla/svet/voda.json) jsou schválená data – z terénu jen v novém projektu (12. 11.: opakované generování ztratilo
# jména z OSM, mosty se podle jména nenašly a nepostavily); nové vygenerování: smazat voda.json
if [ ! -s $K/pravidla/svet/voda.json ]; then
python3 $K/nastroje/toky.py prehled5m $K/pravidla/svet/osm_toky.json toky_teren.json 0.25
python3 $K/nastroje/voda_hra.py toky_teren.json vysek1m $K
fi
python3 $K/nastroje/stanoviste.py vysek1m $K/pravidla/svet/voda.json $K
bash $K/nastroje/stahni_realne.sh   # biotopy, PPV, DMP 1G -> stanoviště 1393, maska, stromy – PŘED koryty a cestami: přepisuje
#   stanoviste.png a stromy.bin celé (12. 11. večer: běžel po cesty.py → třída cesta zmizela, cesty zarostlé travou a keři)
python3 $K/nastroje/teren_upravy.py vysek1m vysek1m_upr $K   # plošiny, rampa za branou, průrva (hrad_puchart.json; valy jsou v DMR)
python3 $K/nastroje/koryta.py vysek1m_upr vysek1m_kor $K   # koryta potoků zaříznutá do terénu (voda_hra.json koryto)
python3 $K/nastroje/cesty.py vysek1m_kor vysek1m_cesty $K   # cesty (zářez, maska, stromy pryč)
#   pěšiny k zajímavým místům (k_studanka, k_mlyn) jsou osy v cesty_puchart.json; po posunu místa je přepočítá
#   python3 $K/nastroje/pesiny_k_mistum.py $K $B/vysek1m_kor (zajimava_mista.py hlásí ZAJIMAVA_POZOR) – Míša 16. 11.
python3 $K/nastroje/mista_rozmisteni.py vysek1m_cesty vysek1m_mista $K   # stavby nových míst (pravidla/svet/mista.json): domy a plošiny pod nimi
python3 $K/nastroje/luzka_modely.py $K   # lůžka od modeláře (pravidla/svet/luzka.json, Míša 16. 11.): jen Tablet_1K scény, sítě, 1K materiály a textury do hra/modely/luzka + katalog pískoviště (luzko_*); houně do zemljanek
cp $K/pravidla/svet/zajimava_mista.json $K/hra/pravidla/svet/ && python3 $K/nastroje/zajimava_modely.py $K && python3 $K/nastroje/barvy_vrcholu.py $K les && python3 $K/nastroje/zajimava_mista.py vysek1m_mista vysek1m_zaj $K   # zajímavá místa (pravidla/svet/zajimava_mista.json, Míša 15. 11.): modely, poloha, terén, trasy
python3 $K/nastroje/pohyb_mista.py $K   # dveře domů (domy.glb *_Dvere_*) → hra/data/pohyb_mista.json (Míša 13. 11.: funkční dveře ve vsi)
python3 $K/nastroje/teren_dlazdice.py vysek1m_zaj obzor10m $K
cp $K/pravidla/svet/pudy.json $K/pravidla/svet/rozpocty.json $K/pravidla/svet/kontroly_hra.json $K/pravidla/svet/hrad_vzhled.json $K/pravidla/svet/den.json $K/pravidla/svet/mapa_body.json $K/pravidla/svet/pocasi.json $K/pravidla/svet/vykreslovani.json $K/pravidla/svet/ohne.json $K/pravidla/svet/krby.json $K/pravidla/svet/topeni.json $K/hra/data/
mkdir -p $K/hra/textury/zem
for id in $(python3 -c "import json;print(' '.join(v['foto'] for v in json.load(open('$K/pravidla/svet/pudy.json'))['vrstvy']))"); do
	ls $K/hra/textury/zem/${id}_diff_1k.jpg >/dev/null 2>&1 && continue
	curl -s https://api.polyhaven.com/files/$id | python3 -c "
import json,sys; d=json.load(sys.stdin); print(d['Diffuse']['1k']['jpg']['url']); print(d['nor_gl']['1k']['jpg']['url'])" | while read u; do
		f=$(basename "$u"); curl -s -o "$K/hra/textury/zem/${f/_diffuse_/_diff_}" "$u"; done
done
python3 $K/nastroje/pole_textur.py $K
# generované dřeviny (29. 11.: v novém kontejneru chyběly – zdroje stáhne stahni_dreviny.sh): stromy strom2.py (javor, jasan,
# habr, jilm → hra/modely/stromy), ostřice/devětsil/keřová vrba (rostliny_u_vody.py), padlé kmeny (padle_stromy.py)
if [ -x /opt/bl/bin/python ]; then
  export PYTHONHASHSEED=1393   # strom2.py sází náhodu z hash() – pevné semínko = stejné stromy a vrby při každé stavbě
  bash $K/nastroje/stahni_dreviny.sh
  for d in javor jasan habr jilm; do [ -f $K/hra/modely/stromy/${d}_stary.glb ] || /opt/bl/bin/python $K/blender/havran/strom2.py -- $d; done
  [ -f $K/build/rostliny_u_vody/vrba_ker_3.glb ] || /opt/bl/bin/python $K/blender/rostliny_u_vody.py
  mkdir -p $K/hra/modely/rostliny && cp -n $K/build/rostliny_u_vody/*.glb $K/hra/modely/rostliny/
  [ -f $K/hra/modely/rostliny/padly_strom_2.glb ] || /opt/bl/bin/python $K/blender/padle_stromy.py $K
fi
mkdir -p $K/hra/modely/stromy && for m in $(python3 -c "import json;print(' '.join(json.load(open('$K/pravidla/svet/stromy_modely.json'))['varianty']))"); do cp -n $K/../modely/nove/${m}_*.glb $K/hra/modely/stromy/ 2>/dev/null || true; done
python3 $K/nastroje/stromy_lod.py $K/hra/modely/stromy 0.3 1.45
mkdir -p $K/hra/modely/rostliny && for m in $(python3 -c "import json;print(' '.join(m for f in ('byliny','kere') for v in json.load(open('$K/pravidla/svet/'+f+'.json'))['modely'].values() for m in v))"); do [ -f $K/hra/modely/rostliny/$m.glb ] || cp $K/../modely/nove/$m.glb $K/hra/modely/rostliny/ 2>/dev/null || true; done   # byliny a keře z knihovny Havrana (plán E4: každý druh ≥ 3 modely; vlastní generátory – ostřice, devětsil, vrby – blender/rostliny_u_vody.py)
[ -x /opt/bl/bin/python ] && /opt/bl/bin/python $K/blender/stromy_lod_kmen.py $K   # kůra LOD1 decimovaná v Blenderu (plán A4, stromy_modely.json lod1_kmen)
cp $K/pravidla/svet/stromy_modely.json $K/hra/data/
python3 $K/nastroje/cesty_graf.py $K   # síť cest pro rychlé cestování po mapě (Míša 14. 11.)
python3 $K/nastroje/mapa.py $K   # pergamenová mapa z dat (cesty, pěšiny, potoky) – 14. 11.: mapa ze 30. 10. neměla lesní cesty a pěšiny
python3 $K/nastroje/mapa_figurka.py $K $G   # figurky rytíře pro jízdu po mapě
python3 $K/nastroje/mapa_znaky.py $K   # znaky zajímavých míst na mapě (mapa_body.json zajimava.znak_sada) – 17. 11.
cd $K/hra && $G --headless --import > /dev/null 2>&1 || true
cp $K/nastroje/godot/r16_zstd.gd $K/hra/_r16z.gd && $G --headless --path $K/hra -s res://_r16z.gd; rm -f $K/hra/_r16z.gd*
# hrady (návrhy): Blender 4.2 jako modul v /opt/bl (tools/prostredi.sh Havrana)
bash $K/nastroje/stahni_textury_hradu.sh
[ -x /opt/bl/bin/python ] && /opt/bl/bin/python $K/blender/puchart_hrad.py $K && bash $K/nastroje/stahni_skaly_scan.sh && /opt/bl/bin/python $K/blender/skaly.py $K && python3 $K/nastroje/skaly_podklad.py $K && /opt/bl/bin/python $K/blender/kameny_koryta.py $K && python3 $K/nastroje/koryto_kameny.py $K && /opt/bl/bin/python $K/blender/voda.py $K && python3 $K/nastroje/stavby_vegetace.py $K && python3 $K/nastroje/kryt_korun.py $K   # kameny koryt před vodou: hladinu lámou kameny, voda.py z nich peče pěnu (13. 11.); dvojhradí podle zdrojů (staré návrhy: blender/hrady.py $K <id>)
python3 $K/nastroje/stromy_sdilene_textury.py $K/hra/modely/stromy
echo "postav_vse OK"
python3 $K/nastroje/import_velikost.py $K && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)
python3 $K/nastroje/import_stromy.py $K && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)
[ -d $K/hra/modely/predmety_h ] || bash $K/nastroje/predmety_z_havrana.sh   # předměty, menu hráče a pískoviště z Havrana (Míša 10. 11.)
[ -d $B/zdroj_modelar/Seno_1400 ] || (mkdir -p $B/zdroj_modelar && curl -sSL -m 600 -o $B/seno.zip "https://drive.usercontent.google.com/download?id=16P8JpAyu4200ZMkoitR8AaLjzCAYeu8B&export=download&confirm=t" && unzip -oq $B/seno.zip -x "*.blend" -d $B/zdroj_modelar && rm -f $B/seno.zip)   # seno od modeláře (Míšin Disk, Seno_1400.zip)
[ -d $K/hra/modely/seno ] || (python3 $K/nastroje/seno_modely.py $K && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true))   # seno do jeslí + katalog pískoviště (Míša 15. 11.)
python3 $K/nastroje/luzka_modely.py $K --ikony && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)
python3 $K/nastroje/predmety_mist.py $K --ikony && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)   # uhlí, smola, lomový kámen z funkcí míst do katalogu brašny (Míša 16. 11.)   # lůžka do katalogu pískoviště (po predmety_z_havrana), ikony 128 px
# topení od Míšina modeláře (pravidla/svet/topeni.json; zdroj build/zdroj_modelar – stáhne nastroje/stavby_z_havrana.sh): přebalené
# modely do hra/modely/topeni, nádobí do katalogu pískoviště (po predmety_z_havrana – doplní predmety_h.json), trasy průchodu
python3 $K/nastroje/topeni_modely.py $K && python3 $K/nastroje/topeni_trasy.py $K && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)
# stodoly a kůlna usedlostí (Míša 14. 11.: funkční vrata, prkna bez čtverečků): přepíše modely Havrana v predmety_h,
# pak znovu vrata do hra/data/pohyb_mista.json (uzly *_Dvere_* stodol) a import
[ -x /opt/bl/bin/python ] && /opt/bl/bin/python $K/blender/stodoly.py $K && python3 $K/nastroje/pohyb_mista.py $K && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)
[ -x /opt/bl/bin/python ] && [ ! -f $K/hra/modely/predmety_h/kovadlina_1393.glb ] && /opt/bl/bin/python $K/blender/kovadlina.py $K --prac $B/kovadlina && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)   # kovadlina 1393 (Míša 15. 11., KCD2) – jen když chybí, ~50 min Cycles
# sdílené textury předmětů pískoviště (Míša 17. 11.) až po všech, kdo do predmety_h zapisují glb (předměty Havrana, stodoly,
# kovadlina): jedna textura podle obsahu v predmety_h/tex, pak pravidla importu (rozpocty.json textury_vram) a import
python3 $K/nastroje/stromy_sdilene_textury.py $K/hra/modely/predmety_h $K/hra && python3 $K/nastroje/import_velikost.py $K && (cd $K/hra && $G --headless --import > /dev/null 2>&1 || true)
