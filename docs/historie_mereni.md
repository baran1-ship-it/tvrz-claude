# Odkaz Havrana – měření, změny, příčiny a zlepšení (přehled 2. 12. 2026)

Výtah z `docs/mereni_verze.md` (všechna měření Míši na tabletu Xiaomi Pad 8) a `docs/predani.md`.
Čísla = ms na snímek (p50 = běžný snímek, p95 = nejhorších 5 %). 33,3 ms = 30 FPS. Záseky = snímky nad 40 ms.
Značky: **NAMĚŘENO** (změřený rozdíl), **OVĚŘENO** (oprava potvrzená měřením), **VYVRÁCENO**, **PODEZŘENÍ**.

## A. Co nejvíc brzdilo (seřazeno podle naměřeného vlivu)
| # | Příčina | Jak jsme to zjistili | Vliv |
|---|---|---|---|
| 1 | **Teplo tabletu (škrcení)** | 0.99991: stejné úseky studené p95 28–38, na konci trasy 94–126 | 2–3× pomalejší snímky po ~15–20 min |
| 2 | **Stínový průchod slunce přes trávu** | 0.9999 a 0.99992: tráva bez stínu ≈ úplně bez trávy | louka p50 28 → 21 (unshaded ≈ 17–18), p95 86 → 53 |
| 3 | **Stín slunce v lese a na louce** | 0.99996 varianta bez stínu slunce | les p95 85 → 42, louka 57 → 35 |
| 4 | **Stíny ohňů a louči** (6 průchodů krychle) | 0.99994, Míša 6. 11. | ves p95 78 ms, záseky 4–12 s → bez stínů 27–38 ms |
| 5 | **Změna rozlišení 3D za hry** | 0.99993 auto kvalita | zásek 1 359 a 1 369 ms při každé změně |
| 6 | **Postavy – přepočet kostry** (sukně, hlava, pružiny) | 0.999994 varianta „postavy stojí“ 17 ms × vše 26–32 | +9–12 ms p50 ve vsi |
| 7 | **Terén jako celé sítě** (bez dlaždic) | 0.9999991 varianta dlaždice | tvrz-cesta 47 → 33, louka 36 → 24 ms |
| 8 | **Koruny stromů v lese** (překryv průhledných listů) | 0.99996 les bez korun | les p50 −13 ms |
| 9 | **3D 100 %** | 0.99995 | les p50 57 / p95 122 (při 70 % 17–34) |
| 10 | **Zápis deníku diagnostiky čekal na vlákno** | 0.99997 → 0.99998 | každý krok automatiky zásek 2,7–3,5 s → 33–170 ms |
| 11 | **Fyzika 30 Hz** | 0.999996 hostinec | p95 41 → 69, 204 záseků → zůstává 60 Hz |
| 12 | **Trojúhelníková kolize hostince** | 0.999997 panel | hráč 28 ms fyziky (move_and_slide + schod) |
| 13 | **První vykreslení nového místa po instalaci** (keš shaderů ovladače) | 0.999997/0.999998: 2. trasa téže verze bez špiček | jednorázové špičky 0,5–3 s v 1. průjezdu |
| 14 | **Množství kresleného u vjezdu do vsi** | 0.999998 | ves-vjezd 810 kreslení, 2,28 M troj. – nejhorší úsek |
| 15 | **Paměť** (textury nových dílů mimo zmenšení) | 0.999999 | VRAM 887 → 1145 MB, zamrznutí po ~44 min |

## B. Co pomohlo (ověřená zlepšení)
| Verze | Změna | Výsledek |
|---|---|---|
| 0.67–0.74 | sekání odstraněno (rádce) | „poslední dobrá“: špiček 0/30, nejdelší 22–44 ms |
| 0.9995 | panel měření vypnutý při trase | panel sám stál 7–10 ms; trasa 17–24 ms bez záseků |
| 0.99993 | **pevných 30 FPS** (auto) | zahřátý p95 77–118 → 37–46, obraz se nezměnil |
| 0.99994 | **stíny ohňů na tabletu vypnuté** | ves p95 78 → 27–38 ms |
| 0.99995 | záseky skriptů pryč (lide, predmety) | skripty 692–957 ms → 3–8 ms |
| 0.99995 | Game Turbo v tabletu | les 57/122 → 49/94 (jeden běh, teplo nerozlišeno) |
| 0.99997 | **jádro korun + stínové těleso stromů** (z Pucharta) | les p95 85 → 40, louka 57 → 31, skály 55 → 31 |
| 0.99997 | **sdílené textury předmětů** | VRAM 948 → 786 MB (glb 310 → 28 MB) |
| 0.99998 | diag nečeká na zápis | kroky automatiky 2,7–3,5 s → 33–170 ms |
| 0.999995 | **omezení modifikátorů postav** (sukně 4, hlava 6 nejbližších) | ves 27 → 19, mlýn 32 → 20, hostinec 27 → 20 |
| 0.999995 | obloha se přepočítá jen při změně | PC 24 → 7 ms (tablet NEOVĚŘENO) |
| 0.999996 | déšť: sběr materiálů po částech | začátek deště 357 → 86 ms |
| 0.999996 | cesta ke krčmě opravena | ves-vjezd špička 206 → 33 ms |
| 0.999999 | jeden plánovač snímku, LOD dílů, odpojené modifikátory, strop 8 animací | ves 31 → 23, hostinec 26 → 19, tvrz-cesta 25 → 19; uzlů −11 tis. |
| 0.9999991 | **terén na dlaždicích s LOD** | tvrz-cesta −14 ms, louka −12, trojúhelníky −35 až −60 % |
| 0.9999993 | (paměť, plánovač…) | trasa poprvé celá bez pádu; tvrz-cesta 47 → 28, ves-dvory 44 → 31 |
| 0.9999994 | pevných 30 FPS jako výchozí | drift na konci trasy zmizel (>40 ms 180 → 5) |

## C. Co nepomohlo nebo bylo vyvráceno
- **Tráva do 50 m** (0.9995, 0.9996): beze změny – cena trávy je zblízka, ne v dálce.
- **Tráva GPU (prototyp)** (0.9998, 0.999997): v šumu, žádný přínos → vypnutá.
- **Ořez karet trávy** (0.9999): v šumu.
- **Dohled × 0,6** (0.999999, 0.9999991): nepomáhá – dálky nejsou příčina.
- **Nižší rozlišení na 0.9991** (55 → 70 %): FPS beze změny (tehdy brzdilo jiné).
- **Postavy: řidič sukně, úchopy, modifikátory, animace, chůze LOD jednotlivě** (0.999991–0.999993): každé zvlášť nic,
  vliv byl až v součtu přepočtu kostry (viz A6).
- **Nové modely postav** (PC 0.999993): stejně drahé jako staré.
- **Mlha nad toky, les za mapou, houštiny** (0.9999994): v šumu.
- **Kroky automatiky samy** (0.99996): nedělají 2–4 s záseky (byl to zápis deníku).
- **„shadery +0“** v panelu nic nedokazuje (Compatibility čítač vrací vždy 0) – kompilace shaderů NEZMĚŘENO.

## D. Vývoj hlavních úseků (p50 „vše“, ms; od 0.9999994 pevných 30 FPS → p95)
| Verze (datum) | tvrz-cesta | louka | les | ves | hostinec | pozn. |
|---|---|---|---|---|---|---|
| 0.9995 (3. 11.) | 17–24 všude | | | | | 3D 55 %, první úplná tabulka |
| 0.9999 (4. 11.) | 27 | 28 | 35 | 24 | – | tráva se stínem |
| 0.99993 (6. 11.) | 23 | 24 | 30 | 24 | – | studený tablet |
| 0.99995 (9. 11.) | – | 35 | 57 | 25 | 25 | 3D 100 % |
| 0.99997 (11. 11.) | 28 | 27 | 35 | 25 | 17 | 3D 80 %, jádro korun |
| 0.99999 (13. 11.) | 21 | 25 | 27 | 30 | 28 | 3D 75 %, postavy +8–10 |
| 0.999995 (14. 11.) | 27 | 26 | 32 | 19 | 20 | omezení modifikátorů |
| 0.999998 (15. 11.) | 25 | 24 | 33 | 27 | 27 | |
| 0.999999 (16. 11.) | 19 | 19 | 29 | 23 | 19 | plánovač, LOD dílů |
| 0.9999993 (18. 11.) | 28 | 24 | 28 | 30 | 23 | celá trasa bez pádu |
| 0.9999994 (18. 11.) p95 | 37 | – | 49 | 36 | 37 | pevných 30 FPS, kůň-louka 65 |
| 0.9999995 → 0.99999992 | | | | | | **NEOVĚŘENO NA ZAŘÍZENÍ** |

## E. Paměť (grafika VRAM, MB)
849 (0.99992) → 902 (0.99993) → 949 (0.99995) → **786** (0.99997, sdílené textury) → 741 (0.99999) → 887 (0.999998)
→ **1145** (0.999999, nové díly – zamrznutí) → 1067 (0.9999991) → 1099 (0.9999993) → 1091 (0.9999994) → 0.9999995:
−62 MB (kovárna, sdílené textury rostlin) – od té doby NEOVĚŘENO. Halda kolem 1,7–1,8 GB (varování nad 1,2 GB).

## F. Neměřené verze (čekají na Měřicí trasu)
| Verze | Datum | Co se změnilo (možný vliv na výkon) |
|---|---|---|
| 0.9999995 | 24. 11. | dlaždice terénu v exportu, hmota lesa, citlivé sítě bez auto LOD, interiér po částech, louka bez nových bufferů |
| 0.9999996 | 26. 11. | nový kůň Hero Horse, 10 nových vesničanů (NPC Characters) |
| 0.9999997–0.9999999 | 26.–27. 11. | opravy postav (T-póza, oči), kůň (hlava při stání, klus, chvění), krčma – výkon bez cílené změny |
| 0.99999991 | 28. 11. | husté louky za vsí (les ubírá trávu jen světlem), břehy příkopu, postavy 12–14 tis. troj., kůň pase klipem |
| 0.99999992 | 29. 11. | **MSAA 4× na tabletu (test)**, vlasy vesničanů 2048 |

**Doporučené příští měření:** 0.99999992 – trasa jednou s MSAA (výchozí) a jednou bez (Nastavení → Vyhlazování hran),
paměť po 10 min; sledovat pády (Puchart: v 0.58–0.59 s MSAA tablet padal).

## G. Poučení pro měření (z historie)
- 1. trasa po instalaci má jednorázové špičky (keš shaderů) → měřit 2×, porovnávat 2. trasu.
- Bez aplikací na pozadí, bez wifi, tablet vychladlý; teplo dělá 2–3× horší čísla po 15–20 min.
- Varianta platí jen proti „vše“ ve stejném běhu; rozdíl < 5 ms p95 nebo < 10 % nad30 = šum.
- Panel měření (plný) sám stojí 7–10 ms – při trase vypnutý.
