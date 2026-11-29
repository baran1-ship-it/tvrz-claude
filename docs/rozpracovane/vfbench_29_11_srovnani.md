# VF Bench (Míša, jiná hra) 29. 11. – co z toho plyne pro Havrana

Zdroj: Míšin test VF Bench v2/v3 na stejném tabletu (Xiaomi Pad 8, Adreno 825), Godot 4.7, místnost + 1 postava Daz
Genesis. **Jiná scéna a jiný Godot (4.7 × náš 4.4.1)** – čísla nepřenášet, jen hypotézy k izolovanému měření na
Měřicí trase (pravidlo 2. 11.: podezření → izolovaný test → oprava).

| Zjištění VF Bench | Havran dnes | Závěr |
|---|---|---|
| OpenGL (Compatibility) ≥ Vulkan, VRAM 260–300 vs 700 MB | Compatibility | SHODA, nic neměnit |
| Brzdí pixely (fill-rate): 3D 0,5 = 60 FPS, 1,0 = 34 FPS, 0,75 kompromis | `kvalita.json meritko_3d` 0,75 (Míša 9. 11.) | SHODA |
| Omni stíny = 6 průchodů, 20–25 FPS → nikdy | tablet: stíny ohňů 0 (`kvalita.json`, měření 0.99994 6. 11.: se stíny p95 78 ms, bez 27–38) | SHODA (už zjištěno) |
| Pevný limit 30/45 FPS, bez limitu přehřátí a třes | pevných 30 (`max_fps`) | SHODA; 45 jako volba = možný test |
| Přepnutí stínů/MSAA za běhu = seknutí | rozlišení za běhu neměnit (zásek 1,36 s, CLAUDE.md) | SHODA |
| **MSAA 4× na tile GPU skoro zdarma** | **vypnuto na tabletu** – CLAUDE.md „nikdy MSAA“; důvod 0.57c: únik paměti při 3D (MSAA 4× + 0,55×), ne FPS | **ROZPOR** – v Nastavení přepínač „Vyhlazování hran“ už je → Měřicí trasa s MSAA zap/vyp (FPS, paměť po 10 min). Pravidlo mění jen Míša. MSAA by zároveň otevřelo alpha-to-coverage pro trávu (ZÁVĚR_tablet_grafika ř. 27) |
| Glow/SSAO/DOF drahé (full-screen průchody) | SSAO na mobilu vyp; **glow zapnutý** (daylight.gd, intenzita 0,55) | **ZŮSTÁVÁ ZAPNUTÝ** – Míša 29. 11.: „záři chci, dělá hezky hrad“; neměřit ani nevypínat kvůli výkonu (auto kvalita ji smí ubrat jen v extrému, krok „zare“) |
| ACES, expozice ~0,8 v interiéru | ACES, expozice + interiér 0,1 | jen pro srovnání vzhledu |
| Vlasy pod 2048 = „papír“, tenké prameny mizí; alfa zmenšovat s pokrytím (box 2×2 ×1,15) | vesničané: vlasové textury 1K (`tex1k`), alfa × 1,35 (`muz_npc.json vlasy_textura`) | PODEZŘENÍ k vlasům vesničanů (řídké ofiny, „holé“ temeno) – zkusit 2048 jen pro vlasy (VRAM +3 MB/postava ETC2) |
| Vlasy dvěma průchody (scissor + hloubka, pak blend bez hloubky) | vlasy MASK (ořez 0,5) | Godot: `transparency = ALPHA_DEPTH_PRE_PASS` – měkké okraje pramenů; cena = 2. průchod jen vlasů |
| Kůže: rozmazané normály po kanálech, Iray textury moc světlé, bělmo × 0,83 | NPC kůže světlá (albedo ~217/166/156, na snímcích „bílá“ temena) | PODEZŘENÍ – kompenzace jasu kůže NPC (např. × 0,85) |

## Navržené pořadí (každé zvlášť, varianta Měřicí trasy, zápis do `mereni_verze.md`)
1. MSAA 4× zap (FPS + paměť 10 min; pozor: Puchart si pamatuje, že v Havranovi 0.58–0.59 s MSAA tablet padal – sledovat pády) – nejvíc možného zisku vzhledu (hrany, A2C tráva), rozhodne Míša.
2. ~~Glow vyp~~ – NE, Míša 29. 11. záři chce (hezký hrad).
3. Vlasy NPC 2048 + depth pre-pass, kůže NPC jas – vzhled postav.
4. Limit 45 FPS jako volba – jen pokud trasa drží 30 s rezervou.
