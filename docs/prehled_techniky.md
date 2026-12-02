# Odkaz Havrana – jak hra šetří a přitom drží scénu (přehled 2. 12. 2026, verze 0.99999992)

Souhrn z pravidel (`pravidla/`), kódu a měření. Čísla jsou z dat hry; co není změřené na tabletu, je NEOVĚŘENO.
Tablet: Xiaomi Pad 8 (Adreno 825), Godot 4.4.1.

## 1. Základ
| Co | Nastavení | Proč |
|---|---|---|
| Renderer | Compatibility (OpenGL ES 3) | Vulkan v 4.4 padal při vstupu do hry; OpenGL méně VRAM |
| Rozlišení 3D | pevně 75 % (`kvalita.json meritko_3d`), HUD ostrý | brzdí pixely; za běhu se NIKDY nemění (zásek 1,36 s) |
| Snímky | pevných 30 FPS (33,3 ms) | rovnoměrný pohyb, méně tepla |
| MSAA | 4× – TEST od 0.99999992 (Míša 29. 11.) | tráva má alpha-to-coverage; rozhodne Měřicí trasa |
| Rozpočty | GPU textury ≤ 400 MB, buffery ≤ 200 MB, RAM procesu ≤ 1,2 GB, záseky > 40 ms = chyba | `pravidla_modelu.json rozpocet`, ZÁVĚR_tablet_grafika |
| Zakázáno | stíny bodových světel na tabletu, shadery se screen texture, primitiva místo modelů | měření 6. 11. a pravidla Míši |

## 2. Svět a plochy
- Mapa ~1,2 × 1,6 km. Terén z Blenderu, stavba v pevném pořadí **terén → cesty → budovy → voda → vegetace → předměty**,
  pozdější krok nehýbe dřívějším; každý díl je záznam v datech (žádné záplaty). Hlídají to `test_smyslu`, `zasazeni`.
- **Terén na dlaždicích 128 m s LOD** (`teren_dlazdice.json`): 3 úrovně, 751 tis. / 219 tis. / 109 tis. troj.;
  původní síť terénu se nekreslí, slouží jen pro kolize a dotazy výšek.
- **Okluze**: `use_occlusion_culling` s okluzory terénu a domů (co je za kopcem nebo za domem, se nekreslí).
- Voda: pás podél osy toku (hladina jen klesá), odraz z panoramatu + fresnel (bez kopie obrazovky a druhého kreslení).

## 3. Vzdálenosti a LOD (podle tříd, `pravidla/pravidla_modelu.json`)
| Třída | Trojúhelníky LOD0 / LOD1 / LOD2 | Přepnutí (m) | Stín |
|---|---|---|---|
| Strom | 12 000 / 3 000 / 2 (impostor – karta) | 60 / 120 / 900 | jen LOD0 |
| Keř | 1 500 / 300 / 2 | 30 / 70 / 150 | ne |
| Stavba | 40 000 / 12 000 / 3 000 | 40 / 120 / 600 | LOD0 |
| Skála | 3 000 / 800 / 150 | 40 / 120 / 500 | LOD0 |
| Předmět | 2 000 / 400 | 20 / 40 / 80 | LOD0 |
| Postava | 14 000 / 3 000 | 15 / 60 | LOD0 |
| Zvíře | 4 000 / 800 / impostor | 30 / 80 / 200 | LOD0 |
- LOD se přepíná hlavně podle velikosti na obrazovce (tablet práh 10 px), vzdálenost je záloha.
- **Domy vsi**: podrobné do 30 m, pak vlastní střední stupeň z Blenderu (barva ve vrcholech, 1 materiál) do 75 m
  na tabletu, dál obal. **Díly staveb**: podrobné do 35 m, hrubé od 75 m, obal od 130 m.
- **Automatické LOD Godotu jsou u citlivých sítí VYPNUTÉ** (`lod_import.json`) – 3× rozbily data (mizející dům,
  rybník bez vody, létající hřiby). LOD jen vlastní z Blenderu.
- **Dálka**: keře do 400 m, stromy a obzor do 2,5 km; mezi 250–700 m impostory stromů tmavnou, modrají a zvětší koruny
  → souvislá hmota lesa jako v KCD (`les_podrost.json dalka`).
- **Louka**: trsy do 80 m (úsporně 50), buňky podle vzdálenosti (64 m blízko, 128 m dál), hustota plná do 15 m
  a slábne do 40 m; tráva GPU MultiMesh, les ubírá trávu jen světlem pod korunami.

## 4. Světlo
- **Jediný stín = slunce** (4 pásma, dosah podle kvality, tablet 60 m; automatika umí zkrátit na 25 m).
- Obloha jako okolní světlo, tone mapping ACES, **záře (glow) zapnutá** (Míša 29. 11.: „dělá hezky hrad“), mlha
  a vzdušná perspektiva.
- **Ohně, krby, louče**: svítí jen 7 nejbližších (mobil bere max. 8 světel na model), vzdálená plynule zhasnou
  (28 + 8 m), noční jen v noci. **Na tabletu bez stínů** – měření 6. 11.: se stíny p95 78 ms, bez nich 27–38 ms.
- **Místnosti** (45 záznamů) mají vlastní okolní světlo; uvnitř se světlo oblohy ztlumí o 95 % (interiér není šedý).
- Shadery světel se předehrávají při startu (jinak zásek při prvním zobrazení).

## 5. Místnosti a interiéry (princip KCD2 – portály)
- Předměty místnosti se kreslí, jen když je hráč uvnitř, nebo vidí dovnitř otvorem (okno/dveře míří k hráči a jsou
  před kamerou) – `portaly.gd`, `predmety.gd`.
- Hráč uvnitř budovy: svět za zdmi se skrývá po částech (1 ms na snímek, aby to nesekalo), louka jen do 20 m.
- Předměty uvnitř domů vsi jen do 12 m; drobnosti tvrze (sklep, kuchyně, síň…) do 200 m.

## 6. Postavy a zvířata
- Dohled postav 70 m. Animace: plná do 25 m (jen pár nejbližších), 10 snímků/s do 45 m, 4 snímky/s dál; nejvýš
  8 přepočtů animace za snímek. Hlava sleduje hráče jen zblízka.
- Vesničané 12–14 tis. troj., vlasy 2048 (od 0.99999992), tělo a hlava 1024.
- Předměty mají **body** (sloty, vstupy, zakázané zóny – `predmety_body.json`), nikdo nesmí stát v ohni (test).

## 7. Načítání bez záseků
- Plánovač: na tabletu 2 ms za snímek, nejvýš 1 těžká úloha za snímek; rostliny se načtou do 115 m, uvolní za 145 m.
- Louka: 4 ms za snímek, nahrávání 256 KB/snímek po dávkách 256 instancí.
- Kolize po buňkách 32 m; částice: plamen do 60 m, kouř do 250 m.
- Data hry (~2,9 GB) jsou v balících stažených zvlášť; mění se jen balíky, které se změnily.

## 8. Automatická kvalita (jen v extrému)
- Spouští ji teplo (Android Thermal API, rezerva pod 0,85) nebo dlouhý pokles (p95 > 38 ms), nebo málo paměti
  (volná RAM < 350 MB, grafika > 1 000 MB). **Rozlišení nemění.** Po zchladnutí se vrací.
- Kroky (jemné → nouzové): stíny slunce zkrácené na 25 m, předměty/postavy bez stínu, bez záře, tráva do 50 m.

## 9. Textury a paměť
- Komprese ETC2 + mipmapy u všech. Limity: modely 1024, rostliny 512 (stromy, skály 1024), mlýn 512, vlasy 2048.
- Sdílené textury (rostliny, předměty, díly staveb) jednou, ne v každém modelu (ušetřeno ~50 MB duplicit).

## 10. Měření
- **Měřicí trasa** (Nastavení, 135 úseků, varianty s vypnutými skupinami) – každé vydání do `docs/mereni_verze.md`.
- Poslední celé měření **0.9999994 (18. 11.)**, pevných 30 FPS, p95: tvrz-cesta 37 ms, ves 36, hostinec 37, les 49,
  louka s koněm 65. Od té doby (nové postavy, kůň, MSAA, husté louky) **NEOVĚŘENO NA ZAŘÍZENÍ**.

Podrobnosti: `docs/ZAVER_tablet_grafika.md`, `docs/predani.md`, `docs/rozpracovane/vfbench_29_11_srovnani.md`.
