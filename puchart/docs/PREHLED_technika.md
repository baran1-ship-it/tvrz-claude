# Puchart 1393 – jak hru stavíme a šetříme (stav 2. 12. 2026)

Čísla jsou z dat hry (`pravidla/svet/*.json`) a podkladů (`docs/PREHLED.md`, `docs/ZAVER_tablet_grafika.md`).
Tablet Xiaomi Pad 8 (Adreno 825), Godot 4.7.2 Compatibility (OpenGL).

## 1. Základní pravidla
- **Krása i plynulost zároveň.** Výkon se hledá u příčiny (LODy, pečení, rozpočty), ne snížením obrazu.
  3D se kreslí v 75 %, hráč si může změnit (100 / 75 / 60 %).
- **Svět se peče dopředu.** Terén, cesty, stavby, voda a vegetace se postaví na PC, tablet jen načítá.
- **Cíl 30 FPS** (snímek 33,3 ms), mezicíl p95 40 ms. Snímek nad 40 ms = zásek = chyba.
- **Zakázáno:** MSAA (výjimka jen v měřicí trase), kopie obrazovky v shaderu, SSAO, SSR, objemová mlha, SDFGI.
  Materiál nejvýš 13 textur najednou (limit čipu Adreno).

## 2. Rozpočty (strop na snímek)
| co | cíl | strop |
|---|---|---|
| trojúhelníky | 1,5 M | 2,5 M (změřeno na tabletu: 2,1 M = p95 35,7 ms) |
| kreslení (draw calls) | 700 | 1000 |
| paměť procesu | – | 1,25 GB |
| paměť grafiky | – | 700 MB |
| uzly scény | – | 8000 |
| načítání | 20 s | – |

## 3. Terén a plochy
- Dlaždice 250 m. Hustota sítě klesá se vzdáleností: krok 2 m do 200 m, 4 m do 450 m, 8 m do 900 m, dál 16 m.
  Okraje dlaždic kryje „sukně“ (žádné škvíry).
- Obzor 10×9 km jako hrubá síť s krokem 40 m.
- Kolize terénu jen kolem hráče.
- Textury terénu se míchají podle masky stanovišť (louka, les, skála, břeh, cesta) do 4 textur.

## 4. Vzdálenosti a LODy
**Stromy**
- Plný model do 16 m, zjednodušený (LOD1) do 32 m.
- Dál impostor: obrázek stromu ze 2 trojúhelníků, nafocený z více stran.
- Přechod se prolíná 0,25 s (strom nepřeskočí).
- Stíny stromů do 45 m.

**Stavby**
- Podrobný model do 180 m (tablet 120 m). Střední stupeň zatím vypnutý (kreslil černě).
- Dál do 900 m hrubý obal se skutečnými texturami – stavba nikdy nezmizí, mizí spolu s lesem.
- Interiéry a vnitřky krbů do 35 m.
- Drobnosti do 40 m, záhony do 60 m, ploty 140 m (tablet) / 200 m (PC).
- Šindel jako skutečné kusy do 35 m, dál deska s texturou.

**Tráva a byliny**
- Trsy kolem hráče do 48 m, od 14 m řídnou na 35 % (do 34 m).
- Střední pás trávy zhruba 25–150 m.
- Dál porost jen namalovaný v terénu (60–110 m a 110–190 m).
- Byliny a keře se rozpouštějí mezi 22 a 40 m.
- Tráva se ohýbá u nohou hráče.

**Pohyblivé díly**
- Dveře se hýbou do 60 m, řetězy do 120 m, padací most do 250 m.

## 5. Scény (kolik se kreslí podle toho, co je vidět)
- Předpočítaná mapa dohledu (mřížka 40 m × 16 směrů) říká, jak daleko je z místa vidět.
- Typy scény:
  - **A – uzavřená** (les, údolí): kreslí 220–450 m;
  - **B – běžná:** 450–1400 m;
  - **C – panorama** (vyhlídka, let): plných 12 km.
- Konec kreslení skrývá hloubková mlha (nic nevyskočí). Otevírání 4× rychlejší než zavírání.

## 6. Světlo
- **Slunce** se stínem: tablet 1 kaskáda do 40 m.
- **Ohně, krby, louče:** bodová světla bez stínu (stín = další průchod celé scény). Plamen do 40 m, zvuk do 22 m.
- **Místnosti:** hra paprsky pozná, jestli jsi pod střechou a zavřeno i do stran.
  - Uvnitř ubere modré světlo oblohy, přidá teplé.
  - Jas místnosti podle toho, kolik je vidět ven okny a dveřmi.
  - Pod přesahem střechy / na pavlači venkovní světlo bez modrých odlesků oblohy.
- **Atmosféra:** v zapojeném lese hustší šedozelená mlha, opar v údolí Veličky, vzdušná perspektiva, záře 0,55
  (dělá hezký hrad).
- **Zapečené světlo** (lightmapy z Blenderu) – zatím jen v plánu.

## 7. Jak šetříme a pořád máme scénu
- **Data mimo APK:** APK ~64 MB (kód a nastavení), modely/textury/terén ~760 MB si tablet stáhne jako balíky.
- **Textury:** běžně 512–1024 px, 2048 px jen dominanty; hrad barva 512 px, normály 256 px. Vše komprimované (ETC2)
  s mipmapami. Stejné textury se sdílejí (u předmětů −74 MB paměti grafiky).
- **Opakované věci** (tráva, stromy, kameny) po dávkách (MultiMesh), sloty se recyklují – bez záseků z paměti.
- **Strop 30 FPS**, nabídka na 10 FPS (méně tepla).
- **Předehrání shaderů** při startu (bez záseku při prvním zobrazení).
- **Automatika jen v extrému:** p75 snímku nad 40 ms déle než 15 s → ubírá postupně detail, nikdy rozlišení:
  1. přiblíží střední pás trávy,
  2. přiblíží trávu,
  3. přiblíží keře,
  4. a další stupně.

  Pod 36 ms po minutě vrátí. Prvních 20 s po startu se nehodnotí.
- **Hlídači před každou APK:** geometrie (nic nevisí), test smyslu, průchod trasami, rozpočty na 117 místech světa,
  chyby skriptů, tabulka chyb.

## 8. Neověřeno na tabletu
- Vzhled a výkon pásu trávy a porostu v dálce.
- Ohyb trávy.
- Rostliny u vody.
- MSAA 4× – varianty „les msaa4“, „hrad msaa4“, „vyhlidka msaa4“ v měřicí trase ukážou cenu vyhlazení hran.
