# Izmaiņu vēsture

## 0.99.37 — vadu griešana no staba, mazākas knaibles

- **Uzkāpšana stabā** (`scripts/scenario_kabile.gd` `pose_cutters()`, `place_climber()`, `climb_pose()`; `scripts/phone_lines.gd`): lietotājs: „lai pārgrieztu vadus partizānam ir jāuzkāpj stabā”. Vadu griezējs pieiet pie staba (0,9 m, nevis 3 m attālumā), ar kāpšļiem uzkāpj līdz traversei (~3,9 m, 0,6 m/s), rokas pārmaiņus tver stabu, kājas abās pusēs; augšā pārgriež vadus un nokāpj, tad iet uz norobežošanas vietu. Spēlētājam uzdevums tagad ir „Uzkāp stabā un pārgriez telefona vadus”; inventārā un misijas aprakstā ir kāpšļi.
- **Mazākas knaibles** (`scripts/wire_cutter.gd`): lietotājs: „šķēres ne tuvu nav tik milzīgas, max 1 m”. Bija 0,74 m garas un karājās šķērsām; tagad ~0,55 m, pie jostas karājas ar rokturiem uz leju.
- **Kritušā biedra knaibles** (`scripts/scenario_kabile.gd` `fetch_cutters()`, `take_cutter()`, `corpse_cutter_near()`): lietotājs: „ja biedrs kritis, tad šķēres var no viņa savākt”. Ja vadu griezēju nošauj, pirms vadi pārgriezti, viņa knaibles paņem: brīvs vadu griezējs, kura līnija jau pārgriezta, vai tuvākais cīnītājs (ne no uguns atbalsta un triecienu grupām), un pats pārgriež to līniju. Spēlētājs var paņemt pats — pie kritušā ar [E]; uzdevumā parādās „Paņem kritušā vadu griezēja knaibles”.

## 0.99.36 — zagšanās uz pozīcijām, ātrāka zīmēšana

- **Zagšanās uz pozīcijām** (`scripts/landscape.gd` `build_sneak()`, `sneak_path()`; `scripts/ally.gd`; `scripts/scenario_kabile.gd`): lietotājs: „ejot uz pozīcijām visām grupām ir jāzogas aiz aizsegiem, lai no mājas neredz un nedzird vairāku simtu metru attālumā”. Misijas sākumā aprēķina, kuras vietas līdz 450 m redz no pagastmājas logiem (aizsedz reljefs, mežs, ēkas). Kad dota pavēle izolēt ciemu, visas grupas iet pa neredzamām vietām: pa mežu, aiz ēkām un pakalniem; klajumā tuvāk par 260 m — noliekušies. Plānotajos ceļos uz izejas pozīciju un vadu griezēju vietām no ēkas redzami 101 m (parastajā ceļā 315 m); ceļi kļūst par 2–28 % garāki. Karti rēķina atsevišķā pavedienā (~2,5 s), tāpēc misijas sākums neaizķeras. Spēlētājam, ja viņu var redzēt no pagastmājas, ekrānā rāda „Tevi var redzēt no pagastmājas — zogies aiz aizsega!”.
- **Apvienotas ēku daļas** (`scripts/mesh_merge.gd`, jauns; `scripts/pagastmaja.gd`, `scripts/site.gd`): pagastmāja un ciema mājas bija uzbūvētas no simtiem atsevišķu kastu, katra — atsevišķs zīmēšanas izsaukums. Kastes ar vienādu materiālu tagad ir vienā tīklā (tās pašas virsotnes un materiāli — izskats nemainās; sadursmes paliek). Pagastmājā 340 → 93 objekti; nodegušas mājas jumts joprojām pazūd, izgāzta loga rāmis — arī.
- **Apvienotas tēlu sīkās daļas** (`scripts/art.gd` `merge_parts()`): pogas, āķi, varavīksnenes, zīlītes ar vienu materiālu — viens tīkls (savējais 38 → 29 tīkli, sargs 25 → 17). Kadrs pirms un pēc — vienāds (`tests/capture36.gd`).
- **Ātrāka redze** (`scripts/sight.gd`): savējo un sargu redzes pārbaude katrā fizikas solī rēķināja veģetācijas augstumu un mežu uz skata līnijas atkal un atkal. Tagad vienā solī vienai vietai — vienreiz, un meža/jaunaudzes šūnas (2 m) atceras. Kabiles scenārija solis 3,6 → 1,0 ms, sarga redze 0,37 → 0,15 ms.
- **Mērījums** (`tests/perf_kabile.gd`, šajā klēpjdatorā, pie pagastmājas 45 m): zīmēšanas izsaukumi 2446 → ~1690, objekti 7495 → ~6700; ar izslēgtu AI 34–41 → 42–44 kadri/s. Ar AI kadri/s svārstās 12–27 abās versijās (dators sakarst), tāpēc salīdzināti izsaukumi un milisekundes.
- `tests/route_probe.gd`, `tests/sneak_map.gd`, `tests/census.gd`, `tests/prof_scenario.gd` — ceļu redzamība, redzamības kartes attēls, objektu skaits, scenārija soļa laiki. Jauna pārbaude `tests/kabile_checks.gd` (zagšanās ceļi).

## 0.99.35 — telefona stabi, vadu griezēji, gultas, uzdevuma josla, pēdas, izpildkomitejas telpas

Lietotāja desmit lūgumi (divās ziņās). Modeļi — lietotāja atsūtītie (Sketchfab; licences — ASSETU-LICENCES.md), ielādēti ar `tests/import_props.gd`.

- **Telefona stabi un vadi** (`scripts/phone_lines.gd`, jauns; `scripts/scenario_kabile.gd` `build_phone_lines()`): no pagastmājas sienas uz Kuldīgu un Sabili iet stabu līnijas (stabs ik 45 m, 7 m augsts, ar šķērskoku un izolatoriem; modelis `assets/models/props/telephone_pole.res`). Četri vadi nokarājas starp stabiem un ir redzami arī no tāluma (tievas caurulītes + 1 pikseļa līnija). Vadu griezēji iet pie sava staba; vispirms vadus novelk līdz rokām, tad griež — vadi rokās, knaibles veras un veras ciet; pēc pārgriešanas gali nokarājas līdz zemei.
- **Vadu griezēji ar knaiblēm** (`scripts/wire_cutter.gd`, jauns; modelis `assets/models/props/bolt_cutter.scn` ar kauliem un animāciju): griezējiem (spēlētājam un savējiem) knaibles pie kreisā sāna; griežot — abās rokās, šautene uz muguras. Knaibles ir arī ekipējumā: mugursomas sarakstā un svarā (`scripts/kit.gd` `extra_items`), misiju izvēlē pie lomas un instruktāžā (`assets/history/missions.json` „ekipejums”, `scripts/mission_browser.gd`).
- **Gultas** (`scripts/pagastmaja.gd` `furnish()`): mansarda guļamtelpā vecās lāviņu-kastes nomainītas ar dzelzs gultām (matracis, palags, spilvens; `assets/models/props/iron_bed.res`). Zem gultas ir brīva vieta — paslēpušies tur palien.
- **Zem gultām mazāk trīc** (`scripts/guard.gd` `cower_step()`): trīcēšana ~4 reizes mazāka, lēnāka un ar pauzēm; guļot zem gultas ķermenis vairs nešūpojas.
- **Uzdevuma josla** (`scripts/game.gd` `show_objective()`, `update_objective()`): ekrāna augšā vidū liels uzraksts „UZDEVUMS: …”, zem tā bulta uz mērķi (pret skata virzienu) un attālums metros. Jauns uzdevums dažas sekundes mirdz zeltaini un parādās paziņojumā. Visās misijās.
- **Ziemas krūmi** (`scripts/site_kabile.gd` `seasonal()`): krūmi, kas modelī ir tikai no lapu kartītēm (bush-01/03/04, mellenes, jāņogas), ziemā palika zaļi. Tagad tie ir pelēkbrūni — nokaltuši zari un vecas lapas.
- **Pēdas atstāj visi** (`scripts/tracks.gd`): sargi, savējie un ciema ļaudis sniegā (un uz zemes) atstāj pēdas. Visas vienā zīmēšanas izsaukumā (MultiMesh, līdz 1600 pēdām, vecākās izzūd pēc ~3 min); tēlus pārbauda 10 reizes sekundē. Pēdu nav guļus, mašīnā, ēkas stāvā, paslēpušos.
- **Rakstveža dzīvoklis 2. stāvā** (`scripts/pagastmaja.gd`, `scripts/scenario_kabile.gd`): lietotājs: „dzīvoklis taču bija 2. stāvā”. Dzīvoklis (ģimene, galds, gultas, plīts) pārcelts uz mansarda labo galu blakus iznīcinātāju guļamtelpai; izpildkomitejas kanceleja (rakstāmgaldi ar rakstāmmašīnām, dokumentu plaukts) — uz 1. stāva labo pusi, ar durvīm no milicijas kabineta. Uzdevumu „paņemt dokumentus” dara trieciengrupa, kad 1. stāvs tīrs. Divi iznīcinātāji, kas gulēja bijušajā kancelejā, tagad guļ guļamtelpā. No dzīvokļa logiem neviens nešauj.
- **Ļeņina portrets un Staļina krūšutēls** (`scripts/pagastmaja.gd`; modeļi `assets/models/props/lenin_portrait.res`, `stalin_bust.res` no lietotāja atsūtītajiem): portrets rāmī milicijas kabinetā un kancelejā, krūšutēls uz postamenta kancelejā starp logiem.
- **Taisnāki ceļi** (`scripts/landscape.gd` `straighten()`): kaujinieku ceļš pa 2 m režģi gāja tikai taisni vai pa 45°, garā ceļā ar „L” veida līkumu (līdz 30–40 m no taisnes). Tagad ceļu iztaisno, kur starp punktiem nav šķēršļu; Kabilē plānotie ceļi uz pozīcijām ir 1–5 % garāki par taisni (bija 6–9 %). Ap pagastmāju uguns atbalsts tik un tā iet apkārt, jo tā vieta ir fasādes priekšā.
- **Ātrdarbība**: stabi vienā MultiMesh (zīmēšanas izsaukumi nav atkarīgi no stabu skaita); uzdevuma joslas teksts tiek pārrēķināts tikai, kad mainās.
- `tests/capture35.gd`, `tests/capture35_office.gd` — pārbaudes kadri; `tests/route_probe.gd`, `tests/route_walk.gd` — ceļu garums pret taisni.

## 0.99.34 — dzīvīgāki tēli

Iestrādāti lietotāja atsūtītie tēlu kustību uzlabojumi (woman.gd, guard.gd, gait.gd, character_pose.gd, art.gd), pielāgoti 0.99.33 kodam; 0.99.33 ātrdarbības LOD saglabāts.

- **Kareivji, sargi, spēlētāja tēls** (`scripts/art.gd` `animate()`): elpošana (krūtis, pleci, ierocis viegli šūpojas), miera stāvoklī galva lēni apskatās, pagriežoties krūtis un galva atpaliek un sasveras, trāpījumā satrūkstas (`hit_flinch` — `guard.gd`, `ally.gd` `take_damage()`, `combat.gd` `hurt()`), jūtamāks atsitiens, pārlādējot skatās uz ieroci un vairs nenoliecas ar visu ķermeni (animācija „PickUp” vairs netiek lietota), lēciens un piezemēšanās plūstoši, apstājoties bremzē lēnāk (pēdas neslīd), pietupiens 0,45 m (bija 0,58). Elpošana, galvas kustība un pagrieziena inerce — tikai tuvāk par 12 m (`DETAIL_FAR`), kā pirksti un seja.
- **Kājas** (`scripts/character_pose.gd`, `scripts/gait.gd` `breath()`, `stance_offset()`): stāvot un tēmējot vai pietupienā kājas izvērstas kaujas stājā; griežoties uz vietas pēdas pārliek; pietupienā ceļi uz āru.
- **Pagriešanās** (`guard.gd`, `ally.gd`, `art.gd` `facing_yaw()`): sargi un biedri pagriežas plūstoši (~0,1–0,2 s), nevis uzreiz.
- **Ciema iedzīvotāji** (`scripts/woman.gd` `animate()`, `turn()`): krīt plūstoši ar saliektiem ceļiem; ejot gurni nolaižas un griežas, krūtis pretī, pēda veļas no papēža uz purngalu; elpo, galva apskatās.

## 0.99.33 — ātrdarbība (Kabile)

Mērīts šajā klēpjdatorā (i7-8650U, GeForce MX130, zemā kvalitāte, 1920×1080) ar jaunu mērījuma skriptu `tests/perf_kabile.gd`. Skaitļi ir no viena datora un svārstās starp palaidieniem ±20 %. Kadros un rokās spēlējot nav skatīts; automātisko testu rezultāts — zemāk.

| Skats | 0.99.32 | 0.99.33 |
|---|---|---|
| Sākums (300 m no ēkas) | ~4–8 kadri/s | ~21 kadrs/s |
| Pie pagastmājas, 43 tēli redzami, AI darbojas | ~8–10 kadri/s | ~23 kadri/s |

- **Kļūdu plūdi** (`scripts/art.gd` `pose_due()`, `scripts/wardrobe.gd`): `get_meta("skeleton",null)` tēlam bez šīs meta katrā fizikas solī rakstīja kļūdu ar izsaukumu ķēdi konsolē un žurnālā (vienā mērījumā 4600 reizes). Tas viens pats Kabilē pie ēkas samazināja kadrus no ~25 līdz ~8 sekundē.
- **Pozu LOD** (`art.gd` `pose_due()`): vienam tēlam pozu rēķina ne biežāk kā reizi zīmētajā kadrā (lēnā datorā fizika iet 2–4 soļus kadrā, un liekās pozas nebija redzamas); attāluma pakāpes 6/15/30/60 m (ik 1./2./3./4. solis), tālāk ik 6., ārpus skata ik 10.
- **Ēnu LOD** (`art.gd` `shadow_lod()`): tēls tālāk par 38 m (augstajā kvalitātē 70 m) ēnu nemet.
- **Domāšanas LOD** (`art.gd` `think_skip()`, `think_glide()`; `scripts/ally.gd`, `scripts/guard.gd` `think()`): savējie un sargi, kas tālāk par 25 m gan no kameras, gan no spēlētāja, redzi, mērķus, šaušanu un ceļu rēķina ik otro fizikas soli ar uzkrāto laiku; starp tiem turpina kustību. Tuvāk — katru soli kā līdz šim. Testos — vienmēr katru soli.
- **Sīkās detaļas** (`art.gd` `far_details()`): pogas, āķi, acis, zobi, aproces, maciņi u. c. (~30 tīklu tēlam) tālāk par 30 m netiek zīmēti un ēnu nemet nekad. Pie ēkas zīmēšanas izsaukumu ~600 mazāk.
- **Reljefs** (`scripts/site.gd` `build_ground()`, `GROUND_TILE`): zemes tīkls (Kabilē ~490 tūkst. trijstūru) sadalīts 48×48 šūnu gabalos — dzinējs nezīmē gabalus ārpus skata. Zemajā kvalitātē zeme ēnu nemet (koku, ēku un tēlu ēnas uz zemes paliek; pazūd tikai pauguru pašēnojums).
- **Fizikas „lavīna”** (`scripts/game.gd`): pēc ļoti lēna kadra dzinējs mēģināja panākt līdz 8 fizikas soļiem, kas nākamo kadru vēl paildzināja. Tagad ne vairāk par 4 — ļoti lēnā brīdī spēle uz mirkli palēninās, nevis iestrēgst.
- Atrasts, bet nav mainīts: katra tēla sejas tīkls ir ~54 tūkst. trijstūru (viss tēls ar šauteni ~85–120 tūkst.), bet mērījumā sejas paslēpšana kadru paātrināja tikai par ~10 %, tāpēc vienkāršotas sejas nav veidotas. Lielākā atlikusī daļa ir tēlu pozas (`animate()` ~0,3 ms ejot, ~0,6 ms tēmējot katram tēlam).
- `tests/perf_kabile.gd` (mērījums), `tests/count_tris.gd` (trijstūri modeļos).

## 0.99.17 — ogu krūmi

Automātiskie testi: visi 930. Kadros skatīti abi dārza krūmi Kliģenes sakņu dārzā dienā un mellene mežā; atsevišķi visi trīs modeļi. Uz Windows nav skatīts; ātrdarbība ar jaunajiem krūmiem nav mērīta.

- Dārzos (`scripts/site.gd` `build_plots()`): katra sakņu dārza malā trīs krūmi pārmaiņus — sarkanā jāņoga un upene (kopā 51). Tuvāk par 55 m (`CURRANT_NEAR`) īsts modelis, tālāk vecais vienkāršais krūms.
  - Sarkanā jāņoga: Arkikon „RibesRubrum - red currant”, https://sketchfab.com/3d-models/ribesrubrum-red-currant-457d9009836d4e1893f4d798506a6d6b , CC BY 4.0; 49 488 trijstūri, caurspīdība no faila Rips_T.
  - Upene: atsūtītais „Black_Currant_Bush.zip” (Currant_01, 3ds Max eksports, 2021). Avots un licence nav zināmi — CGTrader lapa „currant bush 01” varētu būt avots, bet to neizdevās atvērt. No četriem krūmiem ņemts viens un vienkāršots no 385 tūkst. līdz 35 tūkst. trijstūriem (Godot meshoptimizer).
- Mežā (`site.gd` `build_blueberries()`): 700 mellenāju puduri, pa 6–14 cerām (kopā 6876), tikai mežā vismaz 6 m no malas, redzami līdz 40 m. Modelis: rufusrockwell „Blueberry”, https://sketchfab.com/3d-models/blueberry-2d6ec794ac5c45939a7f23cb9d219e10 , CC BY 4.0 — tas ir 1,2 m augsts dārza mellenes krūms, samazināts līdz meža mellenes 20–35 cm. Skaits un lielums ir autora izvēle.
- `tests/import_tree.gd`: jaunas iespējas `--alpha=<attēls>:a|:l` (caurspīdība no atsevišķa attēla) un `--keep=<daļa>:<daļa no trijstūriem>` (vienkāršošana).

## 0.99.16 — bišu stropi, vasaras kukaiņi, sedzējs sagrābj mašīnu

Automātiskie testi: visi 929, Kliģene 135. Kadros skatīti stropi ābeļdārzā dienā un sakaitināto bišu mākonis. Kliģenes slēpnis izspēlēts bez spēlētāja, atstājot dzīvu tikai ložmetējnieku. Skaņas nav dzirdētas (mākoņa datoram nav skaņas izejas) — pārbaudīts tikai, ka tās atskaņojas un ka ierakstu frekvences atbilst kukaiņiem. Uz Windows nav skatīts. Ogu krūmi nav nomainīti — lejupielāžu mape nebija pieejama.

- Bišu stropi (`scripts/insects.gd`, `scripts/beehive.gd`; vietas `scripts/site.gd` `hives`, `hive_spot_free()`): pie katras piektās dzīvojamās mājas ābeļdārzā 2–3 stropi (kopā 10), dūc. Lode, kas trāpa stropam, sakaitina bites: tās dzeļ visus — spēlētāju, savējos, ciema ļaudis un čekistus — 50 m lokā, pie stropa 3 veselības punkti sekundē, lineāri līdz 0 pie 50 m. Bites nošaut nevar. Pēc stundas spēles laika tās nomierinās; jauns trāpījums laiku sāk no jauna. Stāvoklis glabājas saglabājumā (lauks `bees`). Skaits, vietas un 3 punkti sekundē ir autora izvēle.
- Kukaiņi vasarā (`insects.gd` `step_choir()`, `step_mosquito()`, `step_flyer()`): dienā zālē dzied zāļu sienāži (Chorthippus parallelus) un Rēzeļa sienāzis, vakarā un naktī — lielais zaļais sienāzis, lauka circenis, mežā meža circenis; naktī (dienā mežā retāk) ap galvu dzied ods; dienā garām aizlido muša, lapsene, bite vai kamene; ap spēlētāju sīki kukaiņi. Lietū kukaiņi klusē. Tikai Kliģenē (augusts); „Slepenajā kurjerā” (novembris) to nav.
- Skaņas — īsti ieraksti no Wikimedia Commons (avoti un licences ASSETU-LICENCES.md), sagatavoti ar `tools/insect_sounds.py`. Mušai un lapsenei brīvi licencēta ieraksta neatradu — tām kamenes ieraksts ar citu toņa augstumu.
- Mašīnas sagrābšana (`scripts/scenario.gd` `pick_seizer()`): līdz tam mašīnu nekad negāja ņemt ložmetējnieks, un neviens, kas bija tālāk par 160 m. Tagad, ja cita nav, iet tuvākais dzīvais sedzējs, lai cik tālu un arī ložmetējnieks. Bēglis bez ieroča sagrābšanu vairs neaptur (`enemy_near()`).

## 0.99.15 — augļu koki, bērzi, DP-27, StG 44 tēmēklis, sedzējgrupa

Automātiskie testi: visi 927, Kliģene 133. Kadros skatīti: augļu koki un bērzi Kliģenē dienā; StG 44 un DP-27 tēmēšanas skats. Kliģenes slēpnis vienreiz izspēlēts bez spēlētāja pēc žurnāla. Uz Windows nav skatīts; ātrdarbība ar jaunajiem kokiem nav mērīta.

- Augļu koki (`scripts/site.gd` `build_houses()`, `FRUIT_TREES`): ābele, ķirsis un plūme — katram savs modelis no Dari „Various Forest Assets Pack” (CC BY 4.0). Līdz tam visi trīs bija viens zemas izšķirtspējas ābeles modelis. Bumbieres modeļa komplektā nav, tāpēc tās vietā dārzos ir ķirsis. Plūmes modelim ir purpursarkanas lapas — importā pārkrāsotas zaļas (`tests/import_tree.gd --leaf-hue`). Augstumi (5,4 / 5,8 / 4,2 m) ir autora izvēle.
- Bērzi Kliģenes mežā (`site.gd` `build_forest()`, `BIRCHES`, `BIRCH_EVERY`): katrs septītais lapu koks ir bērzs (300 no 2669), divi modeļi no tā paša komplekta; miza importā pagaišināta (`--bark-gain=1.9`), jo komplektā tā ir pelēka. Tālāk par 110 m bērzs, tāpat kā pārējie lapu koki, ir vienkāršs vainags. Misijā „Slepenais kurjers” (novembris) bērzi paliek kaili, kā bija.
- DP-27 (`scripts/combat.gd` `GUNS`, `machine_gun()`; `scripts/art.gd` `AIM_POINTS`): kritušā čekistu ložmetējnieka ložmetēju nevarēja paņemt, jo spēlētāja ieroču sarakstā tāda nebija. Tagad ir: 47 patronu disks, uzvedas kā MG 34 (izkliede bez divkājas, sakaršana, nešana uz pleca). Kadence un postījums ir autora izvēle.
- StG 44 tēmēklis (`art.gd` `AIM_POINTS`): tēmēkļa un grauda vietas bija nomērītas nepareizi (līnija gāja 2,5° uz augšu), tāpēc grauds rādīja virs trāpījuma vietas. Pārmērīts modelī.
- Sedzējgrupa (`scripts/scenario.gd` `cover_hunt()`, `hunt_quarry()`): kad kauja pie slēpņa sākusies, sedzēji neatiet, kamēr dzīvs kāds no palīgspēkiem; kurš 8 s nevienu neredz un nav šāvis, pieliecies iet uz tuvāko dzīvo čekistu. Līdz tam pēc 240 s viņi atgāja, atstājot dzīvos. Uz bēgošu vai paslēpušos bez ieroča neiet.
- Nav izmantots: `birch_tree.glb` (lapu caurspīdības kartes failā nav — lapas būtu necaurspīdīgas plāksnes), `birch_trunk_01.glb` (212 tūkst. trijstūru skenējums, licence CC BY-NC-SA), `3d-model.obj` (220 tūkst. trijstūru, bez tekstūrām un bez licences ziņām), `Trees02.rar` (78 MB renderēšanas modelis, bez licences ziņām), egļu un kļavu komplekti (nebija prasīti).

## 0.99.14 — viduklis vasaras drēbēs

Automātiskie testi: visi 924. Kadros skatīti četri kaujinieki (Dzērve, Mauriņš, Mednis, Līdaka) soļa pozā no mugurpuses, slīpi, no sāniem un priekšas, dienas gaismā. Nav skatīts: skriešana, guļus, krēsla, ciema vīri, pirmās personas skats, Windows.

- Cēlonis: formas tērpa modelī vēderu sedza mētelis; pēc mēteļa paslēpšanas tur pielikta caurule (`scripts/wardrobe.gd` `belly()`), kas bija 0,176 × 0,142 m — šaurāka par krekla apakšmalu virs tās (0,199 × 0,165 m). Tāpēc krūšu daļa karājās pāri kā kaste ar asu malu, un zem tās bija redzams šaurāks viduklis un jostas riņķis.
- `wardrobe.gd`: caurules riņķi tagad pēc izmērītajām malām (`BELLY_SHAPE`), 3–5 mm šaurāki par tām, šķērsgriezums — noapaļots taisnstūris (`BELLY_SQUARE`).
- `scripts/summer.gdshader`: krekls, žakete un veste ir pāri biksēm līdz modeļa svārku apakšmalai (`hem_y` = 0,932); līdz tam bikšu krāsa sākās pie jostas (1,08), un platākā apakšmala izskatījās kā riņķis ap gurniem. Pieliktajai daļai viegla plankumainība, lai nav gluda plāksne.
- Attiecas uz visiem tēliem vasaras drēbēs (Kliģenes kaujinieki un ciema vīri).

## 0.99.13 — suns neiestrēgst laukakmenī

Automātiskie testi: visi 924. Izmēģināts spēles fizikā pie trim akmeņiem: bez labojuma pie viena suns apstājās un vairs nekustējās (purns akmenī); ar labojumu visus trīs apiet, purns paliek vismaz 1,2 m no akmens centra. Attēlā un uz Windows nav skatīts.

- Cēlonis: suns gāja tieši uz mērķi; skrienot taisni virsū akmens sadursmes lodei, tas atdūrās un stāvēja, un redzamais akmens ir lielāks par sadursmes lodi, tāpēc purns bija akmenī.
- `scripts/dog.gd` `around_boulders()`: ja ceļš ved caur akmeni (redzamais rādiuss + 0,55 m), suns iet pa pieskari gar tā malu. `clear_of_boulders()`: vieta, kur suns apstājas (pie saimnieka, pie kritušā), tiek izbīdīta ārpus akmens. `steer()`: ja suns tomēr 0,5 s gandrīz nekustas (koks, siena), tas brīdi turas sāņus un maina pusi.
- `scripts/landscape.gd`: `boulder_radius` — akmeņu redzamie rādiusi.
- Dzenoties pakaļ spēlētājam, kurš stāv pie paša akmens, suns iet tieši (citādi nevarētu iekost).
- Nav mainīts: mazie akmeņi (šaurāki par 0,9 m) joprojām ir bez sadursmes, un tiem suns var iziet cauri.

## 0.99.12 — paslēpušais dreb un ir nošaujams

Automātiskie testi: visi 923. Spēlē nav izmēģināts (ne attēlā, ne uz Windows); drebēšana kustībā nav redzēta.

- Paslēpies iznīcinātājs dreb (`scripts/guard.gd` `cower_step()`, plašums `TREMBLE` = 0,022 rad — autora izvēle).
- Viņu var nošaut (`take_damage()`): lodes viņu ķer; ievainots paliek tupot un neatbild, trauksmi neceļ; nošauts nokrīt kā parasts kritušais. Savējie paši uz viņu joprojām nešauj.

## 0.99.11 — iznīcinātājs slēpjas; suns sargā kritušo saimnieku

Automātiskie testi: visi 922. Kadros skatīts: suņa četras pozas pie ķermeņa; iznīcinātājs bez šautenes ieskrien krūmā (demo misijā). Nav skatīts: grāvis un istabas stūris, kustība un skaņa, Windows.

- Iznīcinātājs (`scripts/guard.gd` `flee()`, `pick_hideout()`, `hideouts()`, `hide_step()`, `settle()`): no tiem, kas nomet ieroci, daļa 0,35 nevis bēg, bet skrien uz tuvāko slēptuvi 60 m rādiusā, kas nav pretinieka pusē — krūmu, grāvi (Kliģenē) vai sētas mājas / ciema padomes istabas stūri. Krūmos un istabā notupstas, grāvī noguļas. Kaujā vairs nepiedalās, uzdevumos skaitās izsists; viņu nevar ne sašaut, ne uzrunāt. Skaitļi 0,35, 60 m, 25 s ir autora izvēle.
- Bēgošajam un paslēptajam rokās vairs nav šautenes (līdz šim attēlā tā palika rokās).
- Suns (`scripts/dog.gd` `leash()`, `handler_anchor()`, `body_spot()`, `mourning()`): pieder vienam čekistam (sargs Nr. 1). Kad tas krīt, suns vairs nepāriet pie cita sarga — paliek 10 m lokā ap ķermeni, joprojām uzbrūk, ja pienāk klāt, un pēc meža zvēriem neskrien.
- Kad apkārt nenotiek kauja un suns neko nav sajutis, tas stāv pie saimnieka un pēc kārtas smilkst, laiza viņu, apsēžas un kauc (`MOURN`, ap 35 s aplis). Pozas uzliktas kauliem (`scripts/dog_visual.gd` `grieve()`), jo modelim sēdēšanas klipa nav. Kaukšanai lietots esošais vilka kauciena ieraksts `wolf.wav` — suņa kauciena ieraksta spēlē nav.
- Suns ir tikai misijā „Slepenais kurjers”; Kliģenē tā nav.
- Ierakstos (`replay.gd`) sēru poza tiek rādīta; saglabājumā glabājas slēptuve (`hide`, `hide_kind`).

## 0.99.10 — iznīcinātāju („istrebiķeļu”) precizitāte un morāle

Automātiskie testi: visi 920. Spēlē nav izmēģināts (ne attēlā, ne uz Windows); bēgšanas kustība un zemē guļošais ierocis nav redzēti.

- Iznīcinātājs šauj par 20 % sliktāk nekā mežabrāļi un čekisti: `scripts/ballistics.gd` `MILITIA` = 0,8; `guard.gd` `aim_factor()`, lietots `shoot_if_clear()` un `scenario.gd` `crossfire()`.
- Morāle (`guard.gd` `morale()`, `shaken()`, `waver()`, `flee()`, `flee_step()`, `escape()`): kad sākusies apšaude un viņš ir viens (80 m rādiusā nav cita bruņota savējā) vai pretī ir pārspēks (150 m rādiusā pretinieku vairāk nekā savējo kopā ar viņu), ar iespēju 0,6 nomet ieroci un bēg. Ja paliek, izšķiras vēlreiz katru reizi, kad ievainots. Skaitļi 0,6, 80 m, 150 m, 14 s ir autora izvēle.
- Bēgot nešauj, pavēles neklausa, skrien prom no pretinieka; pēc 14 s ir prom no kaujas — līķa nav, bet uzdevumos skaitās izsists. Savējie uz bēgošu neapbruņotu nešauj (`scenario.gd` `target_for()`); spēlētājs var.
- Nomesto ieroci var paņemt tur, kur tas nokrita (`kit.gd` `spot()`, `lying()`).
- Saglabājumā glabājas bēgšanas stāvoklis (`game.gd`, lauki `routed`, `fled`, `drop`, `flee_left`); vecāki saglabājumi ielādējas kā līdz šim.
- Kas ir iznīcinātājs: sargs ar modeli „istrebikelis” — abās misijās tas ir sargs Nr. 0 (Kliģenē — pie veikala). Pārējie ir čekisti, uz tiem tas neattiecas.

## 0.99.9 — pa spēlētāju trāpa tāpat kā pa citiem

Automātiskie testi: visi 917. Spēlē nav izmēģināts (ne attēlā, ne uz Windows).

- `scripts/guard.gd` `shoot_if_clear()`: katram šāvienam pa spēlētāju trāpījuma iespēja pēc `ballistics.gd` `chance()` — tā pati, ko pretinieks lieto pa spēlētāja biedriem. Līdz 0.99.8 trāpīja katrs šāviens. Garām šāviens ir dzirdams un redzams (trase gar galvu), bet neievaino.
- Pretinieks pa spēlētāju vairs nešauj tālāk par ieroča tālumu (šautene 500 m, PPŠ 200 m, DP 800 m).
- Postījums pa spēlētāju tagad tāds pats kā pa biedriem (`ballistics.gd` `GUARD`): šautene 34 (bija 20), PPŠ 14 (bija 8), DP 20 (bija 14). Autora izvēle: ar veco postījumu un jauno iespēju spēlētājs būtu vairākas reizes izturīgāks par biedriem.
- Attiecas uz abām misijām (Kliģene un „Slepenais kurjers”).

## 0.99.8 — trāpījumu iespēja pēc mērījumiem, slēpnis pielaiž tuvāk

Automātiskie testi: visi 916, Kliģene 131. Misija vienreiz izspēlēta bez spēlētāja, skatoties žurnālu; attēlā un uz Windows nav skatīts.

- Trāpījuma iespēja uz šāvienu (`scripts/ballistics.gd`, `chance()`), vienāda savējiem (`ally.gd`) un pretiniekam (`scenario.gd` `crossfire()`). Pamats: ASV armijas ziņojums ORO-T-160 (Hitchman, 1952), Fortbeninga izmēģinājumi ar šauteni M1 pa silueta mērķi: 100 m — 0,61; 187 m — 0,22; 242 m — 0,27; 283 m — 0,23 (zemākās kvalifikācijas strēlnieki, 1. un 2. izmēģinājuma vidējais). https://archive.org/stream/DTIC_AD0000346/DTIC_AD0000346_djvu.txt
- Autora izvēle, nevis avota skaitlis: vērtības tuvāk par 100 m (0,65) un 500 m (0,08); kaujas reizinātājs 0,6; visu pārējo ieroču līknes (mašīnpistoles, StG 44, ložmetēji, snaiperšautene, pistole) — tā pati šautenes līkne, izstiepta pēc ieroča tāluma un reizināta ar prasmi. Trāpījumu tabulu šiem ieročiem atrastajās pamācībās nav.
- Kaujā uz šāvienu: šautene 100 m — 0,37, 300 m — 0,13; snaiperis 300 m — 0,19; mašīnpistole 50 m — 0,18, 200 m — 0,04; MG 34 100 m — 0,08.
- Slēpnis (`scenario.gd` `ambush_open()`, `ambush_watch()`, `ambush_started`): kamēr kauja pie slēpņa nav sākusies, sedzēji nešauj un pielaiž mašīnu līdz 40 m. Kauja sākas, kad mašīna ir nāves zonā vai apstājas, kāds no slēpņa izšauj (arī spēlētājs, ja ir sedzējgrupā), kādam sedzējam trāpa vai pretinieks ir tuvāk par 80 m. Pēc tam šauj visi, cik tālu ierocis aizsniedz, un kauja vairs „neaizveras”. Stāvokli saglabā saglabājumā.
- Nav mainīts: pretinieka uguns pa spēlētāju (`guard.gd` `shoot_if_clear()`) joprojām trāpa vienmēr.

## 0.99.7 — ieroču tālumi pēc avotiem, slēpņa uguns disciplīna

Automātiskie testi: visi 914, Kliģene 129. Misija divreiz izspēlēta bez spēlētāja (krēsla), skatoties žurnālu; attēlā un uz Windows nav skatīts.

- **Kāpēc sedzējs ar MP 40 nešāva reizē ar ložmetēju:** viņa šaušanas tālums bija 45 m, ložmetējam 110 m. Ložmetējs atklāja uguni, tiklīdz mašīna bija redzama, mašīna apstājās 60–70 m no slēpņa, un MP 40 līdz tai neaizsniedza; viņš sāka šaut tikai, kad čekisti pienāca tuvāk.
- **Tālumi pēc avotiem** (`scripts/ally.gd` `WEAPONS`, `PISTOL`; `scripts/scenario.gd` `GUARD_GUNS`, `crossfire()`), saites ir koda komentāros:
  - MG 34 no divkājas 700 m (600–800 jardi, TM-E 30-451); bija 110 m.
  - Mosina šautene 500 m; bija 90 m.
  - Mauser 98k ar optiku 800 m; bija 160 m.
  - StG 44 300 m (kārtām); bija 80 m.
  - MP 40 un PPŠ-41 200 m; bija 45 m.
  - Pistole 50 m; bija 25 m.
  - Čekistu ieroči: Mosina šautene 500 m, PPŠ 200 m, DP-27 800 m; līdz šim tāluma robežas nebija.
- **Trāpījuma iespēja** (`accuracy`, `fade` — mana izvēle, avotos tās nav): krīt lineāri no tuvās vērtības līdz `fade` daļai pilnā tālumā. Savējiem tuvumā kā līdz šim (šautene 0,55, mašīnpistole 0,30, StG 0,36, MG 0,14 uz šāvienu, snaiperis 0,80); pilnā tālumā paliek 10–20 % no tā. Čekistiem tuvumā šautene 0,38, PPŠ 0,26, DP-27 0,20 (bija 0,38 visiem). Tā kā tālumi lielāki, vidējos attālumos (50–100 m) abas puses trāpa biežāk nekā līdz šim.
- Šauj joprojām tikai uz to, ko redz (`scripts/sight.gd`), tātad mežā un krūmos attālumu nosaka redzamība.
- **Slēpņa uguns disciplīna** (`scripts/scenario.gd` `ambush_open()`, `ambush_waits()`, `cover_quiet()`, `KILL_ZONE` = 40 m, `COVER_SELF` = 80 m — mana izvēle):
  - kamēr palīgspēku mašīna brauc un nav iebraukusi 40 m no ceļa vietas, ko slēpnis sedz, ceļu nosegšanas grupa nešauj; tad uguni atklāj visi reizē. Ja mašīna apstājas agrāk, gaidīšana beidzas. Izspēlē ložmetējs, MP 40 un snaiperis sāka šaut vienā brīdī, 58–66 m no mašīnas.
  - kamēr palīgspēku nav, slēpnis uz kauju ciemā nešauj (ar jauno tālumu ložmetējnieks no ceļa iztērēja pusi lentes) — aizstāvas tikai pret to, kas tuvāk par 80 m.
  - Spēlētājam slēpnī uzdevums šajā brīdī saka: „laid mašīnu tuvāk — uguni atklāj reizē ar ložmetēju”. Spēlētāju kods neaptur: ja šausi agrāk, mašīna apstāsies un sāks visi.
- **Nav mainīts:** čekistu šaušana uz spēlētāju (`scripts/guard.gd` `shoot_if_clear()`) — tur katrs šāviens trāpa, ja starp viņu un spēlētāju nekā nav; spēlētāja ieroči šauj pa staru bez tāluma robežas.

## 0.99.6 — viens saglabājumu saraksts visām misijām

Automātiskie testi: visi 911, Kliģene 126. Izstrādes vidē no misiju izvēlnes ceļa (bez ielādētas pasaules) ielādēts Kliģenes saglabājums — misija turpinājās ar saglabāto tēlu; saraksta logs skatīts kadrā. Pogu klikšķi ar peli un Windows nav pārbaudīti.

- **Kas bija:** izvēlnes poga „Ielādēt demo saglabājumu” vispirms uzbūvēja demo pasauli un rādīja tikai demo misijas saglabājumus; Kliģenes saglabājumus varēja ielādēt tikai pašā Kliģenes misijā ar F9.
- **Tagad** (`scripts/saves.gd` `entries(true)`, `load_entry()`; `scripts/boot.gd` `menu_saves`, `load_from()`; `scripts/mission_browser.gd`): poga „Ielādēt saglabājumu” uzreiz atver sarakstu ar visu misiju saglabājumiem — nosaukums, misija, saglabāšanas laiks, spēles laiks, „Ielādēt”, „Dzēst”; nosaukumu var pārdēvēt turpat. Pasauli būvē tikai pēc izvēles, un tieši to, kas vajadzīga. Tas pats saraksts ir spēlē (F9 un pauzes izvēlnes „Ielādēt”): ja izvēlies citas misijas saglabājumu, spēle pārbūvē apvidu un ielādē to.
- Saglabāšanas logā (F5) joprojām ir tikai pašreizējās misijas saglabājumi, lai ar „Pārrakstīt” nevarētu pārrakstīt citas misijas failu.
- **Izlabots pa ceļam** (`scripts/game.gd` `load_game()`): tikko uzbūvētā Kliģenes pasaulē saglabājumu atzina par nederīgu, jo misijas laikapstākļi un kaujinieki rodas tikai ar misijas sākšanu. Tagad ielāde pati vispirms sāk misiju ar saglabāto tēlu un diennakts brīdi.
- Vecie saglabājumi paliek savās mapēs un ir redzami sarakstā. Jauna pārbaude `tests/integration.gd`.

## 0.99.5 — palīgspēku kaujas kārtība, guļus kritušais, savējo kritušo ieroči

Automātiskie testi: visi 910, Kliģene 126. Palīgspēku rīcība piecas reizes izspēlēta bez spēlētāja (krēsla), skatoties žurnālu ik pēc 2,5 s; guļošu čekistu poza skatīta kadros. Spēlē kustībā un uz Windows nav skatīts.

- **Kāpēc čekisti rīkojās haotiski — atrasta kļūda** (`scripts/guard.gd` `move_toward_target()`, `free_range`): demo misijā sargi nedrīkst pamest 100 m loku ap sētu, un katru mērķi kods pārceļ uz šī loka malu (`game.gd` `defense_point()`). Kliģenē loks ir ap ciema padomi, bet mašīna apstājas ceļā tālu no tās — tāpēc visi četri, lai kāds bija rīkojums (segt, apiet, uzbrukt), gāja pa ceļu uz ciemu, garām partizāniem. Tā bija jau kopš palīgspēku ieviešanas; 0.97 „kaujas kārtība” tāpēc dzīvē nedarbojās. Palīgspēkiem šis ierobežojums noņemts.
- **Vēl divas kļūdas tajā pašā vietā:** sargs, kam mērķis bija otrpus mašīnai, skrēja mašīnā un iestrēga — tagad vispirms skrien gar mašīnas galu (`scripts/scenario.gd` `round_car()`), un iestrēdzis sargs brīdi iet sāņus (`guard.gd` `detour_left`). Apiešana apstājās pie pirmā aizsega, ja tuvumā cita nebija — tagad, ja aizsegs nenes tuvāk mērķim, pārskrien pa taisno (`tactical_target()`, `PROGRESS_MIN`).
- **Jaunā kārtība** (`scripts/scenario.gd` `reserve_drill()`, izsauc `guard_tactics()`; skaitļi ir mana izvēle):
  1. Izlec no mašīnas tajā pusē, kas ir prom no šāvēja, un 5 s tup aiz tās (`dismount()`).
  2. Uguns bāze — ložmetējnieks (DP-27) un vēl viens — paliek aiz mašīnas tupus un sedz: šauj precīzi, ja redz, citādi uz vietu, no kuras šauj (`crossfire()`).
  3. Manevra pāris kustas 5 s pārskrējieniem: tālāk par 60 m apiet no vienas puses (tās, kur augstāks augājs), tuvāk — uzbrūk tieši; pēc katra pārskrējiena noguļas un 5 s sedz.
  4. Kamēr pāris guļ, uguns bāze pievelkas klāt, ja atpalikusi vairāk par 30 m un nav tuvāk par 45 m; tur noguļas.
  - Ja palikuši trīs vai mazāk, uguns bāzē ir viens. Atkāpšanās bez uguns pārsvara — kā līdz šim, pa pāriem.
- **Čekisti var gulēt** (`guard.gd` `prone_left`, `hold_at`): guļošu sargu redz tāpat kā guļošu partizānu (`scenario.gd` `stance()`); DP-27 guļus ir uz divkājas.
- **Guļus kritušais griezās pa riņķi** (`scripts/art.gd` `animate()`; `scripts/ally.gd`): 0.99.4 ieviestais ķermeņa slīpums pret stobra asi kritušajam tika pieskaitīts katrā kadrā no jauna. Tagad to pieskaita dotajam virzienam, un guļus kritušajam vairs neuzliek krišanas pozas pagriezienu.
- **Ierocis no kritušā savējā** (`scripts/kit.gd` `corpse()`, `corpses()`, `ally_key()`, `lying()`, `offer()`): pie kritušā kaujinieka ar to pašu taustiņu, ko pie kritušā sarga, var paņemt viņa ieroci ar atlikušajām patronām vai apmainīt pret savu trofeju. Ja viņam ir tāds pats ierocis kā Tev, paņem tikai patronas. Saglabājumā tas glabājas.
- Jaunas un mainītas pārbaudes `tests/site_checks.gd`: palīgspēku kārtība pa gājieniem, ceļš gar mašīnu, guļus kritušais negriežas, ieroča paņemšana no savējā.

## 0.99.4 — pagriešanās pret mašīnu, skriešana pēc parauga, ložmetējnieks aiz MG 34

Automātiskie testi: visi 907, Kliģene 123. Pozas skatītas kadros izstrādes vidē; skriešana — 16 kadru ciklā un no tā saliktā video. Spēlē kustībā un uz Windows nav skatīts.

- **Pagriešanās pret mašīnu** (`scripts/scenario.gd` `spot_enemies()`, `engine_heard()`, `ENGINE_HEARD` = 350 m — mana izvēle): kas stāv uz vietas un neredz pretinieku, pagriežas pret braucošu palīgspēku mašīnu, kamēr to dzird. Līdz šim savējie griezās tikai pret pēdējo zināmo pretinieka vietu ciemā, bet mašīnas braucēji skaitījās neredzami.
- **Skriešana** (`scripts/gait.gd` `RUN_SWING`, `run_swing()`, `foot()`): pēdas ceļš gaisā tagad ņemts no iesūtītā parauga „Running Man” (LasquetiSpice, CC BY 4.0) animācijas — papēdis pēc atraušanās ceļas augstu aiz gurna, celis iznes pēdu priekšā un pirms pieskāriena pavelk atpakaļ. Līdz šim pēda gaisā cēlās tikai 22–32 cm pa simetrisku loku. Augstums ņemts ar 0,5 (riksis) līdz 0,8 (sprints) no parauga, jo paraugs ir sprints bez zābakiem un nastas — mana izvēle. Rumpja noliekums samazināts (skrienot ap 11°, sprintā ap 20°; paraugā skrējējs gandrīz taisns), pleci griežas pretī iegurnim (`scripts/art.gd` `gait_body()`). Otrs paraugs („Male Running (20 frames loop)”, Denys Almaral, Sketchfab Standard licence) izmantots tikai salīdzināšanai, dati no tā nav ņemti.
- **Ložmetējnieks guļus** (`scripts/art.gd` `animate()`, `PRONE_SKEW`, `PRONE_BORE`, `PRONE_STOCK`, `bipod()`; `scripts/character_pose.gd` `arm()`): guļ ieslīpi pa kreisi no stobra ass, krūtis paceltas uz elkoņiem, elkoņi balstās uz zemes, laides gals pie labā pleca, kreisā plauksta uz laides, galva pie tēmēkļa; ierocis līmenī uz atlocītas divkājas (stobra ass 0,29 m virs zemes). Divkāja ir pielikta kodā — ieroča modelī tās nav. Munīcijas lentes un kastes nav. Skaitļi piemeklēti pēc kadriem un iesūtītajām fotogrāfijām.
- `tests/model_checks.gd`: rumpja noliekuma slieksnis sprintā pielāgots jaunajai vērtībai (bija > 0,35 rad, tagad > 0,22). `tests/site_checks.gd`: jauna pārbaude — sedzējs ar muguru pret ceļu pagriežas pret mašīnu, ko dzird, un nepagriežas, ja tā ir par tālu.

## 0.99.3 — ložmetējnieks slēpnī guļ, nevis karājas gaisā

Automātiskie testi: visi 906, Kliģene 122. Poza skatīta kadros izstrādes vidē (no sāniem, no priekšas, kritis, pagraba lodziņš); kustībā un uz Windows nav skatīta.

- **Kļūda** (`scripts/art.gd` `animate()`): guļus stājā tēlu nogulda, pagriežot to par 90°, bet šis pagrieziens bija tikai spēlētāja tēlam. Savējam (ložmetējniekam, kad tas „apguļas”) tika uzlikta rāpošanas poza un guļus ieroča stāvoklis bez pagrieziena — tāpēc viņš stāvēja slīpi pacelts gaisā ar stobru pret debesīm. Tā bija kopš ložmetējnieka apgulšanās ieviešanas; kustībā to neviens nebija skatījis.
- **Labojums:** pagrieziens tagad ir visiem guļošajiem tēliem; savējais guļ zemāk (0,2 m, nevis 0,32), nekustas uz vietas kā rāpojot, ieroci tur taisni pie labā pleca, nevis sāņus kā rāpojot. Guļus kritušais paliek guļot, nevis pieceļas, lai kristu. `scripts/character_pose.gd` `ground_origin()` to pašu nobīdi ņem vērā arī savējiem.
- **Pret ceļu** (`scripts/ally.gd` `watch`; `scripts/scenario.gd` `order_cover()`): nonācis slēpņa vietā, katrs sedzējs vienreiz pagriežas pret savu ceļu (Zaubes ceļš; novērotājs — Taurupes ceļš), tātad ložmetējnieks apguļas ar stobru pret ceļu. Pēc tam virzienu maina redzētais un dzirdētais.
- **Pagraba lodziņš** (`scripts/ally.gd` `CELLAR_BACK`): tur stāja arī ir guļus; tēla attēls atvilkts 1,4 m dziļāk, lai pa lodziņu nelīstu ārā pleci. Šaušanas un redzes vieta nav mainīta.
- **Ieraksti** (`scripts/replay.gd` `person_row()`, `ally.gd` `replay_pose()`): guļus stāja tagad tiek ierakstīta (karodziņš 64); līdz šim atskaņojumā ložmetējnieks stāvēja.
- Spēlētāja guļus poza nav mainīta. Jauna pārbaude `tests/site_checks.gd`: ložmetējnieks savā vietā ir noguldīts, stobrs līmenī un pret ceļu.
- Maskēšanās: slēpņa vietas jau iepriekš tika izvēlētas nostāk no ceļa; guļošu kaujinieku garā zālē pretinieks redz tikai no tuvuma (`scripts/sight.gd`). Vai katra slēpņa vieta ir zālē vai krūmos, šajā reizē neesmu pārbaudījis.

## 0.99.2 — Kliģene: sedzēji uz Zaubes ceļa, novērotājs uz Taurupes ceļa, triecienā četri

Automātiskie testi: visi 905, Kliģene 121. Misija vienreiz izspēlēta bez spēlētāja (krēsla, 1000 s), skatoties žurnālu; attēlā un uz Windows nav skatīts.

- **Iemesls:** palīgspēki spēlē brauc tikai pa Zaubes ceļu (to saka arī pavēle), tāpēc pāris uz Taurupes ceļa stāvēja bez darba. Sadalījums ir spēles iecere, avotos tā nav.
- **Jaunais sadalījums** (`assets/history/missions.json` `roster`; rakstīts ar `tools/regroup.py`):
  - Novērotājs „Dzērve” (optika) — no meža malas dod zīmi, tad pāriet pie ceļa no Taurupes puses un to nosedz.
  - Ceļu nosegšana (3) — „Gulbis” (MP 40), „Asaris” (MG 34), „Rubenis” (optika), visi uz Zaubes ceļa.
  - Trieciengrupa (4) — „Mauriņš”, „Mednis”, „Irbe”, „Līdaka” (Mosin).
- **Kods** (`scripts/scenario.gd`): `order_cover()` visu grupu sūta uz Zaubes ceļa slēpņa vietām un novērotāju uz Taurupes ceļa; `cover_ready()` gaida arī novērotāju („ceļi nosegti” ir abi); `objective()`, `role_place()`, `own_post()` vairs nešķiro puses; `COVER_SIDE` un `own_side()` izņemti.
- **Pavēles teksts** (misijas apraksts spēlē): tēlu saraksts, savējie spēki, iecere, 1. un 2. solis, uzdevumi apakšvienībām, preču nešana (tikai trieciengrupa).
- **Izspēlē bez spēlētāja:** novērotājs Taurupes ceļu sasniedz reizē ar sedzējiem (ap 6 min), trieciens sākas pēc tam; palīgspēkus uz Zaubes ceļa iznīcina trīs sedzēji (šajā reizē krita ložmetējnieks), pārējie atiet.
- **Nav atjaunots:** `misiju-plani/MISIJU-PLANI.md` un `assets/history/plans/kligene.json` teksts — tie jau iepriekš bija vecāka redakcija (cits bruņojums, rati) un spēlē pavēlei netiek izmantoti. Shēmu attēli nav mainīti: tajos ir tikai bloķēšanas zīmes pie ceļiem, bez grupu nosaukumiem.
- Ar vecākas versijas Kliģenes saglabājumiem jaunais sadalījums nav pārbaudīts — drošāk misiju sākt no jauna.

## 0.99.1 — lapu kustība vājākām videokartēm izslēdzas

Automātiskie testi: visi 904, Kliģene 120. Izstrādes vidē pārbaudīts attēlā, ka izslēgtā stāvoklī lapas stāv (divi kadri pēc kārtas vienādi) un ieslēgtā kustas. Pašu mērījumu spēles gaitā uz īstas videokartes neesmu redzējis — pārbaudīta tikai tā loģika ar dotiem kadru laikiem.

- **Iestatījums** (Iestatījumi → „Lapu kustība vējā”, `scripts/settings.gd`): „Automātiski” (noklusējums), „Ieslēgta”, „Izslēgta — vājākām videokartēm”. Maiņa darbojas uzreiz.
- **Automātiski** (`scripts/leaf_wind.gd`, izsauc `scripts/weather.gd` `_process()`): pirmajā Kliģenes spēlēšanas reizē ar katru videokarti spēle pēc 4 s divas reizes pamīšus mēra 1,5 s bez kustības un 1,5 s ar kustību. Ja ar kustību kadru ir mazāk par 85 % no ātruma bez tās un mazāk par 55 kadriem sekundē, kustību izslēdz, parāda paziņojumu un iznākumu saglabā (`user://iestatijumi.cfg`, `leaf_wind_card`, `leaf_wind_slow`); nākamreiz vairs nemēra. Līdz mērījuma beigām (ap 11 s) lapas pārsvarā stāv. Visi skaitļi ir mana izvēle.
- **Izslēgtā stāvoklī** (`scripts/landscape.gd` `use_wind(false)`) kokiem un krūmiem tiek uzlikti atpakaļ sākotnējie materiāli — tie paši, kas bija līdz 0.98, tātad arī izmaksas ir tās pašas. Zāles kustība nav mainīta.
- Jaunas pārbaudes `tests/site_checks.gd`: materiālu pārslēgšana turp un atpakaļ; mērījuma lēmums četros gadījumos; iestatījuma režīmi un iznākuma saglabāšana.

## 0.99 — koku lapas kustas vējā

Automātiskie testi: visi 901, Kliģene 117. Kustību esmu redzējis tikai kadros un 8 s video no izstrādes vides (Linux, programmatūras attēlošana, „Compatibility” renderis); uz Windows un „Forward+” režīmā nav palaists, ātrums uz īstas videokartes nav mērīts.

- **Kas kustas:** Kliģenes lapu koki (`assets/models/trees/leafy.res`, `leafy2.res`, `tree-0N-4.res`), tālie lapu vainagi (`site.gd` `leafy_crown()`), krūmi (`bush-0N.res`) un augļu koki. Stumbrs un zari kustas kopā ar lapām, lai lapas neatrautos no zariem.
- **Kā:** `scripts/wind.gdshaderinc` funkcija `wind_shift()` — stumbrs liecas pa vējam (pie stipruma 1: 9 m augstumā līdz ~0,14 m, 25 m — līdz ~0,5 m), zari šūpojas katrs savā taktī (3 m no stumbra līdz ~0,1 m), lapas trīc līdz 2,5 cm; pāri mežam iet lēns brāzmu vilnis, tāpēc blakus koki nekustas vienādi. Visi šie skaitļi ir mana izvēle.
- **Materiāli:** `scripts/landscape.gd` `windy()` modeļa StandardMaterial3D aizstāj ar `leaf.gdshader` (lapas) vai `bough.gdshader` (stumbrs, zari) ar to pašu tekstūru, krāsu un izgriezumu. `set_wind()` visiem uzliek stiprumu un virzienu; to izsauc `scripts/weather.gd` `update_sky()` — stiprums tas pats, kas zālei (vēja ātrums/20, 0,2–2), virziens no `wind_flow()`.
- **Nav mainīts:** egļu un priežu skujas, papardes, demo misijas mežs (tur lapu koku nav). Stumbra sadursmes forma nekustas.
- Jaunas pārbaudes `tests/site_checks.gd`: lapām un koksnei ir vēja ēnotājs ar saglabātu tekstūru; stiprums un virziens nonāk līdz visiem materiāliem; lapām tas pats stiprums, kas zālei.

## 0.98 — spēles ieraksta saglabāšana video failā

Automātiskie testi: visi 898, Kliģene 114. Video izveide pārbaudīta uz Linux ar programmatūras attēlošanu: 10 s Kliģenes ieraksts kļuva par AVI (1280 × 720, 30 kadri/s, 317 kadri, skaņa ir) un par OGV ar brīvo kameru; MP4 un WebM no AVI izveidoti ar ffmpeg. Uz Windows nav palaists; sistēmas „Saglabāt kā” logu un abu procesu darbu reizē neesmu redzējis (izstrādes vidē divām spēles kopijām nepietika atmiņas, tāpēc uzraudzības daļa pārbaudīta atsevišķi).

- **Kur:** pauzes izvēlne → „Skatīties ierakstus” → izvēlies ierakstu → „Saglabāt kā video…” (blakus izvēlas skatu: spēlētāja vai 1.–3. sarga acis). Vai arī ieraksta skatīšanās laikā apakšējā joslā „Saglabāt kā video…” — tad video ir ar to skatu, kas tobrīd izvēlēts; brīvā kamera video paliek tur, kur tā tobrīd stāv.
- **Vieta un formāts:** atveras sistēmas „Saglabāt kā” logs; mape un nosaukums pēc izvēles, formātu nosaka faila paplašinājums. Pēdējo mapi spēle atceras (`user://video.cfg`).
- **Formāti:** AVI (Motion JPEG, PCM skaņa) un OGV (Theora, Vorbis) — tos raksta pats dzinējs. MP4 (H.264, AAC) un WebM (VP9, Opus) parādās tikai tad, ja ir atrodams ffmpeg: `Mezabrali\tools\ffmpeg.exe`, `Mezabrali\runtime\ffmpeg.exe` vai sistēmas PATH. Spēles komplektā ffmpeg nav.
- **Kā tas strādā** (`scripts/video_export.gd`; `scripts/boot.gd` `export_video()`; `scripts/replay.gd` `save_video()`, `begin_export()`, `peek()`, `video_options()`): spēle palaiž otru savu kopiju dzinēja „Movie Maker” režīmā (`--write-movie`), tā atskaņo ierakstu bez vadības joslas un pati aizveras. Tāpēc video ir vienmērīgs arī uz lēna datora, bet top lēnāk vai ātrāk par reālo laiku. Otrā kopija aizņem tikpat atmiņas, cik pati spēle.
- **Drošība pret pusgataviem failiem:** video top ar pagaidu vārdu („nosaukums.dala.avi”) un īsto vārdu saņem tikai pēc veiksmīgas pabeigšanas; neizdevies video failu neatstāj; ja ffmpeg pārveidošana neizdodas, paliek AVI. „Atcelt video” ierakstu logā aptur darbu un izdzēš pagaidu failu.
- **Ierobežojumi:** attēls ir 1280 × 720 — dzinējs video raksta spēles pamatizmērā, un to no komandrindas mainīt nevar (pārbaudīts). AVI ir liels: mērīts 2,3 MB sekundē krēslas mežā; ierakstam, kam AVI pēc aplēses (4 MB/s, mana izvēle ar rezervi) pārsniegtu 3,5 GB (ap 14 minūtēm), spēle AVI atsaka un iesaka OGV vai MP4, jo AVI faila uzbūve virs 4 GB nav droša. OGV attēls ir stiprāk saspiests (10 s — 0,2 MB).
- Ieraksta failā tagad ir arī misijas apvidus, tēls un diennakts brīdis (`site`, `role`, `moment`), lai video process ielādētu pareizo misiju; ierakstu no cita apvidus skatīšanai vairs nepieņem ar skaidru paziņojumu. Vecie ieraksti der: tiem ņem pašreiz ielādēto misiju un tēlu.
- Jaunas pārbaudes `tests/integration.gd`: faila ziņas, pagaidu vārds, mērķa pārbaude, komandrinda, AVI lieluma atteikums, pabeigšana un neizdošanās, cita apvidus ieraksta atteikums.

## 0.97 — pretinieka kaujas kārtība, ložmetējnieks slēpnī laikā, ceļi tēla izvēlē

Automātiskie testi: Kliģene 114, visi 886 (pirms pēdējās pārbaudes pievienošanas). Misija trīs reizes palaista bez spēlētāja (krēsla), skatoties žurnālu; attēlā neesmu skatījies. Uz Windows nav palaists. Skaitļi — mana izvēle.

- **Atrasta un izlabota kļūda: ložmetējnieks slēpnī nonāca par vēlu.** Kaujinieks, kas uz posteni gāja ierindā aiz priekšējā, pēc tam atgriezās uz sava ceļa sākumu un nāca vēlreiz — „Asaris” un „Rubenis” savās vietās bija ap 7 minūtes vēlāk nekā pārējie (pārbaudē: kad palīgspēku mašīna apstājās, ložmetējnieks bija 412 m no tās un izšāva 0–7 patronas). Tā visdrīzāk ir īstā atbilde uz „citam nav MG 34”. Labots `scripts/ally.gd` (`ROUTE_OFF`, ceļa apgriešana līdz tuvākajam punktam). Pēc labojuma: visi četri vietās 405. sekundē, mašīna apstājas 41 m no ložmetēja, tas izšauj 73 patronas, un palīgspēku vads tiek iznīcināts 40 sekundēs.
- **Pretinieka kaujas kārtība** (`scripts/scenario.gd` `guard_tactics()`, `known_threat()`, `no_superiority()`; `scripts/guard.gd` stāvokļi FLANK un FALLBACK, `tactical_target()`):
  - grupa kopīgi atceras pretinieka vietu 120 s; atsevišķs sargs vietu, kur kaujinieku redzējis, atceras 20 s (bija 5 s) un šauj uz to arī tad, kad viņu vairs neredz;
  - tālāk par 60 m: viens sedz ar uguni no vietas (ložmetējnieks, ja tāds ir), pārējie apiet no abām malām;
  - tuvāk par 60 m: uzbrūk pa pāriem — viens sedz, otrs pārskrien, ik pēc 5 s mainās; tuvāk par 10 m vairs neskrien;
  - ja uguns pārsvara nav (pēc 20 s kopš saskares: zaudēta puse grupas vai pretinieks 15 s šāvis vismaz divreiz vairāk un vismaz 10 reizes), atkāpjas pa pāriem — viens sedz, otrs pārskrien 30 m atpakaļ — līdz 160 m no pretinieka;
  - kad 120 s nekas nav redzēts un dzirdēts, pārmeklē pēdējo zināmo vietu;
  - pārskrienot nešauj.
- **Redzamība abām pusēm vienāda.** Sargi un savējie lieto vienu un to pašu funkciju (`sight.gd`). Sargs, kas sedz garā zālē vai zem uguns, notupstas, un tad garā zālē viņu neredz tāpat kā kaujinieku. Ēkas sienas aizsedz abus vienādi. Atšķirība ir viena: sargs pirms trauksmes ir „mierīgs” un pamana 0,4 reizes tuvāk; pēc trauksmes — tāpat kā partizāns. Sargi paši ēkās slēpties vēl neiet.
- **Tēla izvēle:** pie katra ceļu nosegšanas grupas kaujinieka tagad rakstīts, kuru ceļu viņš sedz („Vieta: ceļš no Zaubes puses” / „…no Taurupes puses”) — `scripts/mission_browser.gd` `open_roles()`, lauks `vieta` sastāvā (`tools/roster_places.py`); tas pats pavēles tekstā un paziņojumā misijas sākumā.

## 0.96 — redzamība pēc apvidus, redzes leņķis savējiem, uguns pēc dzirdes, ložmetēja vieta

Automātiskie testi: Kliģene 113, visi 885. Pats spēlē neesmu redzējis; uz Windows nav palaists. Visi skaitļi ir mana izvēle — ja kāds attālums šķiet nepareizs, tie ir vienā vietā, `project/scripts/sight.gd` sākumā.

- **Redzamības modelis** (`scripts/sight.gd`; lieto Kliģenes misijā — sargi pret savējiem un spēlētāju, savējie pret sargiem):
  - stāvošu cilvēku klajā laukā dienā pamana līdz 450 m (ganībās ar zāli līdz ceļiem ap 350–400 m), pietupušos ap 190–250 m, guļošu ganībās līdz 60 m;
  - jo mazāk redzams pāri zālei, labībai vai krūmiem, jo tuvāk: pietupies garā zālē vai labībā, guļošs zālē, cilvēks jaunaudzē — pamanāms tikai no 6 m (`range_for()`, `cover_height()`);
  - gaisma (`light()`): saulrieta brīdī ap pusi, krēslā ap 0,2–0,45, naktī 0,05 (stāvošu klajumā — ap 20 m);
  - nekustīgu pamana 0,6 reizes tuvāk; mierīgs sargs pirms trauksmes — 0,4 reizes tuvāk;
  - mežs un jaunaudze uz skata līnijas aizsedz (`screen()`): cauri mežam redz ap 50 m, cauri jaunaudzei ap 10 m;
  - redz sev priekšā ±75°, aiz muguras tikai 3 m;
  - šāviena uzliesmojumu redz 150 m dienā līdz 430 m naktī, no krūmiem vai labības — 0,4 no tā (`flash_seen()`).
- **Kur lietots** (`scripts/scenario.gd`): `notices()`, `watch()` (trauksme), `aware()` (pretuguns), `spot_enemies()` un `target_for()` (savējie), `guard_sees_player()` (to izsauc `scripts/guard.gd` `can_see_player()`). Demo misijā spēlētāja pamanīšana nav mainīta.
- **Redzes leņķis savējiem:** kaujinieks šauj tikai uz pretinieku, kuru pats nupat redzējis sev priekšā (`spotted`, `target_for()`). Kas nevienu neredz un stāv, pagriežas pret tuvāko zināmo pretinieka vietu.
- **Uguns pēc dzirdes.** Šāvienu, kura uzliesmojumu neredz, tikai dzird (līdz 800 m): zināms virziens un aptuvens attālums. Minētā vieta (`guess()`) pirmajā reizē kļūdās līdz 45 % no attāluma gar virzienu un 12 % šķērsām, ar katru nākamo šāvienu kļūda dilst (dalīta ar šāvienu skaitu); no krūmiem vai labības — pusotras reizes lielāka.
  - Ložmetējnieks dod seguguni uz šo minēto vietu jau pēc pirmā šāviena (`enemy_fired()`, `suppress_point()`).
  - Sargs pēc pirmā dzirdētā šāviena pagriežas, pēc atkārtotiem šauj aptuveni un trāpa reti (4 %, ja minējums ir 3 m no kaujinieka) — `crossfire()`.
- **Ložmetēja vieta.** Ceļu nosegšanas grupas sadalījums bija pēc kārtas numura, tāpēc, spēlētājam izvēloties „Rubeni”, ložmetējs nonāca pie Taurupes ceļa un Zaubes ceļš, pa kuru brauc palīgspēki, palika bez tā. Tagad sadalījums ir pēc kaujinieka (`COVER_SIDE`, `order_cover()`): „Gulbis” (MP 40) un „Asaris” (MG 34) — Zaubes ceļš; „Līdaka” (Mosin) un „Rubenis” (Mauser ar optiku) — Taurupes ceļš. Spēlētāja slēpņa vieta un uzdevuma teksts ir pēc viņa pāra (`own_post()`, `own_side()`). Ieroči katram ir tie paši, lai kuru tēlu izvēlas (pārbaudīts ar četriem tēliem).
- **Pārbaude bez spēlētāja** (misija iet pati, spēlētājs stāv): krēslā trauksme ceļas 3. solī, kad sargs pamana trieciengrupas vadītāju 48 m attālumā; dienā — 64 m; naktī trauksme cēlās tikai atiešanas solī; kas to izraisīja, šajā pārbaudē nav noskaidrots.

## 0.95 — piecas pārbaudē atrastās problēmas

Automātiskie testi: Kliģene 111, visi 883. Īsā grafiskā pārbaudē (Kliģene, 140 kadri ar ierakstu un tā atskaņošanu) žurnālā nav nevienas spēles kļūdas. Uz Windows nav palaists.

1. **Ciema tēlu kļūda (`flag`).** Tā bija 0.91 failā (`scripts/ally.gd`, 233. rinda) un izlabota 0.92: tagad `get_meta("flag") if has_meta("flag") else null` (šajā versijā 268. rinda). Šajā versijā pārbaudīts no jauna ar piecām sievietēm ciemā un laukos — kļūda žurnālā neparādās.
2. **Sasaukšanās.** Paslēptie rezerves sargi vairs nav ne saucēji, ne saucamie, tos neviens „neredz”, un tie neiet meklēt: `scripts/patrol_presence.gd` `present()`, `sees()`, `investigate()`, `tick()`.
3. **Redzes ierobežojumi kaujā** (`scripts/scenario.gd`).
   - Pretuguns: sargs šauj tikai uz kaujinieku, par kuru zina — `aware()`: redz sev priekšā līdz 26 m (pietupušos līdz 13 m), šāvēju pēc uzliesmojuma līdz 100 m 3 s pēc šāviena, jebkurā virzienā tikai līdz 6 m; redzēto atceras 5 s. Šāvienu aiz muguras tikai dzird (`heard_shot()`): vispirms pagriežas (0,7 s), šauj nākamajā reizē — `crossfire()`.
   - Segugune: mērķis ir pēdējā ZINĀMĀ pretinieka vieta, nevis īstā — `suppress_point()`, `contacts`: vieta, kur kāds kaujinieks pretinieku redzējis sev priekšā (līdz 150 m, `spot_enemies()`), vai no kurienes pretinieks šāvis (līdz 250 m, `enemy_fired()`; izsauc `scripts/guard.gd` `spend_round()`). Ziņa noveco pēc 20 s.
   - Palicis kā bija: savējo `target_for()` pretinieku izvēlas pēc brīva stara jebkurā virzienā (kaujinieks pagriežas un šauj uzreiz).
4. **Saglabāšana.** Saglabājumā tagad ir: degošie laukumi, degošās mājas ar atlikušo laiku un nodegušās mājas (`scripts/throwables.gd` `save_data()`, `valid_data()`, `restore()`), lauku strādnieki un mašīnas sagrābšanas stāvoklis (`scenario.gd` `save_data()` lauki `workers`, `workers_seen`, `car`). Nodegusi māja vairs netiek iznīcināta neatgriezeniski — jumts tiek paslēpts (`scripts/site.gd` `burn_down()`, `rebuild_house()`), tāpēc jauna misija vai agrāka saglabājuma ielāde ciemu atjauno. Netiek saglabāts mašīnas brauciens pusceļā (pēc ielādes sedzējgrupa sēžas mašīnā no jauna) un braucēju vietas mašīnā.
5. **Ieraksti** (`scripts/replay.gd`). Kadrā tagad ir visi sargi (arī paslēptie un mašīnā sēdošie), savējie, ciema ļaudis, lauku strādnieki, mašīna (vieta, krava), uguns un nodegušās mājas, izkustējušies un nošautie lopi, karogs — `site_snapshot()`, `apply_site()`, `valid_site()`, `blend_site()`; tēlu pozu atskaņo `scripts/ally.gd` `replay_pose()`. Iepriekš Kliģenē ierakstu nevarēja ielādēt vispār (pārbaude prasīja tieši trīs sargus). Vecie demo ieraksti joprojām der. Vēl nav: skats no savējo acīm (izvēlnē ir spēlētājs, pirmie trīs sargi un brīvā kamera), sašautas vai degošas mašīnas izskats, mājinieki pie viensētām (`residents.gd`). Viens Kliģenes kadrs ir ap 5 KB (10 kadri sekundē).

Skaitļi — mana izvēle.

## 0.94 — divi jauni misiju apraksti (pašu misiju vēl nav)

Spēles kods nav mainīts; mainīti tikai misiju saraksta dati un testi (Kliģene 107, visi 879). Uz Windows nav palaists.

- **„Smerš” leitnanta sagūstīšana** (1945. gada ziema, Abrenes apriņķis) — plānots ieraksts ar stāstījumu pēc Z. Turčinska raksta (https://www.sargs.lv/lv/otrais-pasaules-kars/2016-04-12/stompaku-kauja-1945-gada-2-marta). Avotā par pašu sagūstīšanu ir divi teikumi; kur, kad un kā tas notika, nav teikts, un stāstījumā tas tā arī pateikts.
- **Uzbrukums Tilžā** (04.–05.06.1945.) — plānots ieraksts ar stāstījumu pēc https://latgalesdati.du.lv/notikums/1647 , https://latvijaspieminekli.lv/baltais-krusts-tilzas-pagasta-pie-akucu-purva/ un https://karavirukapi.blogspot.com/2019/05/tilzas-pagasta-lielgrivas-meza-baltais.html . Avoti nesaka, vai 12 ieslodzītos izdevās atbrīvot, kurām ēkām uzbruka un cik partizānu piedalījās.
- **Izdomātās misijas „Izsūtāmo atbrīvošana” stāstījumā** pievienots konkrēts konvoja gadījums: 1944. gadā ceļā uz Tilžu P. Ločmeļa („Smoļaka”) vīri atbrīvoja trīs arestētos (J. Logina atmiņas, Latvijas Vēsturnieku komisijas raksti, 17. sēj., 194. lpp., https://www.president.lv/lv/media/5040/download ).
- Dati: `project/assets/history/missions.json` (ieraksti `pikulevs`, `tilza`); teksti arī `VESTURES-STASTI.md`; četru jauno avotu teksti pievienoti `MISIJU-AVOTU-TEKSTI.txt` galā. Abiem ierakstiem nav ne pavēles, ne shēmu, ne apvidus.

## 0.93 — saglabājumu saraksts, zoss un cūka, pasažieri, Stompaku stāstījums

**Kas tas ir un kas nav.** Automātiskie testi: Kliģene 107, visi 875. Saglabājumu logu un zoss gaitu esmu redzējis nekustīgos kadros; skaņas neesmu dzirdējis (tie ir īsti ieraksti, pārbaudīts garums un skaļuma līkne). Uz Windows nav palaists.

- **Saglabājumu saraksts** (`project/scripts/saves.gd`; `scripts/game.gd` `save_game()`, `load_game()`, `can_save()`): F5 atver saglabāšanas logu, F9 un izvēlnes poga „Ielādēt saglabāto misiju” — ielādes logu; izvēlnē ir arī „Saglabāt misiju”. Katrs saglabājums ir atsevišķs fails; noklusējuma nosaukums ir misijas nosaukums un saglabāšanas datums un laiks (piemēram, „Kliģenes akcija, 15.11.2026. 02:06”), blakus rādīts arī spēles laiks. Nosaukumu maina turpat sarakstā (ieraksta un nospiež Enter). Katram ir „Ielādēt”, „Pārrakstīt” (saglabāšanas logā) un „Dzēst” (jānospiež divreiz). Vecais vienīgais saglabājums sarakstā paliek redzams. Katrai misijai savs saraksts.
- **Zoss** mūk, kad cilvēks pienāk tuvāk par 8 m, un šņāc; ejot kustas kājas (`scripts/animal.gd` `SHY`, `FLEE_VOICE`, `GAIT`). Šņācieni ir divi īsti ieraksti no freesound.org (CC0) — `assets/audio/hiss.wav`, `hiss2.wav`.
- **Cūka** rukšķ ik pēc 12–55 s (`animal.gd` `KINDS`); ieraksts „Pig grunt” (autors erdie, CC BY 3.0) — `assets/audio/grunt.wav`; katru reizi nedaudz cits tonis (`scripts/sound.gd` `play_at()`). Avoti un licences: `ASSETU-LICENCES.md`.
- **Pasažieri** (`scripts/scenario.gd` `ride_along()`): kad pie stūres esi tu un mašīna stāv, tuvākie savējie (līdz 15 m) iekāpj brīvajās vietās — ceļu nosegšanas grupa vienmēr, pārējie tikai atiešanas laikā. Bez kravas trīs vietas, ar kravu viena (blakus vadītājam). Kad izkāp tu, izkāpj visi. Ja pārņem stūri mašīnai, kurā jau sēž sedzējgrupa, viņi paliek un brauc līdzi. Braucot atpakaļgaitā, savus pasažierus vairs nevar notriekt (`scripts/vehicle.gd` `ram()`).
- **Stompaku stāstījums** papildināts pēc Z. Turčinska raksta (https://www.sargs.lv/lv/otrais-pasaules-kars/2016-04-12/stompaku-kauja-1945-gada-2-marta): nakts izbraukumi kamanās, arestēto atbrīvošana no slēpņiem, sagūstītais „Smerš” leitnants. Izdomātās misijas „Izsūtāmo atbrīvošana” stāstījumā pievienota Tilžas akcija 1945. gada 4./5. jūnijā (https://latgalesdati.du.lv/notikums/1647). Triju jauno avotu teksti pievienoti `MISIJU-AVOTU-TEKSTI.txt` galā.
- Skaitļi šajā ierakstā — mana izvēle.

## 0.92 — īsts blējiens, lopu gaita, sedzējgrupa ved laupījumu ar mašīnu, kritalas kavē, žogu var pārlēkt

**Kas tas ir un kas nav.** Automātiskie testi: Kliģene 106, visi 873. Lopu gaitu un sedzējgrupu mašīnā esmu redzējis tikai nekustīgos kadros, kustībā — nē; blējienu neesmu dzirdējis (tas ir īsts ieraksts, pārbaudīts garums un skaļuma līkne). Uz Windows nav palaists.

- **Aitas blējiens** ir īsts ieraksts: divi blējieni no „Sheep bleating.ogg” (Wikimedia Commons, https://commons.wikimedia.org/wiki/File:Sheep_bleating.ogg , publiskais īpašums) — `project/assets/audio/bleat.wav`, `bleat2.wav`; oriģināls `avoti-skanas/sheep_bleating.ogg`. Iepriekšējais sintezētais fails ir `rezerves-kopijas/0.91/`.
- **Lopu gaita.** Aitām, vistām un gaiļiem ejot un bēgot kustas kājas (četrkājim rikši — pa diagonāli pretējās kājas reizē; putnam kājas mijas), rumpis palecas; vista un gailis stāvot ik pa laikam knābā zemi: `scripts/animal.gd` `gait()`, `walker()`, `GAIT`; ēnotājs `scripts/animal_gait.gdshader`. Modeļiem nav skeleta, tāpēc kājas kustina virsotņu ēnotājs — tās šūpojas kā veselas, celis neliecas.
- **Labota kļūda no 0.91:** vista un gailis bēga atmuguriski, aita — iesāņus (modeļi skatījās citā virzienā). Tagad galva ir skrējiena virzienā (`animal.gd` `setup()`, `SHEEP_TURN`).
- **Sedzējgrupa un mašīna** (`scripts/scenario.gd` `seize_jeep()`, kārtība aprakstīta komentārā virs tās): kad palīgspēki iznīcināti un 70 m ap džipu 15 s nav pretinieka, tuvākais ceļu nosegšanas grupas kaujinieks (ne ložmetējnieks) sēžas pie stūres, pārējie grupas vīri, kas ir tuvāk par 160 m, salec iekšā (gaida līdz 45 s); brauc pa ceļu uz veikalu; 20 s krauj preces; uz savākšanās vietu brauc vadītājs un blakussēdētājs (aizmugurē ir krava), pārējie iet kājām. Ja 45 m no mašīnas parādās pretinieks, visi izlec. Ja pie stūres iesēžas spēlētājs, mašīna ir viņa. Mašīnas ceļš: `scripts/site.gd` `car_path()` — pa ceļiem, apkārt dziļam ūdenim; ātrums 7 m/s pa ceļu, 3,5 m/s ārpus tā. Ja mašīna ar precēm ir savākšanās vietā, kad misija beidzas, ir tie paši +100 punkti kā tad, ja to atved spēlētājs.
- **Kritalas kavē kustību:** uz guļoša stumbra, pie pussagāzta koka resgaļa un stumbeņa ātrums ir 0,4 no parastā — spēlētājam, savējiem, pretiniekiem un mašīnai; lēcienā nekavē. Arī demo misijas mežā. `scripts/landscape.gd` `add_deadwood()`, `deadwood_slow()`.
- **Aploka žogu var pārlēkt** ar lēciena taustiņu (Atstarpe), arī no vietas: `scripts/landscape.gd` `fence_ahead()`, `scripts/player.gd` `jump()`. Savējie un pretinieki žogam nelec — iet apkārt.
- **Labots:** ciema sievietes katrā kadrā rakstīja kļūdu žurnālā (`scripts/ally.gd`, `get_meta("flag")`).
- **Nav:** spēlētājs nevar braukt līdzi kā pasažieris; braukšanas stāvoklis netiek saglabāts (pēc ielādes sedzējgrupa mašīnu sagrābj no jauna); ja spēlētājs savākšanās vietā ir pirms mašīnas, misija beidzas bez mašīnas punktiem. Skaitļi šajā ierakstā — mana izvēle.

## 0.91 — avoti burtiski, Kliģenes uzvedība, kritalas, divas jaunas misijas

**Kas tas ir un kas nav.** Spēles izmaiņas pārbauda tikai automātiskie testi (Kliģene 102, visi 868); pašā spēlē neko no šī neesmu redzējis vai dzirdējis. Uz Windows nav palaists.

- **Avoti.** 27 avotu lapu pilnie teksti nolasīti un saglabāti failā `MISIJU-AVOTU-TEKSTI.txt` (blakus `LASIT-MANI.md`); visi stāstījumi ar tiem salīdzināti un laboti (`VESTURES-STASTI.md`, `project/assets/history/missions.json`). Būtiskākā kļūda iepriekšējā versijā: Āpuzniekos vairāk nekā 15 km attālumā pārgāja partizāni, nevis atkāpās čekisti. Papildināts: Īles kauja pēc Modra Zihmaņa liecības, Čevera grupas sagūstīšana (aģenti partizānus sazāļoja), Pakuļa apcietināšana, Gostiņu vakara apstākļi u. c.
- **Šāvieni.** Grupas misijā šāvienu dzird visā kartē: `scripts/squad.gd` `shot_reach()` (2500 m; demo misijā paliek 240 m), `scripts/scenario.gd` `raise_alarm()` — ziņo tuvākais sargs. Arī skaņa: šāvieniem un sprādzienam dzirdamība 1500 m (`scripts/sound.gd`).
- **Lopi.** Aitas, vistas un gaiļi mūk, kad cilvēks pienāk tuvāk par 11 m (aitas) vai 6 m (putni), bet paliek savā aplokā vai pagalmā; aita iebrēcas: `scripts/animal.gd` `shy_life()`, `SHY`. Aitas balss `assets/audio/bleat.wav` ir manis sintezēta — neesmu to dzirdējis.
- **Lauku strādnieki.** Kamēr ir gaišs un nav šauts, pieci ciema ļaudis strādā laukos; ieraudzījuši bruņotu vīru tuvāk par 70 m vai pēc trauksmes, steidzas uz tuvāko māju un paslēpjas: `scenario.gd` `spawn_workers()`, `tend_workers()`.
- **Ložmetējs.** Ložmetējnieks šauj kārtām pa 8–14 ik pēc 0,4–0,8 s un dod seguguni arī tad, ja pretinieks nav redzams (pretinieks 6 m rādiusā ap trāpījuma vietu piespiežas pie zemes un šauj retāk): `scripts/ally.gd` `suppress()`, `burst_wait()`; `scenario.gd` `suppress_point()`. Čekistu ložmetējniekam kārtas pa 10 ar 0,6 s pauzi (`scripts/guard.gd`).
- **Mašīna.** Kad džips stāv un 70 m ap to 15 s nav dzīva pretinieka, tuvākais ceļu nosegšanas grupas kaujinieks to sagrābj: `scenario.gd` `seize_jeep()`. Viņš ar to nebrauc — mašīna paliek kā trofeja, ar ko var braukt spēlētājs.
- **Kritalas.** Kliģenes mežā guļoši stumbri, pussagāzti koki un stumbeņi: `scripts/site.gd` `build_deadwood()` (bez sadursmes ķermeņa).
- **Jaunas misijas sarakstā (plānotas, nav spēlējamas):** „Kureliešu kauja pie Rendas” (18.11.1944.; ar vēstures stāstījumu) un izdomātā „Izsūtāmo atbrīvošana” (25.03.1949.; iecere — kolonna ar „Willys” priekšā, izsūtāmo kravas mašīnām un čekas karavīriem pēdējā mašīnā). Pavēles, shēmu un apvidus tām vēl nav.
- **Nav saglabāšanā:** lauku strādnieki un sagrābtā mašīna. Skaitļi šajā ierakstā — mana izvēle.

## 0.90 — vēstures stāstījumi visām misijām

**Kas tas ir un kas nav.** Teksti rakstīti 15.11.2026. pēc tīmeklī publicētajiem avotiem, kas norādīti pie katra stāsta; avotu lapas lasīju ar rīku, kas atgriež satura izklāstu, nevis burtisku tekstu, tāpēc vārdu rakstība un skaitļi pirms publicēšanas jāsalīdzina ar oriģinālu. Lapu spēlē neesmu redzējis; uz Windows nav palaists.

- **Stāstījumi** desmit misijām (visām, izņemot izdomāto demo „Slepenais kurjers”): Stompaki, Kabile, Āpuznieki, Gostiņi, Zūri, Usma, Īle, Kliģene, Čevers, Indāns–Grāvelsons — 4–7 rindkopas katrai, kopā ap 3500 vārdu. Dati: `project/assets/history/missions.json`, lauki `story` un `story_sources`; raksta `tools/stories.py` (izstrādes mapē). Lasāms arī `VESTURES-STASTI.md` blakus `LASIT-MANI.md`.
- **Kur redzams:** misiju sarakstā zem „VĒSTURISKĀ IZZIŅA” vispirms stāstījums un „Stāstījuma avoti” ar saitēm, tad kā līdz šim — ko rāda fotogrāfijas, laikapstākļi, kartes, avoti. `project/scripts/mission_browser.gd` `history_story()`, `history_reference()`.
- **Kur avoti nesakrīt, tas pateikts tekstā:** Āpuznieku kaujas datums (1.01.1946. vai 31.12.1945.), NKVD zaudējumi Stompakos (46 vai 32), Pārupa bojāejas gads, vārdu rakstība Zūros, Īles grupas lielums (27 vai 30), Čevera sagūstīto skaits.
- **Kliģene:** avotos ir tikai viens foto paraksts, tāpēc stāsts ir īss un godīgi pasaka, ka norise nav zināma.
- **Nav izmantots:** arhīvu dokumenti, grāmatas (piem., H. Bruņinieka „Nāvi mānot”, „Nezināmais karš”) un U. Neiburga disertācija — tikai tīmekļa lapas.

## 0.89 — vēsturiskā izziņa kā stāsts

**Kas tas ir un kas nav.** Tekstu pārbaudīju, izdrukājot to Kliģenes un Stompaku misijai; pašu lapu spēlē neesmu redzējis. Uz Windows nav palaists.

- **Vēsturiskā izziņa** misiju sarakstā vairs nav „A pielikums … H pielikums” ar aizzīmēm, bet stāsts ar sadaļām: „Kas notika” (spēki, norise, iznākums), „Kas par to vēl zināms”, „Kas nav zināms”, „Ko rāda fotogrāfijas un liecības”; beigās uzziņai — laikapstākļi, kartes un fotogrāfijas, avoti. `scripts/mission_browser.gd`: `history_story()`, `prose()`, `appendix()`.
- **Saturs nav mainīts:** teksts ir tas pats, kas `assets/history/missions.json` pavēles datu pielikumos A–G, tikai salikts teikumos; nekas nav pielikts klāt. Rindas, kas ir spēles iecere („(iecere)”, „spēles iecere”), un tukšās „Nav zināmi.” stāstā netiek rādītas; avota veida zīmes [F], [A], [V], [?] noņemtas.
- Pielikums „Kas pavēlē izdomāts spēlei” uz vēsturi neattiecas: misijām, kam lapā rāda pilnu pavēli, tas ir zem pavēles; spēlējamai Kliģenes misijai šajā lapā to vairs nerāda.
- **Vājā vieta:** tie ir tie paši īsie fakti, tikai teikumos — plūstoša literāra stāstījuma nav, jo to es nedrīkstu izdomāt. Kliģenei avotos ir ļoti maz, tāpēc „Kas notika” ir trīs teikumi.

## 0.88 — drēbes vīrieša pamatķermenim

**Kas tas ir un kas nav.** Redzēju studijas kadrus (četras figūras: stāv, iet, paceļ roku, no muguras; tuvplāns līdz jostai); ciemā neesmu skatījies. Uz Windows nav palaists.

- **Otrs vīrietis ar savu modeli** `assets/models/man2.scn` — vīrieša pamatķermenis no `Blender.zip` (Character Creator; ādas tekstūras no `Obj.zip`). Drēbes: `scripts/woman.gd` `clothe()` un `shell()` no paša ķermeņa tīkla uztaisa atsevišķu čaulu — nogludina (muskuļu reljefs pazūd) un atbīda no ādas (krekls 2,4 cm, bikses 3 cm); āda zem čaulas ievilkta (`scripts/dress.gdshader`, `sink`). Galvā cepure (`cap_mesh()`), jo modelis ir bez matiem. `MEN` otrais ieraksts; ciemā katrs trešais vīrietis ir „Nathan” vai šis, pamīšus.
- **`john.zip` atvērts un pārbaudīts:** nekustīga figūra bez skeleta (7 tīkli, `soap.FBX`); tekstūrās seja ar irokēzi un rētu pār aci, veste ar uzrakstu „S.A.S.” un Lielbritānijas karogu — tas ir „Soap” no spēles „Call of Duty: Modern Warfare”. Svešas spēles varonis, turklāt bez skeleta — spēlē nav ielikts.
- **Zināmās vājās vietas:** kreklam nav apkakles un pogu (gluda čaula, kakla izgriezums stūrains), bikšu gali pie potītēm robaini, apavi ir nokrāsotas basas pēdas, cepure ir vienkāršs kupols ar nagu; sejai ir tumši acu apvilkumi no modeļa tekstūras. Skaitļi (gludināšanas kārtas 8 + 14 gurniem, biezumi, krāsas) — mana izvēle.
- **Licence nav noskaidrota** (`Blender.zip` — „Realistic Human Basemesh”, saņemts no drauga).

## 0.87 — lauki bez kokiem, vēl viena sieviete, „Survivalist” citām misijām

**Kas tas ir un kas nav.** Sievieti un „Survivalist” redzēju studijas kadros; laukus pārbauda tikai tests (1438 punkti laukos, nevienā nav koka), pašu ainavu neesmu skatījies. Uz Windows nav palaists.

- **Lauki.** Labībā, rugainē un uzartā laukā koku un krūmu nav: `scripts/site.gd` `wooded()` un krūmu cikls `build_brush()`. Cēlonis jaunaudzei uzartā laukā: `young_stand()` ņēma lauku lozes no 78, bet 78–87 ir aramzeme — tagad no 88 (tikai ganības). Birzs ap bunkuru vairs nav lauka gabals (`field_roll()`).
- **Piektā sieviete** `assets/models/woman6.scn` — arhīvs `elegant-woman.zip` (Character Creator modelis): gaiši zils krekls ar uzrotītām piedurknēm paliek; modeļa īsie svārki un augstpapēžu kurpes izmestas, apakšdelmi, zeķes un apavi uzkrāsoti, virsū garie svārki, priekšauts un lakats. `scripts/woman.gd` `MODELS["woman6"]`, `CC_KEYS`, `CC_CHILD`, `LOOKS` septītais ieraksts.
- **„Survivalist”** — `assets/models/survivalist.scn` ar astoņiem paša klipiem (Idle, Walk, Run, CrouchWalk, Jump, Talk, Death, RiflePose) un `scripts/survivor.gd` (`build()`, `play()`; veste, mugursoma un cimdi ieslēdzami). Nevienā misijā nav izmantots — sagatavots citām misijām. Sagatavo `tests/import_survivor.gd`.
- **`tests/import_woman.gd`:** `--drop` katrai virsmai atsevišķi, vairāku materiālu tīklus sadala, `--tex=<mape>` tekstūrām, Z-uz-augšu tīkli, liekie skeleti izmesti.
- **Neizmantoti:** `Blender.zip` — kails, muskuļots vīrieša pamatķermenis bez drēbēm (uzkrāsots izskatās pēc triko); `john.zip` — fails `soap.FBX`, pēc nosaukuma spēles „Call of Duty” varonis, tāpēc nav atvērts; `woman-face.zip` — seja bez skeleta (sieviešu modeļiem galvu nomaiņas nav).
- **Licences nav noskaidrotas** ne `woman6.scn`, ne `survivalist.scn` (arhīvos licences teksta nav).

## 0.86 — pietupšanās ar C, kritušie uz zemes, uguns, džips

**Kas tas ir un kas nav.** Kritušo pozas redzēju studijas kadros; pārējo pārbauda tikai automātiskie testi (Kliģene 98, visi 860). Pašā spēlē neesmu skatījies, uz Windows nav palaists.

- **Pietupšanās.** C — nospiež vienreiz un paliek pietupies, nospiež vēlreiz — pieceļas (guļus stāvoklī C uzreiz pieceļ pietupienā). Ctrl — tup tikai, kamēr tur. `scripts/player.gd` (`crouch_latched`, `_unhandled_input()`), `scripts/settings.gd` (jauna darbība `crouch_toggle`, iestatījumos „Pietupties / piecelties”), uzraksts `scripts/game.gd`.
- **Kritušie.** Pēc krišanas katru rokas un kājas posmu noliek uz virsmas zem tā — zemes vai kastes/akmens līdz 0,9 m augstumam: `scripts/art.gd` `settle()` (izsauc `fallen_pose()`). Līdz ar to „gaisā” paceltu ceļu un roku vairs nav.
- **Misiju saraksts.** Zem attēla tagad ir tikai vietas nosaukums: `scripts/mission_browser.gd`. Teikumi „iepriekš spēlē bija …” izņemti no `assets/history/missions.json` (11 vietas).
- **Uguns.** Degoša mašīna apdedzina visus 3 m rādiusā, degoša māja — mājā un 2 m no sienām: `scripts/throwables.gd` `scorch()`. (Degpudeles liesma spēlētāju apdedzināja jau iepriekš.)
- **Māja nodeg.** Ja degpudele saplīst pie dzīvojamās mājas loga vai durvīm (līdz 0,75 m no loga vidus) vai bēniņos (pa zelmiņa logu, caur jumtu), aizdegas visa māja; pēc 75 s jumts un zelmiņi pazūd, koka sienas ir melnas, mūra — nokvēpušas, šaušanas vietu tajā vairs nav. `scripts/site.gd` `house_at()`, `near_house()`, `burn_down()`; `throwables.gd` `burn_house()`.
- **Džips.** Līdz šim braucēji „redzēja” jebkuru partizānu vai spēlētāju 90 m rādiusā, ja vien starpā nebija ēkas vai reljefa — arī guļošu mežā un aiz muguras. Tagad `scripts/scenario.gd` `jeep_sees()`: 90 m tikai stāvošam klajā vietā un braukšanas virzienā (±100°); pietupies ×0,45, guļošs ×0,2, mežā ×0,35, jaunaudzē ×0,5, garā zālē pietupies ×0,5, ēkā vai šaušanas vietā 12 m. Paziņojumi atšķiras: „piebrauc pie ciema un izkāpj” vai „izlec no mašīnas un ieņem pozīcijas”.
- **Zināmās vājās vietas:** kritušā rumpis pie sienas joprojām var ielīst sienā, un uz kastes uzkrīt tikai rokas un kājas, ne viss ķermenis; par nodedzinātu māju soda punktu nav; uguns un nodegušas mājas netiek saglabātas (pēc ielādes māja ir vesela); demo misijas sētā mājas nodegšanas nav. Visi skaitļi šajā ierakstā — mana izvēle.

## 0.85 — „Sophia” un „Nathan” ciemā

**Kas tas ir un kas nav.** Redzēju studijas kadrus (septiņas figūras, stāvot, ejot un ar paceltu roku); pašā ciemā neesmu skatījies. Uz Windows nav palaists.

- **Ceturtā sieviete** `assets/models/woman5.scn` — Renderpeople „Sophia” (`rp_sophia_animated_003_idling.fbx`). Modelis ir apģērbts (balta blūze, džinsi): blūze paliek, garās piedurknes, zeķes un apavi uzkrāsoti, virsū svārki, priekšauts un lakats. `scripts/woman.gd`: `MODELS["woman5"]`, `LOOKS` sestais ieraksts.
- **Vīrietis ar savu modeli** `assets/models/man1.scn` — Renderpeople „Nathan” (`rp_nathan_animated_003_walking.fbx`). T krekls un džinsi pārkrāsoti par kreklu ar garām piedurknēm un tumšām biksēm, kedas — par tumšiem apaviem. `woman.gd` `MEN` (divas krāsu kārtas, numuri no `MAN_FROM` 1000); ciemā katrs trešais vīrietis — `scripts/residents.gd` `spawn()` (`modelled`).
- **Cits skelets.** Renderpeople kauliem garenass nav Y: `woman.gd` `aim()` virzienu ņem no kaula uz tā „bērnu” (`RP_KEYS`, `RP_CHILD`); „Sophia” miera poza (roka uz gurna, sakrustotas kājas) tiek iztaisnota (`RP_UPRIGHT`). Karodziņš tagad turas pie `grip()` mezgla. FBX ielasa `tests/import_woman.gd` (`--limit=`, `--nonormal`).
- **Tests:** `tests/site_checks.gd` — jauna pārbaude (vīrietim nav svārku, roka ar karodziņu augšā, „Sophia” stāv taisni); Kliģenē 96 pārbaudes.
- **Zināmās vājās vietas:** „Sophia” gari vaļēji mati redzami zem lakata, blūzes apakšmala vietām robaina; „Nathan” ir bez cepures, ar mūsdienu matu griezumu un rokas pulksteni, krekls piegulošs, abām krāsu kārtām viena seja. Krāsas, svārku platums 1,08, lakata palielinājums 1,17, „katrs trešais vīrietis” — mana izvēle.
- **Licence nav noskaidrota:** arhīvos licences teksta nav; modeļus atsūtīja draugs. Pirms spēli rāda citiem, jāpārbauda Renderpeople noteikumi.

## 0.84 — trešā sieviete, blūzes peldkostīmu modeļiem

**Kas tas ir un kas nav.** Redzēju studijas kadrus (četras figūras no priekšas un sāniem, tuvplāns līdz viduklim); pašā ciemā un kustībā neesmu skatījies. Uz Windows nav palaists.

- **Jauns modelis** `assets/models/woman4.scn` — „Bouncy Beach babe walking in bikini (animated)” (jungle_jim, CC BY 4.0), ar skeletu. Peldkostīms noņemts; `scripts/woman.gd` `MODELS["woman4"]`, `LOOKS` piektais izskats.
- **Drēbes** modeļiem bez drēbēm („woman2” un „woman4”): `woman.gd` `dress()` pēc kaulu svariem iezīmē, kur ir blūze (rumpis un rokas līdz plaukstai), zeķes un apavi, un `scripts/dress.gdshader` tās uzkrāso uz ķermeņa un nedaudz „uzpūš”. Krūtis saspiež `flatten()` (lai būtu brīva blūze, nevis peldkostīma figūra), ēnojumu pārrēķina `renormal()`. Gurni zem svārkiem ievilkti, svārki šiem modeļiem platāki (`"skirt"`), tāpēc ķermenis vairs nespiežas cauri svārkiem. Iepriekšējā stingrā „kaste” ar priekšauta krūšdaļu „Lily” modelim ir izņemta.
- **Neizmantots:** cīkstones modelis („Animated Female Fighter”, bila) — zem maskas, cimdiem un topa tam ķermenis ir izgriezts (caurums sejā, nav plaukstu locītavu), bez tiem tas nav lietojams.
- **Zināmās vājās vietas:** blūze ir pieguloša (uzkrāsota, nevis šūta); apavi ir nokrāsotas basas pēdas — tuvumā redzami pirksti; kakla izgriezums stūrains. Skaitļi `FLAT_ROOM 3,5`, `FLAT_KEEP 0,04`, uzpūšana 1 cm, svārku platums 1,1 un 1,15, zeķu un apavu krāsas — mana izvēle.

## 0.83 — riņķis ap gurniem, vēl divas sejas

**Kas tas ir un kas nav.** Redzēju vienu studijas kadru ar septiņiem tēliem no priekšas; pašā spēlē un no sāniem neesmu skatījies.

- **Riņķis ap jostasvietu.** Tas bija formas tērpa svārku daļa zem jostas: zemnieka drēbēm tā pārkrāsota bikšu krāsā, bet stāvēja nost no ķermeņa kā riepa (priekšā un aizmugurē līdz 18 cm no ass, gurni — 12 cm). Tagad šīs virsotnes pievilktas pie gurnu elipses (`scripts/wardrobe.gd`: `tuck_hem()`, `HEM`). Attiecas uz partizāniem un ciema vīriem. Jostas vieta virs tās joprojām ir nedaudz izcelta.
- **Sejas** (`wardrobe.gd`: `LOOKS`, `GUARD_LOOKS`): „Rubenis” — sirms vīrs ar bārdu (`casual_confidence_1.glb`), viens čekists — tumši sprogaini mati, gludi skūts (`hotel_staff_in_burgundy.glb`). Tagad atšķirīgas galvas: 4 partizāniem no 8, 3 čekistiem no 6, 2 ciema vīriem no 3. „Rubenis” ir bez cepures.
- Nav izmantots: `executive_in_a_gray_suit.glb` (sieviete), `casual_pink_halter_top_portrait.glb`, `casual_denim_belted_shorts_look.glb`, `monochrome_muse.glb`, `casual_portrait.glb` (tekstūra pēc pārveidošanas sabojāta — šiem failiem UV ir saspiestas citādi) un visas pēc tam atsūtītās sieviešu figūras — nevienai nav skeleta.
- Labots licences ieraksts: „Casual Trekker” autors ir restore50, CC BY 4.0.
- Pārbaudes: Kliģenes posms 95, kopā 857.

## 0.82 — sejas no atsūtītajām figūrām

**Kas tas ir un kas nav.** Redzēju studijas kadrus ar četriem tēliem no priekšas un sāniem; pašā spēlē jaunās galvas neesmu redzējis. Visas atsūtītās figūras ir nekustīgi skenējumi bez skeleta mūsdienu drēbēs (200–900 tūkstoši trijstūru) — kustēties tās nevar, tāpēc no tām ņemtas tikai galvas.

- Jaunas galvas (`scripts/wardrobe.gd`: `LOOKS`, `GUARD_LOOKS`, lauks `swap`): „Gulbis” — plikgalvis ar bārdu (`inked_warrior.glb`), „Mednis” — tumši mati (`casual-trekker.zip`), viens čekists — gludi skūts, gaišiem matiem (`001534_the_man_in_the_gray_hoodie.glb`).
- Sagatavošana: `tests/scan_head.py` — figūru mērogo līdz 1,80 m, pagriež ar seju uz priekšu (deguna virzienu atrod pats), nogriež zem kakla, galvu novieto spēles galvas vietā, vienkāršo līdz 4000 trijstūriem; tekstūra 512 px.
- Cepures: partizāniem ar nomainītu galvu („Līdaka”, „Gulbis”, „Mednis”) žokejcepures vairs nav (`wardrobe.gd`: lauks `bare`). Tā bija veidota vecajai galvai ar matu apjomu un jaunajām galvām stāvēja kā plāksne pakausī. Fotogrāfijā vīri ir ar cepurēm — tas ir solis atpakaļ, kamēr cepure nav pielāgota.
- Tagad atšķirīgas galvas: 3 partizāniem no 8, 2 čekistiem no 6, 2 ciema vīriem no 3; pārējiem — līdzšinējās sejas.
- Nav izmantots: `elegant_groom_in_a_gray_suit.glb` (galva stipri pagriezta un noliekta, smaids), `casual_confidence.glb` (galva noliekta), sieviešu figūras `woman_standing_v16.glb`, `summer-confidence.zip`, `blonde_confidence.glb`, `blonde_female_character.glb` (bez skeleta; sievietes galvu uz spēles sievietes ķermeņa vēl nemāku uzlikt).
- Pārbaudes: Kliģenes posms 95, kopā 857 (cepuru pārbaude pielāgota: partizāni ar nomainītu galvu ir bez cepures).

## 0.81 — kritušo pozas, traktors

**Kas tas ir un kas nav.** Redzēju divus nekustīgus kadrus: piecus kritušos blakus un traktoru pie šķūņa. Pašu krišanu kustībā neesmu redzējis. Krišanas animācija visiem joprojām ir viena (uz priekšu); atšķiras tas, kā ķermenis guļ pēc tās.

- **Kritušo pozas** (`scripts/art.gd`: `fallen_pose()`, `fallen_kind()`, `FALLEN_KINDS` 5): uz vēdera; uz muguras ar izplestām rokām; uz sāna ar pievilktiem ceļiem; uz vēdera ar roku un kāju sāņus; uz muguras ar saliektu celi un roku pāri krūtīm. Pozu nosaka tēla numurs, tāpēc viens un tas pats tēls vienā spēlē krīt vienādi. Pāreja sākas krišanas beigās (ap 0,6 s) — ķermenis pārveļas. Attiecas uz partizāniem, čekistiem un ciema vīriem; sievietēm (cits modelis) poza ir viena — uz sāna.
- **Traktors** (`assets/models/trees/tractor.res`; `scripts/site.gd`: `tractor_at`, `build_scenery` daļā pie šķūņiem): viens traktors pie pirmā šķūņa ārpus ciema vidus, 3,1 m garš, ar sadursmi — aiz tā var slēpties. No atsūtītā `tractor-fordson.zip` (Collada `.dae`; pārvēršana `tests/tractor_model.py`, tad `tests/import_tree.gd`). Autors un licence arhīvā nav norādīti. Vai Kliģenē 1949. gadā bija traktors, nav zināms — spēles iecere.
- `tests/import_tree.gd`: ja avotā nav normāļu, tās aprēķina.
- Pārbaudes: Kliģenes posms 95, kopā 857.

## 0.80 — uzarts lauks, otrs sievietes modelis, atsūtītās vīriešu galvas

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus: uzartu lauku, četras sievietes blakus, sievieti pie mājas, „Līdaku” ar jauno galvu, veco vīru pie mājas un četrus tēlus studijas skatā (tostarp čekistu). Čekistu ar jauno galvu pašā spēlē neesmu redzējis. Windows ātrums nav mērīts.

- **Uzarts lauks** (`scripts/site.gd`: `field_kind()` atgriež 3; `scripts/terrain_site.gdshader`: `ploughed`): katrs desmitais lauku gabals, kas līdz šim bija ganības, tagad ir aramzeme — brūna zeme ar vagām ik pa 0,75 m un nelīdzenām malām. Tas ir tikai zīmējums uz zemes: reljefa (velēnu, kunkuļu) nav, un tuvumā tas izskatās gludāks nekā tavās fotogrāfijās. Zāle un krūmi tur neaug.
- **Otrs sievietes modelis** (`assets/models/woman2.scn` — „Lily”, patromes, CC BY 4.0; `tests/import_woman.gd --name=woman2`): cita seja un augums. Avotā modelis ir peldkostīmā, tāpēc rumpim pielikta blūze un priekšauta krūšdaļa kā stingras formas; svārki, priekšauts, lakats kā pirmajam. Basām kājām. Ciemā sievietes tagad mijas starp abiem modeļiem, četri krāsu varianti (`scripts/woman.gd`: `MODELS`, `LOOKS`).
- **Vīriešu galvas** (`scripts/wardrobe.gd`: `swap_head()`; sagatavošana `tests/head_model.py`): atsūtītās galvas pielāgotas spēles ķermenim pēc acīm un piestiprinātas pie galvas kaula, modeļa paša seja paslēpta. Tā ir stingra galva — sejas izteiksme nemainās.
  - „Līdaka” — `man_head.glb` (bez tā matiem); cepure viņam sēž pakausī, nevis uz pieres.
  - Viens čekists no sešiem — tā pati galva ar formas cepuri.
  - Ciema vīri: `free_old_man_head.glb` (kails vecis) un `old_man_bust.glb` (vecis ar savu cepuri).
  - Pārējie septiņi partizāni un pieci čekisti ir ar līdzšinējām sejām. `face_man.glb` (tikai sejas maska ar bārdu) un `turkish_older_man_face.glb` (2 miljoni trijstūru bez tekstūras) nav izmantoti.
- Neizmantotie sieviešu modeļi: `woman_dress_2.glb`, `woman.glb` (bez skeleta — nevar kustēties), `nude_women.glb` (skenējums bez tekstūras).
- Pārbaudes: Kliģenes posms 95, kopā 857.

## 0.79 — īsts sievietes modelis ciema iedzīvotājām

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus: trīs sievietes blakus (stāv, iet, vicina roku), seju tuvplānā un sievieti ar karodziņu pie mājas Kliģenē. Iešanu kustībā neesmu redzējis. Atsūtītās vīriešu galvas (partizānu un čekistu sejām) šajā versijā vēl NAV izmantotas.

- 0.78 „sieviete” bija pārģērbts vīrieša modelis ar vīrieša seju — tas ir izmests (`scripts/wardrobe.gd` atgriezts 0.77 stāvoklī; faili `assets/models/heads/sieva1.f32` un `sieva2.f32` vairs netiek lietoti, bet tavā mapē palikuši — dzēst es tur nevaru).
- Jaunais modelis: `assets/models/woman.scn` no atsūtītā `fuse_woman_1.glb` („.Fuse Woman 1”, Leonardo Carvalho, CC BY 4.0) — sievietes ķermenis un seja ar savu skeletu. Ievešana: `tests/import_woman.gd` (tekstūras līdz 512 px; izmesta necaurspīdīgā radzenes kārta; acīm pieliktas varavīksnenes, jo modeļa acu āboli bija balti).
- Drēbes (`scripts/woman.gd`: `build()`, `LOOKS` — trīs krāsu varianti): modeļa kleitas augšdaļa pārkrāsota par gaišu svītrainu blūzi; pielikti gari tumši svārki līdz apakšstilbiem, priekšauts un lakats; vaļējie rudie mati paslēpti; zābaki tumšāki. Blūze ir bez piedurknēm — piedurkņu modelī nav.
- Pozas (`woman.gd`: `animate()`): rokas gar sāniem, soļojot kustas kājas un rokas, sveicot labā roka ar karodziņu ir augšā. Svārki ir stingra forma pie gurniem — ejot tie neplīvo.
- Ciemā katrā otrajā mājā pretī iznāk sieviete (`scripts/residents.gd`: `spawn()`; `scripts/ally.gd`: mainīgais `woman`).
- Pārējie atsūtītie sieviešu modeļi nav izmantoti: `woman_dress_2.glb` un `woman.glb` ir bez skeleta (114 un 509 tūkstoši trijstūru, mūsdienu apģērbs), `nude_women.glb` — 2 miljonu trijstūru skenējums bez tekstūras, `lily.glb` — ar skeletu, vēl neapskatīts.
- Pārbaudes: Kliģenes posms 95, kopā 857.

## 0.78 — meža zemsedze, lopi aplokos, mūra mājas, sievietes ciemā, bēniņu logs

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus no Kliģenes: jostasvietu, skrējienu no sāniem, papardes un akmeņus, aplokus, piesietu govi, mūra mājas, šāvēju bēniņu logā un sievieti pie mājas. Demo misijā zemsedzi neesmu redzējis (tur ir tikai akmeņi un celmi). Windows ātrums nav mērīts.

- **Līnija ap jostasvietu.** Tā bija formas tērpa josta: krāsu zemnieku drēbēm pārkrāsoja, bet jostas reljefs un ēna palika (`scripts/summer.gdshader`: mainīgais `band`). Tagad jostas joslā reljefs, ēna un metāla spīdums izslēgti. Pati jostas ģeometrija modelī ir palikusi — redzams viegls izcilnis.
- **Skrējiens.** Rumpja noliekums uz priekšu lielāks (`scripts/gait.gd`: `lean()`): skrienot ap 17°, sprintā ap 32° (bija ap 11° un 33°).
- **Meža zemsedze** (`scripts/landscape.gd`: `build_floor()`; kopīga abiem apvidiem): papardes puduros (1302), sēnes — baravikas un mušmires (1179), laukakmeņi (754), celmi (277) Kliģenē. Demo misijā (novembris) ir tikai laukakmeņi un celmi. Laukakmeņi, kas platāki par 0,9 m, ir šķērslis un aizsegs; mazākajiem, papardēm, sēnēm un celmiem sadursmes nav. Kliģenē akmeņi ir arī lauku malās un pa retam ganībās (`scripts/site.gd`: `boulder_here()`).
- **Lopi** (`site.gd`: `paddock()`, `pen_free()`; `scripts/animal.gd`: `tether()`): govis ganībās stāv iežogotā aplokā; pie kūts govs ir piesieta pie mieta; zirgi pie šķūņa piesieti; pie kūtīm aploki ar aitām (5) un cūkām; būdas suns (katrs trešais) ir ķēdē, pārējie divi veidi — vaļā. Aploka kārtis ir šķērslis. Dzīvnieki joprojām stāv uz vietas, cūkas un aitas ir nekustīgi modeļi bez balss. Kazu nav — nav modeļa. Par nošautu cūku 15, par aitu 10 soda punkti (`scripts/scenario.gd`: `PENALTY`).
- **Mūra mājas** (`scripts/masonry.gdshader`; `site.gd`: `build_house()`): līdzšinējām mūra ēkām — laukakmeņu mūris javā ar ķieģeļu stūriem; katra piektā dzīvojamā māja — sarkanu ķieģeļu. Tālumā ķieģeļu raksts ņirb.
- **Sievietes ciemā** (`scripts/wardrobe.gd`: `WOMEN`, `scarf()`, `skirt_part()`, `wear_skirt()`; `scripts/residents.gd`: `spawn()`): katrā otrajā mājā pretī iznāk sieviete — lakats, gaiša blūze, gari svārki ar priekšautu, mazāks augums, cita galvas forma. Tas ir vienkāršojums: ķermenis un sejas āda ir no vīrieša modeļa, un tuvplānā seja joprojām izskatās vīrišķīga.
- **Bēniņi** (`site.gd`: `gable()`, `add_post()`; `scripts/ally.gd`): zelminis tagad ir pilns dēļu trijstūris ar loga atveri (0,9 × 1,1 m), un šāvēja vieta ir iekšpusē aiz tā. Līdz šim zelminis sedza tikai vidusdaļu, spēlētāja vieta bija 0,3 m ārpus sienas.
- Modeļi: paparde, saldsaknīte, cūka, aita, celms — no atsūtītajiem failiem, vienkāršoti ar `tests/decimate_model.py` un `tests/import_tree.gd` (cūka un aita no 2 miljoniem līdz 2500 trijstūriem). Nav izmantots `cc0__apple_moss_bartramia_pomiformis.glb`: tas ir 8 cm liels sūnu ciņa skenējums ar 1,4 miljoniem trijstūru.
- Skaitļi (daudzumi, attālumi, katra piektā māja, katra otrā māja, soda punkti) ir mana izvēle.
- Pārbaudes: Kliģenes posms 95, kopā 857.

## 0.77 — vienots mežs visās misijās, gājiena izkārtojums, mazāks ekrāna teksts

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus (demo mežs, abu misiju ekrāna teksts un karte). Izkārtojumu gājienā mežā pārbaudīju pēc kaujinieku koordinātām; ķīli klajumā un čekistu izkārtojumu kustībā neesmu redzējis — tos pārbauda tikai aprēķina tests. Windows ātrums nav mērīts.

- Demo misijas mežs: tās pašas priedes ar pelēko apakšējo un oranžo augšējo mizu, sūnu sega un sūnu ciņi kā Kliģenē. Kopīgais kods pārcelts uz `scripts/landscape.gd` (`add_pines()`, `add_moss()`, `moss_texture()`, `build_moss()`), zemes ēnotājs `scripts/terrain.gdshader`. Sniegā ciņi nobalē kopā ar zemi (`landscape.gd`: `snow_on_moss()`, izsauc `weather.gd`). Zaļos krūmu modeļus demo misijā neliku — tur ir novembris.
- Demo pavēle (`assets/history/missions.json`, ieraksts `demo`): pielikti apzīmējumi, laikapstākļi, „viens līmenis augstāk” un punkts par civiliedzīvotājiem; shēmā (`tests/demo_scheme.py` → `assets/history/schemes/demo.jpg`) sarkani raustīti rombi ar jautājuma zīmi un apzīmējumu rāmis. Rombu vietas ir pieņēmums, nevis patruļu īstie maršruti. Misija ir izdomāta, tāpēc arī „grupas komandiera iecere” ir izdomāta.
- Ekrāna kreisais augšējais stūris (`scripts/game.gd`: `build_ui()`): mazāks teksts (virsraksts 13, rindas 11, laika rindas 10), datums, laikapstākļi un termiņš tagad ir rāmī, nevis zem tā; paziņojums vienmēr zem rāmja.
- Karte Kliģenes misijā ir tādā pašā izmērā kā demo (225 punkti; `scripts/map.gd`). Līdz šim tā bija 360 × 312, lai labāk saskatītu horizontāles — tās tagad ir sīkākas.
- Gājiena izkārtojums partizāniem (`scripts/ally.gd`: `form_spot()`, `SPACING` 5 m; `scripts/scenario.gd`: `formation()`): vienas grupas kaujinieki, kas iet uz tuviem mērķiem, mežā iet kolonnā ar 5 m atstatumu; klajumā otrais iet 5 m pa diagonāli aiz pirmā, trīs un vairāk — ķīlī. 12 m no mērķa izkārtojums izjūk un katrs ieņem savu vietu. Mērīts mežā: atstatums 5–8 m, jo sekotājs nedaudz atpaliek.
- Tas pats čekistiem (`scripts/guard.gd`: `keep_interval()`, `INTERVAL` 5 m) patruļā, meklēšanā un steidzoties palīgā; kaujas pārskrējienos nedarbojas. Palīgspēku gājiena ceļš pēc izkāpšanas klajumā izvērsts ķīlī (`scenario.gd`: `set_march_routes()`).
- MG 34: tas nebija pazudis — „Asarim” tas ir, gājienā uz pleca. Bet bez rīkojuma (misijas sākumā) ložmetējnieks uzreiz apgūlās zālē, un grupā stāvošo vidū ložmetēju neredzēja. Tagad viņš guļas tikai mērķī vai tēmējot (`ally.gd`: `_physics_process()`).
- Kliģenes „Norādes spēlētājam” sarakstā ieroči bija novecojuši („Mednis” MP 40, „Irbe” Mosin); tagad no sastāva — abiem StG 44.
- Skaitļi (5 m, 12 m, 40 m mērķu tuvums, teksta izmēri) — 5 m ir tavs, pārējie mana izvēle.
- Pārbaudes: Kliģenes posms 94, kopā 856.

## 0.76 — sūnu sega un priedes miza

**Kas tas ir un kas nav.** Redzēju piecus nekustīgus kadrus. Sūnas ir tekstūra uz zemes un zemi kupoli, nevis atsevišķi sūnu stiebri; kritalu, celmu un ķērpju uz stumbriem (kā pirmajā fotogrāfijā) nav. Windows ātrums nav mērīts.

- Sūnu sega mežā: zemes ēnotājs (`scripts/terrain_site.gdshader`) mežā liek fotogrāfisku sūnu tekstūru `assets/textures/moss_ground.jpg` divos mērogos; vietām paliek skuju nobiru laukumi. Sūnas sākas 4 m no meža malas un no 30 m ir vienlaidu (`scripts/site.gd`: `MOSS_FROM`, `MOSS_FULL`, `bake_mask()`); jaunaudzēs sūnu nav. Līdz šim sūnas bija tikai zaļgans tonis sila dziļumā.
- Sūnu ciņi (`site.gd`: `build_moss()`, `MOSS_TRIES`, `MOSS_NEAR`): ap 7500 zemu kupolu ar to pašu tekstūru, 1,4–4 m plati, līdz 0,8 m augsti, redzami līdz 80 m. Bez sadursmes.
- Sūnu tekstūra ir no atsūtītā `moss_clump.glb` („Moss clump”, autors ZiemniaQ, CC BY 4.0). Pašu modeli neizmantoju: vienkāršots līdz 320 trijstūriem tas izskatījās pēc tumšām lauskām.
- Priedes miza: atsūtītais `old-pine.glb` ir priedes stumbra posma skenējums (541 176 trijstūri) ar pareizo pelēko, plākšņaino mizu. No tā tekstūras izgriezu mizas laukumu un uzliku priedes modeļa stumbra apakšējai trešdaļai; vidū pāreja, augšā paliek oranžā miza (`tests/pine_model.py`, materiāli `BarkLow`, `BarkMid`; cilindriskas UV). Tālo priežu stumbriem — `assets/textures/pine_stem.jpg` ar tādu pašu pāreju (`site.gd`: `build_forest()`).
- Nav izmantots: `SH06_EuonymusEuropaea_*.zip` (segliņš) — modeļi ir tikai 3ds Max `.max` formātā, ko šeit nevar atvērt.
- Skaitļi (4 m, 30 m, 60 000 mēģinājumu, 80 m, mizas joslu robežas 30 % un 44 % augstuma) ir mana izvēle.
- Pārbaudes: Kliģenes posms 93, kopā 855.

## 0.75 — priedes un otrs lapu koks no atsūtītajiem modeļiem, egļu melnie trijstūri

**Kas tas ir un kas nav.** Redzēju četrus nekustīgus kadrus. Ātrums uz Windows nav mērīts — priedes modelis ir daudz smagāks par līdzšinējo vainagu. Abu modeļu licence man nav zināma. Abi modeļi ir stipri vienkāršoti un palielināti, tāpēc skujas un lapas tuvplānā ir lielākas nekā dabā.

- Priede (`assets/models/trees/ntp-pine.res`, 7914 trijstūri) no atsūtītā `New_Folder_-_Copy__12__1.zip` (`untitled.blend`, „NTP4 Pine V1 10 LOD1”, 246 183 trijstūri, 8,8 m). Vienkāršošana — `tests/pine_model.py`: čiekuri izmesti, atstāti 3 % zaļo un 1,2 % sauso skuju zariņu, katrs palielināts 4 reizes, zari vienkāršoti; pēc tam `tests/import_tree.gd`.
- Priedi kā modeli rāda līdz 50 m (`scripts/site.gd`: `PINE_NEAR`, `build_forest()`), tālāk — līdzšinējais vainags ar stumbru. Pieaugušai priedei modelis palielināts ap 3 reizes un platumā sašaurināts (`PINE_SLIM` 0,55), lai stumbrs nebūtu resnāks par pusmetru; jaunaudzes priedītēm — 0,85. Modelis met ēnu (`scripts/landscape.gd`: `add_multimeshes()` jauns parametrs `shadows`).
- Otrs lapu koks (`assets/models/trees/leafy2.res`, 8094 trijstūri) no atsūtītā `tree.obj` ar `Textures.zip`. Oriģināls ir plakans (ap 1,1 m dziļš), tāpēc `tests/alder_model.py` pieliek otru kopiju, pagrieztu par 97° ap stumbru, un vienkāršo stumbru un zaru plāksnes. To saņem katrs trešais lapu koks, kas zemāks par 17 m (`site.gd`: `ALDER_LIMIT`), līdz 110 m attālumam.
- Egļu melnie trijstūri (0.74 piezīme) izlaboti: zariņu plāksnes ņēma atlanta laukumu līdz pašām malām, kur stūros iesniedzas blakus zariņu necaurspīdīgie laukumi (`scripts/art.gd`: `tree_mesh()`, UV laukums sašaurināts).
- Nav izmantots `Model-tree-mingtu.obj/.max/.3ds`: 418 634 skaldnes, bez materiāliem un tekstūrām.
- Skaitļi (50 m, 0,55, 17 m, katrs trešais, vienkāršošanas daļas) ir mana izvēle.
- Pārbaudes: Kliģenes posms 93, kopā 855.

## 0.74 — mežs pēc dziļuma, jaunaudzes, vairāk krūmu

**Kas tas ir un kas nav.** Redzēju četrus nekustīgus kadrus. Sūnas ir tikai zemes krāsa (gaišāks zaļums), nevis atsevišķs segums. Ātrums uz Windows nav mērīts; apvidus ielāde šeit kļuva ap divām reizēm ilgāka. Kur 1949. gadā bija jaunaudzes, nav zināms — vietas ir spēles iecere.

- Katrai meža šūnai izmērīts attālums līdz meža malai (`scripts/site.gd`: `measure_forest()`, `depth_in_forest()`, `EDGE_BELT` 25 m, `DEEP_FOREST` 60 m). Pēc tā izvēlas sugas (`build_forest()`): malā 55 % lapu koku un daudz egļu, vidū 18 %, dziļāk par 60 m — priežu sils (3 % lapu koku, 4 % egļu). Līdz šim lapu koks bija katrs sestais visur.
- Sūnas sila dziļumā: zemes maskas A kanāls mežā (`site.gd`: `bake_mask()`; `scripts/terrain_site.gdshader`).
- Jaunaudzes (`site.gd`: `young_stand()`, `build_young()`): laukumi mežā un aizaugošās ganībās ar bieziem 3–8 m kociņiem — priedītes, eglītes, lapu kociņi; ap 4300 kociņu. Lielo koku tur gandrīz nav. Kociņiem nav sadursmes ķermeņa (cauri var iziet); jaunaudzē stāvošu sargs pamana no uz pusi mazāka attāluma (`scripts/guard.gd`: `can_see_player()`).
- Krūmi (`site.gd`: `build_brush()`, `BRUSH_TRIES`): ap 4100 līdzšinējo ap 1100 vietā — biezi meža malā, jaunaudzēs, gar grāvjiem un lauku robežām, upes krastos, pa retam pie mājām un silā.
- Krūmu un jauno lapu koku modeļi: Shapespark „Low-Poly Exterior Plants” (CC0) no atsūtītā `shapespark-low-poly-plants-kit.blend` — `assets/models/trees/bush-01/03/04/05.res`, `tree-01-4/02-4/03-4.res` (54–555 trijstūri). Pārvērsti ar Blender Python moduli uz GLB un ar `tests/import_tree.gd` uz `.res`.
- Skaitļi (joslu platumi, sugu daļas, mēģinājumu skaits) ir mana izvēle.
- Pārbaudes: Kliģenes posms 93, kopā 855.

## 0.73 — pretinieks uz kartes, pavēle bez NATO pieminēšanas, uzdevumi nenoteiksmē

**Kas tas ir un kas nav.** Shēmu zīmētājs no agrākiem darbiem nav saglabāts, tāpēc sarkanie rombi ir uzlikti virsū gatavajiem attēliem. Pārējo deviņu misiju shēmās pretinieka apzīmējumi nav pārbaudīti. Pavēli ekrānā pēc šīm izmaiņām neesmu skatījis.

- Abās Kliģenes manevru shēmās un visās piecās soļu kartēs: sarkans rombs pie ciema padomes (čekists) un pie veikala (iznīcinātājs); raustīts sarkans rombs ar raustītu bultu uz ceļa no Zaubes puses — palīgspēki ar mašīnu, pieņēmums (`tests/scheme_enemy.py`; attēli `assets/history/schemes/kligene*.jpg`, `assets/history/steps/kligene-*.jpg`).
- Vārds „NATO” izņemts no visiem pavēļu tekstiem, karšu parakstiem un piezīmēm visās misijās (`assets/history/missions.json`): apzīmējumu skaidrojums sākas ar „Apzīmējumi:”, paraksts ir „Manevru shēma.”.
- 2. punkts „Uzdevums” ir nenoteiksmē: „Ieņemt Kliģenes ciema padomi un veikalu, paņemt dokumentus un preces, noraut sarkano karogu un mastā uzvilkt Latvijas karogu, pēc tam atiet pāri Līčupei mežā.” Tāpat grupu uzdevumi (novērot, dot zīmi, segt, turēt zem uguns, ieņemt, iznest, noraut) un soļu apraksti. Demo misijai: „Saņemt dokumentus … nogādāt …”.
- Pārbaudes: Kliģenes posms 92, kopā 854.

## 0.72 — pilns vienības sastāvs kaujinieka izvēlē

- Kaujinieka izvēles logā ir trīs slejas — Novērotājs, Ceļu nosegšana, Trieciengrupa — katra ar grupas uzdevumu un visiem dalībniekiem: iesauka, loma (vienības komandieris, grupas vecākais, kaujinieks) un visi ieroči (`scripts/mission_browser.gd`: `open_roles()`). Komandieris un grupu vecākie ir redzami, bet pelēki un nav izvēlami; izvēlamie atzīmēti ar ▶.
- Dati: `assets/history/missions.json`, lauks `roster`.
- Pārbaudes: kopā 854 manā vidē. Uz šī datora palaists tikai Kliģenes posms; izvēles loga pārbaude (`tests/scenario_checks.gd`) ir pilnajā komplektā, kas šeit vienā izsaukumā neietilpst.

## 0.71 — augstākā komandiera iecere pavēlē

- Kliģenes pavēles 1.c punkta „Savējie spēki” sākumā: „Viens līmenis augstāk — novada komandiera iecere: ar traucējošām darbībām vājināt padomju varu šajā apvidū.” (`assets/history/missions.json`, lauks `order`). H pielikumā pierakstīts, ka tā ir spēles iecere.
- Demo misijas pavēlē tādas rindas nav.
- Pārbaudes: Kliģenes posms 92, kopā 854.

## 0.70 — pavēle NATO formātā ar kartēm

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus 1280 × 720 logā. Pavēļu saturs ir spēles iecere. Signāli un parole (5.b) spēlē nav izspēlēti. Demo misijas shēma ir zīmēta no spēles apvidus datiem, nevis vēsturiska karte.

- Pēc kaujinieka izvēles rāda pilnu pavēli pēc STANAG 2014 parauga: 1. Situācija (darbības rajons ar manevru shēmām uz divām vēsturiskām kartēm un apzīmējumu skaidrojumu, laikapstākļi un gaisma, pretinieks, savējie spēki, pievienotie un atdalītie, civiliedzīvotāji), 2. Uzdevums, 3. Izpilde (iecere, darbības gaita pa soļiem ar karti katram solim, uzdevumi apakšvienībām, koordinējošie norādījumi), 4. Nodrošinājums, 5. Vadība un sakari (`scripts/mission_browser.gd`: `brief_blocks()`, `open_brief()`, `add_order_block()`). Kartes ar klikšķi atveras lielākas.
- Pavēles bloki ir `assets/history/missions.json` laukā `order` no „1. SITUĀCIJA” līdz „PIELIKUMI”. Kliģenei tie salaboti pēc tagadējās spēles: pretinieks (iznīcinātājs pie veikala, čekists pie ciema padomes, mašīna ar čekistiem no Zaubes puses), ieroči pēc saraksta (StG 44, nevis PPŠ), karogs uzdevumā, laikapstākļi bez atsaucēm.
- Pavēlē ir rinda „TU — …” ar izvēlētā kaujinieka grupu un ieroci, un sākuma laiks pēc izvēlētā diennakts brīža.
- Demo misijai „Slepenais kurjers” ir tāda pati piecu punktu pavēle ar manevra shēmu `assets/history/schemes/demo.jpg` (`tests/demo_scheme.py`).
- Misijas lapā spēlējamai misijai paliek vēsture („Vēsturiskā izziņa”) un „Norādes spēlētājam”.
- Pārbaudes: Kliģenes posms 92, kopā 854.

## 0.69 — pavēle pēc NATO parauga (arī demo misijai), lapu koka modelis

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus. Pavēļu teksts ir spēles iecere. Lapu koka modeļa avots un licence nav zināmi (fails atsūtīts sarunā). Kā 4000 šādu koku ietekmē ātrumu uz Windows, nav mērīts.

- Pavēle pirms misijas ir piecos punktos: 1. Situācija (pretinieks, savējie spēki, civiliedzīvotāji), 2. Uzdevums, 3. Izpilde (iecere, uzdevumi, koordinējošie norādījumi), 4. Nodrošinājums, 5. Vadība un sakari (`scripts/mission_browser.gd`: `brief_lines()`, `open_brief()`). Īsi, bez atsaucēm. Teksts: `assets/history/missions.json`, lauks `brief`.
- Demo misijai „Slepenais kurjers” tagad arī ir pavēle: poga „Sākt demo misiju” vispirms atver pavēli, misiju sāk tās poga „Sākt misiju” (`mission_browser.gd`: `launch_selected()`).
- Lapu koki mežā, lauku malās un pie mājām līdz 110 m attālumam ir modelis ar zariem un lapām (`assets/models/trees/leafy.res`, no atsūtītā „Tree.fbx”, pārvērsts ar `tests/import_tree.gd`); tālāk — līdzšinējais vienkāršais vainags (`scripts/site.gd`: `LEAFY_NEAR`, `LEAFY_HEIGHT`, `build_trees()`; `scripts/landscape.gd`: `add_multimeshes()` ar parametru `begin`).
- Pārbaudes: Kliģenes posms 92, kopā 854. `tests/mission_order.gd` (atsevišķs skripts) šeit nav palaists — bez ekrāna tas neizpildās.

## 0.68 — vēsture atsevišķi no pavēles, īsa pavēle pirms kaujas, ielādes ekrāns

**Kas tas ir un kas nav.** Redzēju nekustīgus kadrus no izvēlnes 1280 × 720 logā. Īsās pavēles teksts ir spēles iecere — vēsturiska pavēle nav zināma.

- Ielādes ekrāns rāda to misiju, ko ielādē: nosaukumu, datumu, tās foto un foto parakstu (`scripts/boot.gd`: `show_loading()`). Līdz šim vienmēr bija „Slepenais kurjers / demo”.
- Misijas lapā (`scripts/mission_browser.gd`: `select()`, `history_start()`) spēlējamai misijai ir tikai vēsture: kopsavilkums, shēmas un „Vēsturiskā izziņa” (agrākie pavēles pielikumi A–H). Garā pavēle ar atsaucēm tur vairs netiek rādīta. Pārējām misijām vēsture ir pirmā, pilnā pavēle — zem tās.
- Pēc kaujinieka izvēles atveras īsa pavēle (`mission_browser.gd`: `open_brief()`, `brief_lines()`): pretinieks, uzdevums, grupas, tavs uzdevums, noteikumi. Bez atsaucēm. Misija sākas tikai ar pogu „Sākt misiju”. Teksts ir `assets/history/missions.json` laukā `brief` un `roster`.
- Padošanās Kliģenes misijā vairs nerāda „Kurjers padevās” (`scripts/squad.gd`: `surrender()`; `scripts/scenario.gd`: `result_body()`).
- Pārbaudes: Kliģenes posms 92, kopā 854.

## 0.67 — čekisti nav dvīņi

**Kas tas ir un kas nav.** Redzēju divus nekustīgus kadrus: augums un miesasbūve atšķiras skaidri, sejas — maz (pārbīdes 6–12 mm). Sejas āda visiem ir no viena foto, mainīta tikai matu krāsa, un matus zem cepures gandrīz neredz. Kā izskatījās īstie, nav zināms.

- Katram čekistam savs augums (0,93–1,06 no modeļa), miesasbūve (0,90–1,12), sejas forma un ādas tonis (`scripts/wardrobe.gd`: `GUARD_LOOKS`, `vary_guard()`; izsauc `scripts/game.gd`: `add_guard()`). Darbojas abās misijās. Iznīcinātājs nav mainīts — viņš ir viens.
- Sejas formas: seši MakeHuman (CC0) vaibstu komplekti, pārnesti uz čekista galvas tīklu (`tests/heads.py` ar parametru `cekists`; `assets/models/heads/cekists/`). Mainīti tikai deguns, zods, vaigi, mute, ausis, lai formas cepure paliktu vietā.
- Matu krāsa: tumši (sākotnējā), brūni, tumši blondi (`tests/guard_skins.py` → `assets/textures/characters46/cek-brown.png`, `cek-blond.png`). Ūsu un bārdu nav nevienam.
- Reizinātāji ir mana izvēle.
- Modeļa pārbaudes (`tests/model_checks.gd`, `tests/quality_checks.gd`) čekistam tagad mēra nemainītu paraugu, jo tās pārbauda pašu modeli.
- Pārbaudes: Kliģenes posms 91, kopā 854.

## 0.66 — nosedzēji uz pozīciju iet stāvus

- Kļūda: rīkojums „pozīcijā tupēt” tika piemērots jau no pirmā soļa, tāpēc ceļu nosegšanas grupa un novērotājs visu ceļu gāja tupus un ar 0,55 no ātruma. Tagad iet stāvus pilnā ātrumā un notupstas pēdējos 6 m pirms vietas (`scripts/ally.gd`: `go()`, `crouch_goal`, `CROUCH_NEAR`, `_physics_process()`). 6 m ir mana izvēle.
- Saglabājumā glabājas rīkojums, nevis mirkļa stāvoklis (`scripts/scenario.gd`: `save_data()`).
- Pārbaudes: Kliģenes posms 90, kopā 853. Kustībā neesmu redzējis.

## 0.65 — garā zāle, čekisti mašīnā, sēdēšana pie stūres

**Kas tas ir un kas nav.** Kustībā neesmu redzējis, tikai nekustīgus kadrus. Izlēkšana nav animēta: čekisti vienā mirklī ir blakus mašīnai. Vai viņi aiz mašīnas tiešām tup, kadrā neredzēju — pārbaudē ir tikai stāvoklis.

- Nepļautas pļavas ar zāli 1,35–1,65 m: ap piekto daļu lauku gabalu, kas nav labība vai rugaine (`scripts/site.gd`: `field_roll()`, `tall_meadow()`, `TALL_GRASS`, `grass_height()`, `build_grass()`). Tupot vai guļot tādā zālē sargs pamana no uz pusi mazāka attāluma (tas jau bija, `guard.gd`).
- Palīgspēku mašīnā čekisti sēž savās vietās un ir redzami: vadītājs ar rokām uz stūres, ložmetējnieks blakus, divi aizmugurē (`scripts/scenario.gd`: `seat_riders()`, `RIDE_SEATS`; `scripts/vehicle.gd`: `SEATS`, `seat_point()`, `wheel_point()`; `scripts/guard.gd`: `riding`). Pa viņiem var šaut.
- Ja trāpa mašīnai vai kādam braucējam, mašīna apstājas, visi izlec pusē, kas ir prom no šāvēja, 6 s tup un šauj no mašīnas aizsega, tad tuvojas pārskrējieniem pa pāriem (`scenario.gd`: `drive_jeep()`, `dismount()`, `riders_health()`, `BEHIND_CAR`; `guard.gd`: `kneel_left`). Tāpat rīkojas, ieraugot partizānus 90 m attālumā.
- Sēdus poza: augšstilbi uz priekšu, apakšstilbi lejup, vadītājam plaukstas uz stūres (`scripts/art.gd`: `sit()`). Spēlētājs pie stūres sēž tāpat (`scripts/player.gd`, mašīnas zars `_physics_process()`); to redz trešās personas skatā.
- Labots: 0.63 atmiņas labojums (`residents.gd`: iedzīvotāja tēlu izveido tikai, kad tas iznāk) datorā nebija nonācis — failu nosūtīšana otrreiz no tās pašas vietas ierakstīja veco saturu. Tagad ir, un pēc nosūtīšanas salīdzinu kontrolsummas.
- Skaitlis 6 s un pļavu daļa ir mana izvēle.
- Pārbaudes: Kliģenes posms 89, kopā 852.

## 0.64 — dārza augu un augļu koku modeļi

**Kas tas ir un kas nav.** Redzēju tikai nekustīgus kadrus. Pakā nav kāpostu, sīpolu, kartupeļu, bumbieres un plūmes, tāpēc tiem ņemti tuvākie pakas modeļi (sk. zemāk). Modeļi ir vienkāršoti („low poly”), vienkrāsainām virsmām.

- Modeļi no Quaternius „Nature Crops Pack” (CC0, https://opengameart.org/content/lowpoly-crops-pack ), pārvērsti ar `tests/import_garden.gd` uz `assets/models/garden/*.res`.
- Dobēs (`scripts/site.gd`: `CROPS`, `build_plots()`): bietes (`beet_4`), burkāni (`carrot_4`), ķirbji (`pumpkin_4`), kāpostu vietā pakas salātu galviņa (`lettuce_4`), sīpolloku vietā pakas zāles kušķis (`grass_3`). Dārza malā ogu krūmi (`bushberries_4`).
- Kartupeļu laksti: pakas jaunais tomāta stāds (`tomato_2`), paplatināts.
- Augļu koki (`site.gd`: `FRUIT_TREES`, `build_houses()`): ābele ir pakas ābele (`apple_4`); bumbiere un plūme ir tas pats modelis ar citu mērogu un augļu krāsu.
- Iepriekšējie vainagi no lapu plāksnēm un lodīšu augļi augļu kokiem vairs netiek lietoti.
- Pārbaudes: Kliģenes posms 87, kopā 850.

## 0.63 — dārzi, kartupeļu lauki, karogs pie ciema padomes, māju iedzīvotāji

**Kas tas ir un kas nav.** Kustībā neesmu redzējis, tikai nekustīgus kadrus. Mājām joprojām nav iekštelpu: „ieiet mājā” ir darbības taustiņš pie durvīm un teksts. Sauciens „Par brīvu Latviju!” ir uzraksts virs galvas un ziņa ekrānā, balss ieraksta nav. Karodziņš ir pie rokas, bet roka nav pacelta. Veikala ēka nav mainīta — arhīvu foto neizdevās apskatīt.

- Sakņu dārzs pie katras dzīvojamās mājas, kur ir brīva vieta (17 dārzi): četras dobes ar kāpostiem, bietēm, sīpoliem un dillēm, ķirbjiem, malā ogu krūmi (`scripts/site.gd`: `plan_plots()`, `plot_free()`, `plot_at()`, `build_plots()`).
- Trīs kartupeļu lauki 32 × 44 m ar vagām pie viensētām (`site.gd`: `POTATO_FIELDS`, `POTATO_HALF`). Vietas ir spēles iecere.
- Augļu dārzs aiz mājas: četras ābeles, bumbiere, divas plūmes, ar augļiem (`site.gd`: `FRUIT_TREES`, `build_yard()`, `build_houses()`). Izlabots: ābeļu vainagi līdz šim bija vairākas reizes par lielu un pārāk augstu.
- Karoga masts pie ciema padomes (`site.gd`: `build_flag()`, `set_flag()`, `flag_material()`). Sarkano karogu norauj un Latvijas karogu uzvelk spēlētājs ar darbības taustiņu pie masta vai trieciengrupa, 8 s būdama pie ciema padomes (`scripts/scenario.gd`: `raise_flag()`, `interact()`, `FLAG_TIME`). Bez tā atiešana nesākas. Sarkanais karogs ir vienkrāsains (vienkāršots). Karogs ir spēles iecere, avotos par to ziņu nav.
- Māju iedzīvotāji, pa vienam katrā dzīvojamā mājā (`scripts/residents.gd`): kamēr 120 m robežās ir dzīvs pretinieks, ir paslēpušies; pie durvīm darbības taustiņš „Ieiet mājā” pasaka, ka mājinieki slēpjas. Kad pretinieka vairs nav (`scenario.gd`: `threat_gone()`), iznāk pie durvīm, sveic un tam, kas pienāk 3 m attālumā, iedod ēdienu (+25 veselība, vienreiz katrā mājā; atskaitē „Mājinieki pacienāja”). Atiešanas laikā stāv ar sarkanbaltsarkanu karodziņu un uzrakstu „Par brīvu Latviju!”.
- Par iešautu vai sabrauktu mājas iedzīvotāju ir tādi paši soda punkti kā par ciema iedzīvotāju.
- Pie ciema padomes dokumentu paņemšanas ar darbības taustiņu vairs nerāda demo misijas tekstu par bunkuru (`scripts/game.gd`: `interact()`).
- Skaitļi 120 m, 3 m, +25, 8 s, lauku skaits un izmēri ir mana izvēle.
- Iedzīvotāja tēlu izveido tikai tad, kad viņam jāiznāk un spēlētājs ir tuvāk par 150 m (`residents.gd`: `spawn()`, `SHOW_RANGE`), lai nelieki netērētu atmiņu.
- Pārbaudes: Kliģenes posms 87, kopā 850. Uz šī datora Linux vidē pilnais komplekts vairs neietilpst vienā 180 s izsaukumā: pabeigti 833 no 850 bez kļūdām (`parbaudes/0.63-tests-pilnais-nepabeigts-datora-linux.log`), Kliģenes posms atsevišķi 87/87 (`parbaudes/0.63-tests-kligene-datora-linux.log`).

## 0.62 — mašīnu var piekraut pie veikala un aizvest uz savākšanās vietu

**Kas tas ir un kas nav.** Kustībā neesmu redzējis; redzēju vienu nekustīgu kadru ar kravu mašīnā. Krāmēšana nav redzama darbība: jāstāv pie veikala, un pēc 20 s krava parādās mašīnā. Biedri mašīnā nebrauc.

- Sagrābta mašīna (palīgspēku „Willys” pēc tam, kad čekisti izkāpuši) stāv ne tālāk par 12 m no veikala durvīm, un spēlētājs ir turpat: pēc 20 s tā ir piekrauta (`scripts/scenario.gd`: `loading()`, `load_car()`, `LOAD_TIME`, `LOAD_REACH`). Tas ieskaitās arī kā preču paņemšana.
- Krava kravas vietā — divas kastes un trīs maisi (`scripts/vehicle.gd`: `load_cargo()`, `loaded`).
- Ja misijas beigās piekrautā mašīna ir vesela, nav iestrēgusi un ir ne tālāk par 20 m no savākšanās vietas, atskaitē ir rinda „Bonusa punkti: +100” (`scenario.gd`: `cargo_at_rally()`, `CARGO_BONUS`, `DELIVER_REACH`, `report()`).
- Uzdevuma teksts un norāde mainās: „Aizved mašīnu ar precēm uz savākšanās vietu pie brasla” (`scenario.gd`: `objective()`).
- Saglabājumā tiek glabāts, vai mašīna ir piekrauta un vai iestrēgusi (`scenario.gd`: `jeep_data()`, `restore()`, `valid_data()`).
- Skaitļi 20 s, 12 m, 20 m un 100 punkti ir mana izvēle.
- Pārbaudes: Kliģenes posms 84, kopā 847.

## 0.61 — dzīvnieku modeļi, īstas skaņas, mašīna notriec un iestrēgst

**Kas tas ir un kas nav.** Skaņas neesmu dzirdējis — izgriezu pēc skaļuma līknes. Kustībā neko neesmu redzējis; modeļus redzēju nekustīgos kadros.

- **Mašīnas krāsojums** — `project/tests/import_models.gd`, ieraksts `willys`, atslēga `albedo`: virsbūves tekstūrā baltā zvaigzne uz pārsega, četras mazās zvaigznes, „U.S.A.” un numuri aizkrāsoti ar apkārtējo krāsu. Sarkanās zvaigznes uz sāniem palika.
- **Skaņas** (visas no Wikimedia Commons; avoti un licences — `ASSETU-LICENCES.md`): `engine.wav` — īsta „Willys” tukšgaita (3 s cilpa no ieraksta 45. sekundes); `moo.wav`, `moo2.wav` — divi garāki govju māvieni (2,4 un 2,2 s); `neigh.wav` — zirga zviedziens; `geese.wav` — meža zosu klaigas (mājas zosu ieraksta ar derīgu licenci neatradu). `project/scripts/animal.gd`: zirgi zviedz, zosis klaigā.
- **Dzīvnieku modeļi** no atsūtītajiem (`import_models.gd`): brūnā govs (iRahulRajput) un raibā govs (kenchoo) — divas no trim govīm brūnas; gailis (Galaxy Abundant); vista (landout). Jauns veids „hen”: 3–5 vistas katras dzīvojamās mājas pagalmā, soda punkti 5. Vienkāršoti: brūnā govs 16 tūkst. trijstūru, raibā 7 tūkst., gailis 2,7 tūkst. Pārējie atsūtītie (Asheraf govs, grodan vista un gailis, Galaxy Abundant vista) nav izmantoti. Dzīvnieki vairs netiek nolikti ēku iekšpusē (`project/scripts/site.gd`, `in_building()`).
- **Mašīna** — `project/scripts/vehicle.gd`: `ram()` — braucot vismaz 3 m/s, notriec to, kas ir tieši priekšā: pretinieku, dzīvnieku (soda punkti), arī savējo (misija izgāzta) vai ciema iedzīvotāju; ūdenī dziļāk par 0,35 m mašīna iestrēgst un vairs neizbrauc (`stuck`).
- **Pretinieks** — `project/scripts/scenario.gd`: iznīcinātājs ar šauteni pie veikala (`SHOP_GUARD`), čekists ar PPŠ pie ciema padomes (`SENTRY`), palīgspēki — četri čekisti, trim PPŠ, vienam DP-27 (`RESERVE`, `GUNNER`). Kopā seši.
- **Pārbaudes** — `project/tests/site_checks.gd` pielāgotas; kopā 846.

## 0.60 — mašīna, čekisti ar DP-27, zosis un zirgi

**Kas tas ir un kas nav.** Braukšanu, uguni un skaņu kustībā neesmu redzējis vai dzirdējis — pārbaudīti stāvokļi un nekustīgi kadri. Motora skaņa ir sintezēta, nevis ierakstīta.

- **Mašīna** — jauns `project/scripts/vehicle.gd`. Sarkana zvaigzne uz abiem sāniem (`star_mesh()`); modeļa baltā zvaigzne un uzraksts „U.S.A.” palika. Motora skaņa `project/assets/audio/engine.wav` (sintezēta 1 s cilpa; tonis aug ar ātrumu). Izturība 260 (`HEALTH`): ap pieciem šautenes šāvieniem vai viena granāta blakus (`project/scripts/throwables.gd`, `explode()`); tad aizdegas, pēc 5 s sprāgst (`FUSE`) un deg 90 s. Ja to iznīcina, kamēr palīgspēki vēl brauc, izdzīvojušie izlec ievainoti (`scenario.gd`, `jeep_lost()`).
- **Braukšana** — pie veselas, apstājušās mašīnas darbības taustiņš: „Sēsties pie stūres” (`project/scripts/game.gd`, `interact()`; `project/scripts/player.gd`, `enter_vehicle()`). Kustības taustiņi — gāze un stūre; pa ceļu līdz 12 m/s, pa lauku 6 m/s, atpakaļgaitā 3,5 m/s. Mašīna neiebrauc ēkās, kokos, dziļā ūdenī un ārā no laukuma (`vehicle.gd`, `passable()`). Pie stūres nešauj. Biedri līdzi nebrauc; pretinieku nevar sabraukt.
- **Pretinieks** — `scenario.gd`: ciemā viens bruņots — iznīcinātāju bataljona kaujinieks ar šauteni pie veikala (`SHOP_GUARD`); sargs pie ciema padomes izņemts. Palīgspēki ir četri čekisti (`RESERVE`), vienam rokas ložmetējs DP-27 (`GUNNER`, `arm()`): kārtas pa sešiem, bojājums 14 (`project/scripts/guard.gd`). Kopā pieci pretinieki (bija seši). Modelis `project/assets/models/dp27.scn` no atsūtītā (TheDevilsEye, CC BY 4.0).
- **Zosis un zirgi** — `project/assets/models/goose.scn`, `horse.scn` no „Ultimate Animal Pack” (WildMesh 3D, CC BY-NC 4.0 — tikai nekomerciāli). `project/scripts/site.gd`, `build_fields()`: zosu bars pie katras klēts, darba zirgs pie šķūņa (līdz četriem). Nošaujami: zoss 5, zirgs 40 soda punkti. Balss tiem nav. Suņu būdas tagad tikai pie dzīvojamām mājām.
- **Pārbaudes** — `project/tests/site_checks.gd`: viena jauna, četras pielāgotas; kopā 846.

## 0.59 — bēniņi un pagrabs, „Willys”, viensētas

**Kas tas ir un kas nav.** Ēkām joprojām nav iekštelpu: „bēniņi” un „pagrabs” ir šaušanas vietas, kurās nonāk ar darbības taustiņu, nevis telpas, pa kurām staigā. Kustībā un ar skaņu neko neesmu redzējis vai dzirdējis; redzēju nekustīgus kadrus.

- **Šaušanas vietas ēkās** — `project/scripts/site.gd`, `build_house()` un `add_post()`: katrā zelminī tumša atvere un vieta bēniņos, dzīvojamām mājām arī pagraba logs pamatā (saraksts `posts`). Pie ēkas gala vai loga parādās uzraksts ar darbības taustiņu; `project/scripts/player.gd`, `enter_post()`/`leave_post()`: spēlētājs tur nekustas, skatās ±65° no atveres ass, pagrabā guļ. `project/scripts/combat.gd`, `hurt()`: siena aiztur 60 % bojājuma (`POST_COVER`). Biedri: `project/scripts/ally.gd`, `take_post()`; `project/scripts/scenario.gd`, `ambush_spots()` slēpnim vispirms izvēlas bēniņus ar skatu uz ceļu.
- **„Willys”** — `project/assets/models/willys.scn` no atsūtītā modeļa (Ranger_08, CC BY 4.0), vienkāršots no 297 līdz 36 tūkst. trijstūru (`project/tests/import_models.gd`, `simplified()`). `scenario.gd`, `send_reinforcements()`, `drive_jeep()`, `dismount()`: džips brauc pa Zaubes ceļu ar 9 m/s no vietas aiz kartes; četri vīri izkāpj, kad 90 m attālumā ierauga pretinieku vai 60 m pirms ciema padomes, un tālāk rīkojas kā līdz šim (pāri „pirmie–otrie”). Apstājies džips ir šķērslis un aizsegs. Avotos nav, ar ko palīgspēki ieradās — tā ir spēles iecere. Uz modeļa ir ASV armijas zvaigzne un uzraksts; motora skaņas nav; džipu nevar sašaut.
- **Viensētas** — `project/tests/kligene_vesture.py`, `buildings()`: katrai kartes sētai tagad četras ēkas ap pagalmu — dzīvojamā māja, tai pretī kūts, sānos klēts un šķūnis (kopā 33 ēkas; bija 23). `site.gd`, `build_house()`: klētij lievenis ar stabiem, šķūnim augstas sienas un plati vārti, kūtij mazi lodziņi; kūtīm, klētīm un pusei māju salmu jumts, pārējām lubiņu. Izkārtojums ņemts no tavām fotogrāfijām un Brīvdabas muzeja sētas attēla; kartē ir tikai sētas vieta.
- **Ložmetējs uz pleca spēlētājam** — `combat.gd`, `shouldered()`: pēc 3 s iešanas MG 34 ir uz pleca (skatā no acīm nav redzams); lai šautu vai tēmētu, vispirms 0,7 s tas jānoņem.
- **Dzīvnieku komplekts** — atsūtītajā „Ultimate Animal Pack” (WildMesh 3D, CC BY-NC 4.0) ir ap 20 savvaļas dzīvnieku; govju un vistu tajā nav, tāpēc tie nav mainīti. No tā derētu zoss un zirgs — nav ielikti.
- **Pārbaudes** — `project/tests/site_checks.gd`: trīs jaunas, trīs pielāgotas; kopā 845.

## 0.58 — suņi, ložmetēja stobrs, izvēlnes

**Nav izdarīts no pēdējām ziņām:** reālistiskāki govju un vistu modeļi (bez pieteikšanās tādus neatradu), bēniņi un pagrabs kā šaušanas vietas (ēkas joprojām nav ieejamas), palīgspēki ar „Willys”, viensētas izkārtojums pēc atsūtītajām fotogrāfijām.

- **Suņi** — `project/scripts/animal.gd`, `dog_life()`: trīs dabas pēc kārtas (`MOODS`) — „kennel”: ieraudzījis svešu 55 m attālumā, ieskrien būdā (tad nav redzams un nav nošaujams); „runner”: skraida pa pagalmu 6 m lokā; „biter”: uzbrūk, ja pienāk mājai tuvāk par 28 m, un kož spēlētājam (10 punkti ik 1,2 s). Biedriem suns nekož. Rej visi (`scenario.gd`, `farm_dogs()`).
- **MG 34 stobrs** — `project/scripts/combat.gd`: `heat` aug par 1/150 uz šāvienu un pilnībā atdziest 45 s; virs 0,7 izkliede aug līdz 4° arī guļus un ložmetējs var ieķerties (`jammed`) — tad jāpārlādē. Skaitļi ir manis izvēlēti. Sakaršana netiek saglabāta (ielādējot stobrs ir auksts).
- **Trase** — `combat.gd`, `fire()`: skatā no acīm trase sākas no redzamā ieroča stobra arī netēmējot (iepriekš — no neredzamā ķermeņa modeļa ieroča).
- **Ložmetējs uz pleca** — `project/scripts/ally.gd`, `SHOULDER`: biedrs ar MG 34 pēc 3 s iešanas uzliek to uz labā pleca; apstājoties vai tēmējot — atkal rokās. Spēlētājam tas nav uztaisīts.
- **Slēpnis pie mājām** — `scenario.gd`, `ambush_spots()`: par slēpņa vietu der arī ēkas stūris, no kura ceļš redzams (25–90 m no ceļa); tām ir priekšroka.
- **Nosaukumi** — `project/scripts/game.gd`: Kliģenes misijā loga virsraksts, izvēlnes virsraksts un apraksts vairs nemin „Slepeno kurjeru” un demo misiju.
- **Beigu izvēlne** — `game.gd`, `fit_menu()`: atskaite ir ritināmā laukā ar rindu pārnesi, izvēlne nekad nav augstāka par ekrānu (1280 × 720 kadrā pārbaudīts: 666 × 704).
- **Pārbaudes** — `project/tests/site_checks.gd`: trīs jaunas; kopā 842.

## 0.57 — ložmetējs tikai no divkājas

- **Spēlētājs ar MG 34** — `project/scripts/combat.gd`, `aim_spread()` un `fire()`: stāvus katra lode novirzās līdz 6°, no ceļa līdz 4° (30 m attālumā tas ir ap ±3 m un ±2 m); guļus novirzes nav. `project/scripts/player.gd`: tēmējot stāvus vai no ceļa, tēmēkļa šūpošanās ir 6 reizes lielāka. Pirmajā šāvienā stāvus parādās brīdinājums. Skaitļi 6° un 4° ir manis izvēlēti.
- **Pistole** — `project/scripts/scenario.gd`, `equip()`: ložmetējniekam („Asaris”) otrs ierocis ir pistole, 8 + 8 patronas; `project/assets/history/missions.json` sarakstā un pavēles tekstā tas ierakstīts.
- **Biedrs ar MG 34** — `project/scripts/ally.gd`: apstājies vai ieraudzījis pretinieku, apguļas; ar ložmetēju šauj tikai pēc 1,2 s guļus (`MG_SETUP`). Līdz tam pretinieku tuvāk par 25 m atvaira ar pistoli (`PISTOL`), tālāku — nešauj. Rokās viņam arī tad redzams ložmetējs: pistoles modeli biedram neieliku.
- **Pārbaudes** — `project/tests/site_checks.gd`: divas jaunas; kopā 839. Kustībā neesmu redzējis.

## 0.56 — pārskrējieni pa pāriem

- `project/scripts/scenario.gd`, `guard_tactics()`: pēc saskares pretinieks virzās pa pāriem „pirmie–otrie” — ik 5 s no katra pāra viens pārskrien tuvāk, otrs sedz ar uguni, nākamajā reizē mainās (0.55 skrēja viens no visa vada). Kas palicis bez pāra, pārskrien katru otro reizi. Tuvāk par 26 m vairs nepārskrien.
- `project/tests/site_checks.gd`: pārbaude pielāgota (divi skrien, divi sedz, tad mainās); kopā 837.
- Kustībā neesmu redzējis — pārbaudīti tikai stāvokļi.

## 0.55 — Kliģene: īsts reljefs, palīgspēku taktika, dzīvnieki un soda punkti

**Kas tas ir un kas nav.** Uzvedība pārbaudīta ar automātiskām pārbaudēm (stāvokļi, skaitītāji), nevis nospēlējot kauju: kā pārskrējieni un slēpnis izskatās kustībā, neesmu redzējis. Skaņas neesmu dzirdējis. Uz Windows spēle nav palaista.

- **Reljefs** — `project/assets/history/plans/kligene_reljefs.json` tagad ir no LĢIA digitālā reljefa modeļa (lāzerskenēšana, zemes virsma bez kokiem, 20 m režģis, atvērtie dati CC BY 4.0, https://www.lgia.gov.lv/lv/Digit%C4%81lais%20reljefa%20modelis), pārrēķināts 10 m režģī. Izgriezums — `kligene_dtm20.txt`; pārrēķins — `project/tests/kligene_vesture.py`, `relief()`. Salīdzinājums ar PSRS karti: kartes atzīme 180,5 m, modelī tajā vietā augstākais punkts 180,2 m; horizontāļu formas sakrīt (kalns dienvidrietumos, paugurs gar ceļu uz dienvidiem no ciema, Līčupes un dzirnavu strauta ielejas). EU-DEM vairs netiek lietots (`kligene_eudem.json` datorā palika, to var izdzēst).
- **Skats** — Street View divās vietās (ciema krustojums un ceļš 200 m uz ziemeļiem; uz dienvidu ceļa panorāmu nav): skatu visur pēc 200–400 m noslēdz koku rindas, sētu koki un meža siena. `project/scripts/site.gd`, `wooded()` un jaunā `field_edge()`: koki ap sētām, gar grāvjiem un lauku robežām, vairāk puduru; `build_backdrop()`: koku josla visapkārt aiz laukuma malas. Koku skaits 7125 → 9579 (ja spēle kļūst lēna, tas ir pirmais, ko samazināt).
- **Snaiperšautene** — `project/assets/models/kar98s.scn`: atsūtītais „Kar 98k” ar optiku (Kérian Fiter, CC BY 4.0). `project/tests/import_models.gd`: ieraksts `kar98s` un `trimmed()` (nogriež virs šautenes peldošo aptveres maketu). Manis būvētā optika (`add_scope()`) izņemta. Optika modelī ir mūsdienīga izskata, nevis kara laika.
- **StG 44 skaņa** — `project/assets/audio/stg44.wav`: viens šāviens (0,5 s) no atsūtītā video 1,29. sekundes. Video autors un licence man nav zināmi — savai lietošanai der, izplatīt spēli ar šo skaņu bez noskaidrošanas nevajadzētu.
- **Palīgspēki** — `project/scripts/scenario.gd`: līdz izsaukšanai četri čekisti ir neredzami 45 m aiz laukuma rietumu malas (`site.gd`, `APPROACH_OUTSIDE`); `send_reinforcements()` — parādās un skrien pa ceļu (`guard.gd`, `march_speed`); `guard_tactics()` — tiklīdz vienam ir saskare (redz kaujinieku vai uz viņu šauj), viss vads ieņem aizsegu un šauj, tad ik 5 s viens pārskrien tuvāk, pārējie sedz, un mainās; tuvāk par 26 m vairs nepārskrien. Tāpat rīkojas apšaudīti ciema sargi. `project/scripts/squad.gd`, `coordinate()`: misijā vairs nesūta sargus aizstāvēt demo sētu.
- **Partizāni** — rati novākti (`build_cart()` izņemta). `ambush_spots()`: ceļu nosegšana ieņem vietas 32–75 m no ceļa aiz kokiem, no kurām ceļš redzams; ja aizsega nav — 45 m no ceļa. Vecākajam „Gulbim” tagad MP 40, ložmetējs MG 34 — „Asarim” (`project/assets/history/missions.json`; visi ieroči tur ir spēles iecere). „Asari” var izvēlēties: `combat.gd`, `GUNS["mg34"]`.
- **Savējie un civilie** — `ally.gd`, `shot_by_player()`: iešaujot savējam — misija izgāzta (`scenario.gd`, `friendly_fire()`); ciema iedzīvotājam — soda punkti (`civilian_shot()`: ievainots 50, nošauts 100).
- **Dzīvnieki** — jauns `project/scripts/animal.gd`: govis (23; `project/assets/models/cow.scn` no Quaternius „Farm Animals”, CC0, pārkrāsota brūna; `project/tests/import_animals.gd`), suņi pie būdām (spēles suņa modelis), gaiļi dzīvojamo māju pagalmos (no vienkāršām formām). Govis mauj, gaiļi dzied (naktī ne), suņi rej, kad kāds tuvojas. Visi ir nošaujami: govs 20, suns 10, gailis 5 soda punkti; atskaitē rinda „Soda punkti” (`scenario.gd`, `PENALTY`, `report()`). Soda punkti un nošautie dzīvnieki tiek saglabāti.
- **Putni** — `project/scripts/sound.gd`, `advance_birds()`: misijā dienas laikā ik 18–40 s no tuva koka atskan putnu dziesmu ieraksts (30 s).
- **Pārbaudes** — `project/tests/site_checks.gd`: 7 jaunas, vairākas pielāgotas; kopā 837.

## 0.54 — Kliģene pēc 1:25 000 kartes, optika snaiperšautenei, tēmēkļu pārbaude

Darbs „dekodē karti precīzāk / ja šautenei ir optika, tad tai jābūt / pārbaudi visus tēmēkļus / paskaties Google Street View”.

**Kas tas ir un kas nav.** Ēkas, ceļi, upe, grāvji, meža robežas un nosaukumi tagad nolasīti ar roku no PSRS Ģenerālštāba 1:25 000 kartes (`project/assets/history/schemes/kligene.jpg`, 2 m uz pikseli); kļūda ap 10–20 m. Reljefs **nav** nolasīts no kartes horizontālēm: tā pamats joprojām ir EU-DEM augstuma modelis. Kartes brūnās līnijas no attēla izdalīt izdevās, bet droši piešķirt katrai līnijai augstumu — nē (mēģinājums deva pakāpienus un cilpas), tāpēc to spēlē neliku. Salīdzinot EU-DEM ar karti, lielās formas sakrīt (grēda dienvidos ar 180,5 m kalnu, Kliģenes paugurs gar ceļu, Līčupes ieleja, pauguri aiz upes), sīkās — nē.

- **Ēkas** — `project/tests/kligene_vesture.py`, saraksts `SITES`: 18 kartes apzīmējumi laukumā (Pumpuri, Priednieki, ciema mājas, dzirnavas pie Līčupes u. c.). Sētām (kartē kvadrāts ar pagalmu) pielikta saimniecības ēka — tātad kopā 23 ēkas. Ēku virziens un izmēri kartē nav nolasāmi: pagrieztas gar tuvāko ceļu (pieņēmums). Iepriekš bija 34 mūsdienu OpenStreetMap ēkas citās vietās. Kartes apzīmējumu pie (87; −247) — divi krustiņi — neatšifrēju un neko tur nebūvēju.
- **Ceļi, upe, mežs** — turpat: `MAIN`, `ROADS`, `TRACKS`, `RIVER`, `MILL_STREAM` (strauts no austrumiem ar dambi, ietek Līčupē pie dzirnavām), `DITCHES` (trīs grāvji; spēlē — 0,7 m dziļas tranšejas bez ūdens), `FORESTS` (mežs aiz Līčupes uz dienvidiem no dzirnavu strauta, birzs starp ciemu un upi, krūmu puduri dienvidrietumos). Slānis ierakstīts `project/assets/history/plans/kligene.json`, atslēga `shemas[0].apvidus_vesturiskais`; `project/scripts/site.gd`, `prepare()` to ņem pirmo, mūsdienu slānis `apvidus_musdienu` paliek failā.
- **Reljefs** — `project/assets/history/plans/kligene_reljefs.json`: EU-DEM pārrēķināts no 30 m uz 15 m režģi (kubiskā interpolācija), 180,5 m virsotne pie (−362; −412) pacelta par 2,3 m līdz kartes augstuma atzīmei. Sākotnējie EU-DEM skaitļi — `kligene_eudem.json`. Ciema padomes pagalma nolīdzinājums samazināts no 75 m uz 50 m rādiusu (`site.gd`, `height_at()`).
- **Teritorijas karte** — `project/scripts/map.gd`: misijā logs 360 × 312 punkti (bija 225 × 225). `site.gd`, `draw_map()` un jaunā `trace_contours()`: horizontāles ik 2,5 m (ik 10 m — biezākas) no tās pašas zemes virsmas, pa kuru staigā; ēkas, grāvji, nosaukumi Pumpuri, Priednieki, Kliģene, Dzirnavas, Līčupe un augstuma atzīme 180,5.
- **Street View** — atvēru panorāmu ciema krustojumā (https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=56.9868,25.3520&heading=180). Redzams: gaišs grants ceļš, vecas laukakmeņu un ķieģeļu ēkas ar divslīpju jumtu, paugurs uz dienvidrietumiem, lēzena nogāze uz upes pusi. No tā paņemts viens: kartē svītrotās ēkas un dzirnavas spēlē ir mūra (pelēks akmens, ķieģeļu stūri; `site.gd`, `build_house()`). Neko no panorāmas nemērīju; apskatīju vienu vietu trīs virzienos.
- **Optika** — `project/scripts/combat.gd`, `GUNS["kar98s"]` („Snaiperšautene”, palielinājums 4) un `scope()`; `project/scripts/art.gd`, `add_scope()` (caurule ar okulāru, objektīvu un diviem gredzeniem uz Mauser 98k); `project/scripts/player.gd`, `update_view()` (tēmējot skata leņķis 13,9°, ierocis paslēpts, pele griež 4 reizes lēnāk); `project/scripts/hud_effects.gd`, `scope_view` (apaļš logs ar stabiņu un sānu stieņiem). Kāda optika bija grupas snaiperim, avotos nav — tēmēklis ir vispārināts. Optiku nes arī biedri ar snaiperšauteni (`ally.gd`), bet viņu šaušanu tā nemaina.
- **Tēmēkļi** — pārbaudīju kadros Mauser 98k, Mosinu, PPŠ, MP 40, StG 44 un pistoli: mērķa līnija visiem iet caur ekrāna centru. Kļūda bija tikai StG 44 — spēles zīmētais grauds stāvēja zem modeļa mušas aizsarga; `art.gd`, `AIM_POINTS["stg44"]` labots.
- **Pārbaudes** — `project/tests/site_checks.gd`: piecas jaunas (ēkas kartes vietās un ne uz ceļiem, 180,5 m atzīme, horizontāles un grāvji, kartes loga izmērs, optika); kopā 830.

**Nav pārbaudīts.** Spēle uz Windows joprojām nav palaista. Kadros redzēju nekustīgus skatus; optikas skatu kustībā un peles jutību neesmu izmēģinājis.

## 0.53 — StG 44 skaņa

Darbs „atrodi StG 44 skaņu”.

**Kas atrasts.** Īsta StG 44 šāviena ieraksta ar brīvu licenci neatradu. Ir maksas skaņu bibliotēkas (piemēram, https://audiojungle.net/item/gun-locker-rifle-stg-44/23438806 un https://artlist.io/sfx/track/serious-shooting---assault-rifle-stg44-long-burst-/104841); Freesound meklējumā atradās tikai citu ieroču ieraksti (https://freesound.org/s/139979 ir .44 Magnum revolveris, https://freesound.org/people/SuperPhat/sounds/414827 — no citiem ieročiem salikta skaņa), un Freesound lejupielādei vajag pieteikšanos.

- **Skaņa** — jauns `assets/audio/stg44.wav` (0,4 s): spēles `rifle.wav` sākums, atskaņots par 22 % ātrāk un ar īsu izskaņu, plus `ppsh.wav` kā mehāniskais sitiens. Tā nav StG 44 ieraksts, bet atšķiras gan no šautenes, gan no PPŠ: īsāka un augstāka par šauteni, smagāka par PPŠ. `scripts/sound.gd`: `stg44` skaņu sarakstā un tālo skaņu grupā; `scripts/combat.gd` (`GUNS`) un `scripts/ally.gd` (`WEAPONS`): StG 44 lieto `stg44`.
- **Pārbaudes** — `tests/integration.gd` (31 skaņa); kopā 825. Skaņu neesmu dzirdējis — tikai aprēķinājis.

## 0.52 — Kliģene: StG 44 triecienam, snaiperšautene un rokas ložmetējs sedzējiem

Darbs „kādam sedzējam snaiperšautene un rokas ložmetējs derētu, bet triecienam StG 44; ja ar vēsturi tas nav pretrunā, tad tā jāizdara”.

**Vai tas ir pretrunā ar vēsturi.** Par šīs grupas bruņojumu avotu nav, izņemot fotogrāfiju (`assets/history/kligene.jpg`), kurā redzams ložmetējs ar perforētu stobra apvalku; pārējo ieroču tipi tajā nav nosakāmi. Tātad pretrunas nav, bet apstiprinājuma arī nav: StG 44 un snaiperšautene šai grupai ir spēles iecere. Avotu, kas apstiprinātu StG 44 tieši Latvijas partizānu rokās 1949. gadā, šajā sesijā neatradu.

- **Sastāvs** — `assets/history/missions.json`, Kliģenes `roster`: „Mednis” MP → StG, „Irbe” Mos → StG, „Mauriņš” PPS → MP, „Rubenis” (ceļu nosegšana, Taurupes puse) Mos → Sn. „Gulbis” MG 34 un „Dzērve” Sn bija jau iepriekš. StG 44 patronas pēc tā paša faila: 150 uz ieroci.
- **StG 44** — modelis „STG-44”, autors Observer3D, Sketchfab, CC BY 4.0 (https://sketchfab.com/3d-models/stg-44-c1fa5b79ab0c42a1949506b3e0137424), ieimportēts ar `tests/import_models.gd` → `assets/models/stg44.scn`, `stg44.json`. `scripts/combat.gd`, `GUNS`: `stg44` (magazīna 30, bojājums 55, automātiska uguns). `scripts/ally.gd`, `WEAPONS`: `StG`. `scripts/scenario.gd`, `PLAYER_GUNS`: `StG` → `stg44`, `Sn` → `kar98`. `scripts/art.gd`: `AIM_POINTS`, `SLING_POINTS`.
- **Kas nav.** Snaiperšautenei nav optikas modeļa un tālinājuma: spēlētājam tā ir parasta Mauser 98k; biedram ar `Sn` ir lielāks trāpīgums un šaušanas attālums un viņš pēc šāviena maina vietu. StG 44 skaņa ir PPŠ skaņa. Tvērienu vietas StG 44 liktas pēc izmēriem, rokās un skatā pa tēmēkli neesmu to redzējis.
- **Pārbaudes** — `tests/site_checks.gd`; kopā 825.

## 0.51 — skats no acīm pēc noklusējuma, spēlējamā misija izvēlnē

- **Skats** — `scripts/player.gd`: jauna `default_view()` (izsauc `_ready()`): spēle sākas ar skatu personāža acīm, arī demo misijā; kreisais Alt joprojām pārslēdz. Automātiskajās pārbaudēs paliek skats no malas. Izvēle starp spēles reizēm netiek atcerēta.
- **Izvēlne** — `scripts/mission_browser.gd`: sarakstā Kliģenes akcijai priekšā „▶ SPĒLĒJAMA” un gaišāka krāsa (arī demo misijai), `select()`: virsrakstā „SPĒLĒJAMA MISIJA” (bija „PLĀNOTA MISIJA · DEMO VERSIJĀ SLĒGTA”), poga „Šī misija demo versijā nav pieejama” spēlējamai misijai paslēpta, tās vietā plata poga „▶  SPĒLĒT ŠO MISIJU — izvēlēties kaujinieku”. Misiju secība sarakstā nav mainīta (hronoloģiska).
- **Pārbaudes** — `tests/scenario_checks.gd`; kopā 824. Izvēlni kadrā neesmu redzējis — pārbaudīti tikai teksti un pogu redzamība.

## 0.50 — Kliģene: mazāka mērķa zīme, bulta uz to, kam sekot

- **Mērķa zīme** — `scripts/scenario.gd`, jauna `marker()`: burti trīsreiz mazāki (`pixel_size` 0,0017, bija 0,005), caurspīdīgums 0,55. Agrāk zīme aizsedza skatu.
- **Kam sekot** — `scenario.gd`: `leader()` un `leader_mark`; `_process()` tur zaļganu bultu ar iesauku virs galvas. Trieciengrupā tas ir komandieris „Mauriņš”; citā grupā — savas grupas pirmais dzīvais biedrs (komandiera tajā nav). Bulta redzama arī cauri kokiem un ēkām.
- **Pārbaudes** — `tests/site_checks.gd`; kopā 824.

## 0.49 — ātrumi, upe, augusta lauki, viensētas, cepures un bikses

Darbs pēc lietotāja saraksta: cepures un bikses atšķiras; upei jābūt ūdenim, kurā iekāpj; tipiska viensēta; izkārtne latviski bez spīduma; iešana ap 5 km/h un skriešana ap 10 km/h; augusta lauki, govis, suņi.

**Kas tas ir un kas nav.**
- *Upe nebija redzama kopš 0.44* — mana kļūda: ūdens ēnotājs (`scripts/water.gdshader`) rakstīts apaļam dīķim un izmet visu ārpus UV apļa, bet upes virsmai UV nebija. Gultne bija izrakta, ūdens nebija. Savos kadros upi nebiju pārbaudījis.
- *Lauki.* Kur 1949. gadā bija labība, kur ganības, nav zināms: sadalījums pa slīpiem ap 150 × 120 m gabaliem ir spēles iecere. Labība ir reta (stiebru kopas uz dzeltenas zemes), nevis blīva siena.
- *Govis* ir no vienkāršām formām (kastes), stāv uz vietas. *Suņi* ir tikai būda un riešana; paša suņa pie būdas nav, un sargi uz riešanu nereaģē.
- *Viensēta* — pēc Latvijas Etnogrāfiskā brīvdabas muzeja Vidzemes zemnieka sētas apraksta (https://straylight.cs.st-andrews.ac.uk/omeka/exhibits/show/virtual-ethnographic-museum/vidzeme-peasant-homestead) un vispārzināmā: guļbaļķu māja uz akmens pamata, stāvs jumts, skurstenis, mazi logi baltos rāmjos, aka ar vindu, ābeles, žogs, malka; saimniecības ēkas garākas, ar platām durvīm. Ēkas joprojām ir vienkāršas formas un nav ieejamas; fotogrāfijas pa vienai neesmu pētījis.
- *Laiviņcepure un plikgalvis.* Laiviņcepure uzbūvēta kodā (vienkārša forma). Plikā galva ir sejas ādas variants (`c-bald.png`), kurā mati galvvidū aizkrāsoti ar pieres ādas krāsu.

- **Ātrumi** — `scripts/player.gd`, `_physics_process()`: guļus 0,45, tupus 0,9, iešana 1,4, skriešana 2,8 m/s (bija 0,75 / 1,8 / 3,3 / 5,2). `scripts/guard.gd`: 1,4 / 2,2 / 2,8 (bija 1,5 / 2,6 / 3,6). `scripts/ally.gd`, `go()`: noklusējums 2,2; `scripts/scenario.gd`: biedri skrien 2,8 un iet 2,2 m/s. Tāpēc `COVER_WAIT` 480 s (bija 330), `TIME_LIMIT` 70 min (bija 40), `HOLD_TIME` 240 s (bija 150). Demo misijas pārbaudēs pagarināts kadru skaits (`tests/integration.gd`, `tests/review_fixes.gd`).
- **Upe** — `scripts/site.gd`: `wet()` (UV ūdens virsmai), `RIVER_HALF` 3,5 m (ūdens josla 7 m, bija 16), `RIVER_DEPTH` 0,85 m, `water_depth()`; `player.gd` un `ally.gd`: ūdenī ātrums līdz uz pusi mazāks.
- **Lauki** — `site.gd`: `field_kind()` (0 ganības, 1 labība, 2 rugaine), `bake_mask()` ceturtais kanāls, `build_grass()` (labības stiebri), `build_fields()` (statiņi, govis `build_cow()`, suņu būdas `kennels`); `scripts/terrain_site.gdshader`: labības un rugaines krāsa. `scripts/scenario.gd`: `farm_dogs()` — rej, kad spēlētājs vai biedrs ir tuvāk par 55 m.
- **Viensēta** — `site.gd`: `build_house()` (dzīvojamā vai saimniecības ēka pēc garuma), `build_yard()` (aka ar vindu, malka, žogs, ābeļu vietas), `build_houses()` (ābeles).
- **Izkārtnes** — `site.gd`, `build_shop()`: „VEIKALS” un „KLIĢENES CIEMA PADOME” uz gaiša dēļa, tumši burti, `shaded = true` (nespīd).
- **Cepures un bikses** — `scripts/wardrobe.gd`: `LOOKS[...].cap` tagad `flat`, `field`, `side` vai `none`; `side_cap()`; `stripe` (svītrainas bikses), jaunas bikšu krāsas; „Rubenis” — `c-bald`. `scripts/summer.gdshader`: `stripe`; jostas joslā (y 0,97–1,31) formas tērpa josta un sprādze aizkrāsota.
- **Pārbaudes** — `tests/site_checks.gd`; kopā 823.

## 0.48 — Kliģene: vēdera caurums, sejas formas no MakeHuman

Darbs „kāpēc vēdera daļā visiem caurumi? cilvēku seju modeļus tak vari paņemt bezmaksas 3D internetā”.

- **Caurums vēderā (kļūda kopš 0.46)** — partizāna modelim (`assets/models/partizans.scn`, tīkls `Uniform`) starp gurniem (y ap 1,03) un krūtīm (y ap 1,21) nav nevienas virsmas: to sedza mētelis, ko 0.46 paslēpu. 0.46 un 0.47 es šo vietu kadros noturēju par tumšu jostu. Labojums: `scripts/wardrobe.gd`, jauna `belly()` (izsauc `rest_mesh()`): piecu gredzenu caurule, katra virsotne pārņem tuvākās esošās virsotnes kaulus un svarus; `scripts/summer.gdshader` to krāso kā audumu (`zone.a`). Paliek redzamas formas tērpa apakšmalas tekstūras atliekas vēdera priekšā.
- **Sejas formas** — avots: MakeHuman (https://github.com/makehumancommunity/makehuman), licence CC0 (`LICENSE.ASSETS.md`): pamattīkls `makehuman/data/3dobjs/base.obj` un sejas formu faili `makehuman/data/targets/` (galvas forma, deguns, zods, vaigi, mute, piere, ausis, kakls). Spēles galvas modelis pats ir no MakeHuman (tās pašas palīgdaļas `helper-upper-teeth`, `helper-lower-teeth`), tāpēc formas der: jauns `tests/heads.py` savieto abas galvas pēc acīm (vidējā nobīde 3,3 mm) un pārnes pārbīdes uz spēles galvas 27 747 virsotnēm → `assets/models/heads/<vārds>.f32` un `heads.json` (receptes). `scripts/wardrobe.gd`: `head_data()`, `morph_head()` tagad lasa šos failus (0.47 paštaisītā `shifted()` izņemta), `LOOKS[...].head`. Lielākās pārbīdes: no 7 mm („ciems2”) līdz 28 mm („Dzērve”); galvas platums no ×0,89 līdz ×1,09. Mirkšķināšana saglabāta. Sejas āda joprojām ir tās pašas trīs fotogrāfiskās ādas ar variantiem.
- **Pārbaudes** — `tests/site_checks.gd`; kopā 819.

## 0.47 — Kliģene: drēbes pēc foto, sejas formas, MG 34 un MP 40

Darbs „paskaties vēsturisko foto no tās operācijas; atrodi atšķirīgas sejas formas; lai ir MG; pārtaisi sejas formas, daļai ir ūsas un bārdas”.

**Kas tas ir un kas nav.**
- *Drēbes* salīdzinātas ar `project/assets/history/kligene.jpg`: tumši rūtaini flaneļa krekli, plakanas žokejcepures (vienam cepure ar nagu), žakete vai veste virs krekla, pelēkas bikses, bez apsējiem un patronsomām. Joprojām tas ir pārkrāsots formas tērpa modelis: paliek tā josta, kabatas un zābaki; bikses nav platākas, žaketei nav atloku. Žokejcepure uzbūvēta kodā, tā ir vienkārša forma.
- *Sejas formas.* Galvu modeļu no malas nav (atsūtīto starpā tādu nebija), tāpēc forma mainīta tai pašai galvai: tīkls pārbīdīts pa apgabaliem (žokļa platums, zoda garums, deguna izvirzījums, vaigi, uzacu loks, sejas platums, galvvidus). Atšķirības ir mērenas (līdz ap 1,5 cm), lai acis, zobi un mirkšķināšana paliktu vietā. Ūsas un bārdas ir sejas ādas tekstūrā (kopš 0.46): no astoņiem kaujiniekiem trim ūsas („Dzērve”, „Irbe”, „Līdaka”), diviem bārda („Gulbis”, „Mednis”), diviem bārdas rugāji („Mauriņš”, „Rubenis”), vienam gluda seja („Asaris”). Kā izskatījās īstie dalībnieki, nav zināms.
- *Ieroči.* MG 34 (autors buh) un MP 40 (autors Gleg3002), abi Sketchfab, CC BY 4.0; tekstūras samazinātas līdz 1024 pikseļiem. Tvērienu un tēmēkļu vietas palikušas no 0.45 vienkāršotajiem modeļiem — rokas var nesēdēt precīzi. Ložmetējs uz ratiem (`scenario.gd`, `build_cart()`) joprojām ir vienkāršs priekšmets, ne šis modelis.
- *Pārējie 67 atsūtītie modeļi* spēlē vēl nav ielikti; saraksts ar autoriem, licencēm un avotu saitēm ir `sanemtie-modeli.json` mapes saknē. Divi no tiem („Tool Cart”, „Abandoned House”) ir ar „Sketchfab Standard” licenci, divi („Military shovel”, „Jerrycan - rusty and abandoned”) — CC BY-NC 4.0.

- **Drēbes** — `scripts/summer.gdshader`: rūtis ar pamatkrāsu, platām joslām un šaurām līnijām (`shirt_a`, `shirt_b`, `shirt_c`, `check`), žakete vai veste (`outer`, `outer_color`; priekša vaļā, redzams krekls). `scripts/wardrobe.gd`: `LOOKS` un `VILLAGERS` ar jaunām krāsām; `rest_mesh()` pieliek virsotņu krāsu (piedurkne, priekšpuse, attālums no viduslīnijas); `dress()` paslēpj arī patronsomas; `flat_cap()`, `wear_cap()` — žokejcepure pie galvas kaula.
- **Sejas formas** — `scripts/wardrobe.gd`: `shifted()` (viena punkta pārbīde), `morph_head()` (sejas, acu un zobu tīklu kopijas ar formu; mirkšķināšanas un mīmikas formas pārbīdītas tāpat), `LOOKS[...].shape`.
- **Ieroči** — jauns `tests/import_models.gd` (pagriež ieroča telpā, izmet patronu lentes, samazina tekstūras) → `assets/models/mg34.scn`, `mp40.scn`. `tests/bake_weapons.gd` vairs netiek lietots un saglabā ar citu vārdu.
- **Pārbaudes** — `tests/site_checks.gd`; kopā 817.

## 0.46 — Kliģene: drēbes, tēli, diennakts brīdis

Darbs „drēbes un tēli; partizāni atšķiras pēc auguma un sejas; misijai jāsākas tad, kad tā bija vēsturiski; ieroču modeļus paņem gatavus”.

**Kas tas ir un kas nav.**
- *Stunda.* Akcijas stunda avotos nav atrodama: LNPA foto paraksts (https://www.lnpa.lv/foto/) min tikai datumu, 1949. gada 20. augustu, un meklēšana tīmeklī neko vairāk nedeva. Tāpēc „vēsturisko stundu” iestatīt nevar; spēlētājs izvēlas vienu no trim brīžiem. Saule, Mēness un laikapstākļi katram brīdim ir tās dienas vēsturiskie (`assets/data/kligene.json` — ERA5 stundu rindas; `assets/data/sky/kligene.json` — debess ķermeņu tabula), tie spēlē bija jau kopš 0.43.
- *Tēli.* Visiem ir tas pats ķermeņa un galvas modelis; atšķiras augums, platums, sejas āda (trīs fotogrāfiskās ādas un pieci no tām atvasināti varianti ar citu matu krāsu, bārdu vai ūsām), ādas tonis, krekls, bikses un cepure. Trīs pamata sejas ir tās pašas, kas demo misijas kurjeram, čekistam un iznīcinātājam. Galvas forma visiem ir viena. Kā izskatījās īstie grupas dalībnieki, izņemot drēbes fotogrāfijā, nav zināms.
- *Drēbes.* Jaunu drēbju modeļu nav: mētelis, apsējs un kokarde paslēpti, formas tērpa audums pārkrāsots ēnotājā (virs jostas krekls, zem jostas bikses). Paliek formas tērpa piegriezums: kabatas, apkakle, jostas sprādze, patronsomas, zābaki, lauka cepure.
- *MG 34 un MP 40.* Gatavi bezmaksas modeļi ar derīgu licenci ir Sketchfab (CC BY 4.0): MG 34 — https://sketchfab.com/3d-models/mg-34-ee1879e903834da2becd9f2151850c37 (autors buh), MP 40 — https://sketchfab.com/3d-models/mp-40-7f699510d9a44f96820aa4988a04da50 (autors Gleg3002). Lejupielādei Sketchfab prasa pieteikšanos, ko Claude nevar izdarīt; modeļi nav lejupielādēti, spēlē paliek 0.45 vienkāršotie modeļi.

- **Drēbes un tēli** — jauns `scripts/wardrobe.gd`: `LOOKS` (astoņi kaujinieki), `VILLAGERS` (trīs ciema iedzīvotāji), `dress()` (paslēpj mēteli, uzliek krekla un bikšu krāsas, cepures krāsu, sejas ādu, ādas toni, augumu un platumu), `rest_mesh()` (tīkla kopija ar UV2 = vieta miera pozā), `sleeves()` (pirmās personas piedurknes). Jauns `scripts/summer.gdshader` (`surface.gdshader` kopija ar pārkrāsošanu: `shirt_a`, `shirt_b`, `plaid`, `check`, `trousers`, `belt_y`). Jaunas tekstūras `assets/textures/characters46/` (`a-brown-beard`, `a-red-mustache`, `b-beard`, `b-stubble-mustache`, `c-brown`). `scripts/art.gd`: `wardrobe`; `add_first_person_hands()` izsauc `wardrobe.sleeves()`. `scripts/scenario.gd`: `spawn_allies()`, `spawn_civilians()` un `equip()` izsauc `dress()`. `scripts/ally.gd`: `tint()` izņemts (0.44 toņi nedarbojās: parametra tips bija cits).
- **Diennakts brīdis** — `scripts/scenario.gd`: `MOMENTS` (`diena` 12.00, `kresla` 21.00, `nakts` 23.00 pēc Maskavas laika), `moment`, `start_unix`; saglabājumā lauks `moment`. `scripts/mission_browser.gd`, `open_roles()`: trīs pogas virs kaujinieku saraksta, `chosen_moment`; signālam `mission_requested` trešais arguments. `scripts/boot.gd`, `launch()`: ceturtais arguments `moment`.
- **Pārbaudes** — `tests/site_checks.gd`, `tests/scenario_checks.gd`; kopā 815.

## 0.45 — Kliģene: reljefs, saglabāšana, MG 34 un MP 40 modeļi

Darbs „reljefu pēc vecām un mūsdienu kartēm var apskatīt; pabeidz visu līdz galam”.

**Kas tas ir un kas nav.** Reljefs ņemts no Eiropas augstuma modeļa EU-DEM v1.1 (Copernicus, 25 m režģis; https://www.opentopodata.org/datasets/eudem/), nolasīts 30 m režģī caur api.opentopodata.org un salīdzināts ar PSRS Ģenerālštāba 1:25 000 karti (`assets/history/schemes/kligene.jpg`): kartē augstuma atzīme 180,5 pakalnam dienvidrietumos no ciema, modelī tajā vietā 178,6 m. Sīkas formas (grāvji, ceļu uzbērumi, 3,5 m krauja pie ciema, kas iezīmēta kartē) šādā režģī nav. MG 34 un MP 40 modeļi ir salikti no vienkāršām formām pēc ieroču izmēriem, bez tekstūrām — siluets ir pareizs, tuvplānā tie ir rupjāki par pārējiem ieročiem. Vasaras zemnieku drēbju modeļu joprojām nav. Ar Windows Godot versija nav palaista.

- **Reljefs** — jauns `assets/history/plans/kligene_reljefs.json` (45 × 35 augstumi, 161,6–182,9 m v.j.l.). `scripts/site.gd`: `load_relief()`, `relief_at()` (augstums pret ciema padomi, kas spēlē ir 0), `height_at()` (reljefs + nolīdzināti pagalmi pie ciema padomes un veikala + upes gultne + dīķi). Upe: `dense()`, `water_levels()` (ūdens līmenis = zemākā vieta 20 m apkārtnē mīnus 0,45 m, lejup pa straumi neceļas), `stamp_river()`, `water_level()`; `build_pond()` zīmē ūdeni katrā posmā savā augstumā. Konstantes `RIVER_BED`, `WATER_LEVEL` aizstātas ar `WATER_DROP`, `RIVER_DEPTH`.
- **Saglabāšana misijā** — `scripts/game.gd`: `slot_path()` (Kliģenei fails `kurjers_v8-kligene.json` blakus demo misijas failam), `save_game()` pieliek lauku `scenario`, `load_game()` vispirms sāk misiju no jauna ar saglabāto tēlu un tad pārklāj stāvokli; `validate_save()`: sarga maršruta punkta robeža 3 → 63. `scripts/scenario.gd`: `save_data()`, `valid_data()` (tipi, robežas, vārdi pret sastāvu), `restore()`, `set_march_routes()`. `scripts/combat.gd`, `valid_data()`: misijā magazīnas robeža 71 un krājuma robeža 2000. Saglabājas: solis un laiki, trauksme, palīgspēki, katra biedra vieta, veselība, munīcija, pavēle un kritušie, ciema iedzīvotāji, rati. Nesaglabājas: lodes gaisā un biedru šaušanas taimeri.
- **MG 34 un MP 40** — jauns `tests/bake_weapons.gd` izveido `assets/models/mg34.scn`, `mp40.scn` un `.json` ar tvērienu vietām. `scripts/ally.gd`, `WEAPONS`: `MP` → `mp40`, `MG34` → `mg34`. `scripts/combat.gd`, `GUNS`: `mp40` vairs neaizņemas PPŠ modeli. `scripts/art.gd`: `AIM_POINTS`, `SLING_POINTS` abiem ieročiem.
- **Tēmēšana ar citiem ieročiem (labojums)** — `scripts/art.gd`, `weapon_model()`: skatā pa tēmēkli tēmēkļa un grauda vietas agrāk bija Kar98k vietas visiem ieročiem; tagad Mosinam, PPŠ, MP 40 tās ņemtas no `AIM_POINTS`. `scripts/player.gd`, `update_view()`: ieroča attālums no acs atkarīgs no laides garuma (Mosina laide agrāk gāja cauri kamerai).
- **Slēpņa līdzsvars** — `scripts/scenario.gd`, `crossfire()`: sargi šauj uz biedriem līdz 100 m (bija 70), bojājums 34 ar šauteni un 14 ar mašīnpistoli (bija 20 un 8); `ally.gd`: MG 34 trāpīgums 0,14 (bija 0,22). Simulācijā bez spēlētāja līdzdalības: 13 min 47 s, visi četri palīgspēku kareivji apturēti, neviens partizāns nav kritis, „Mednis” palika ar 2 veselības punktiem, „Gulbis” ar 44. Tas ir viens izspēles gadījums, ne statistika.
- **Pārbaudes** — `tests/site_checks.gd`: reljefs pret kartes atzīmēm, upes kritums, saglabāšana un ielāde, bojāta saglabājuma noraidīšana; kopā 812.

## 0.44 — Kliģenes akcija Kliģenes apvidū

Darbs „taisi Kliģenes misiju līdz galam”. Misija vairs nenotiek demo misijas apvidū.

**Kas tas ir un kas nav.** Apvidus būvēts no `assets/history/plans/kligene.json` → `shemas[0].apvidus_musdienu` (OpenStreetMap, mūsdienu stāvoklis): ceļi, Līčupe un strauts, meža robežas, ēku vietas. 1949. gada ēku izvietojums avotos nav atrasts; kura ēka bija ciema padome un kura veikals — pieņēmums (padome: ēka kartes punktā (23; 55), veikals: (−51; 7)). Reljefs ir iecere: līdzens ar upes ieleju, augstuma datu nav. Posteņu vietas ņemtas no manevru shēmas (`taktiskie_elementi`), kas pati ir spēles iecere. Vasaras zemnieku drēbju, MG 34 un MP 40 modeļu joprojām nav — biedri atšķiras tikai ar drēbju toni. Ar Windows Godot versija nav palaista; kustībā neesmu redzējis neko, izņemot stāvkadrus un automātisku norises simulāciju.

- **Apvidus** — jauns `scripts/site.gd` (manto `scripts/landscape.gd`): `prepare()` nolasa karti un iestata pasaules robežas (1260 × 970 m), `height_at()` (upes ieleja, caurtekas zem ceļiem), `build_ground()`, `build_road()`, `build_pond()` (upe un dīķi), `build_forest()` (ap 9000 koku: priedes, egles, lapu koki ar `leafy_crown()`), `build_house()` (15 ēkas), `build_shop()` (veikals un izkārtnes), `draw_map()` (karte M). Jauns `scripts/terrain_site.gdshader` (vasaras zeme: ceļi, mežs, pagalmi). `scripts/grass.gdshader`: krāsas `base_color`, `tip_color`. `scripts/game.gd`: `site`, `WORLD_MIN`/`WORLD_MAX` kļuvuši par mainīgajiem, apvidū 6 sargi, bez suņa, meža dzīvniekiem un sakarnieka. `scripts/boot.gd`, `launch()`: Kliģenei pasauli būvē no jauna (ielāde ilgāka), atgriežoties demo misijā — atpakaļ. `scripts/map.gd`: karte mērogojas pēc pasaules robežām.
- **Scenārijs** — `scripts/scenario.gd`: vietas no shēmas (`START_M` (640; 250), `OBSERVE_M`, `STAGE_M` (300; 130), `WEST_M` (−281; 325), `SOUTH_M` (109; −415), `RALLY_M` (760; −60)); `start()` atsaka, ja apvidus nav Kliģene. Kamēr ceļu nosegšana iet uz posteņiem (līdz 950 m, `COVER_WAIT` 330 s), trieciengrupa pievirzās ciemam (`order_cover()`). Ciemā divi sargi (`SENTRY`, `SHOP_GUARD`), palīgspēki — četri kareivji (`RESERVE`), kas 45 s pēc trauksmes soļo pa Zaubes ceļu (`site.gd`: `approach`; `send_reinforcements()`). Pēc trauksmes ceļu nosegšana paliek postenī, līdz palīgspēki apturēti vai pagājušas 150 s (`holding`, `release_cover()`, `HOLD_TIME`).
- **Rati ar ložmetēju** — `scenario.gd`, `build_cart()`: parādās Zaubes ceļa postenī, kad tur nonāk ceļu nosegšana. Tas ir priekšmets, no ratiem šaut nevar.
- **Novērotājs** — `scripts/ally.gd`, `shoot()`: „Dzērve” pēc katra šāviena 6 s nešauj un pāriet 10–14 m sāņus (`relocate`).
- **Ciema iedzīvotāji** — `scenario.gd`, `spawn_civilians()`, `send_civilians_home()`; `ally.gd`: `civilian`. Trīs neapbruņoti cilvēki ciema vidū; pēc trauksmes skrien uz tuvāko māju un pazūd. Viņus nevar ievainot, un par viņiem atskaitē nekā nav.
- **Biedru izskats** — `ally.gd`, `tint()`: katram savs drēbju tonis (`scenario.gd`: `TINTS`).
- **Saglabāšana** — šajā misijā nav ne saglabāšanas, ne ielādes (`game.gd`: `load_game()` atsaka apvidū).
- **Teksti** — `assets/history/missions.json` („Norādes spēlētājam”), `assets/history/requirements/kligene.json` (`statuss`), `mission_browser.gd` (`open_roles()`), atskaites pēdējā rinda (`scenario.gd`: `report()`).
- **Pārbaudes** — jauns `tests/site_checks.gd` (44 pārbaudes otrā pasaulē ar Kliģenes apvidu; atsevišķi: `godot --headless --path project -- --test --site=kligene`), `tests/scenario_checks.gd` saīsināts līdz izvēlnei; kopā 807.
- **Norises simulācija** (bez spēlētāja līdzdalības, 8× ātrumā): posteņi ieņemti 4 min 40 s, dokumenti un preces 7 min, četri palīgspēku kareivji apturēti slēpnī bez partizānu zaudējumiem, visi savākšanās vietā 13 min 50 s. Slēpnis pašlaik ir vienpusējs — tas jāsabalansē pēc izmēģināšanas.

## 0.43 — pirmā vēsturiskā misija: Kliģenes akcija (izmēģinājuma versija)

Ceturtā kārta no darba „ieviest visu projekta čatos pārrunāto”: prasības M1, M2 (iemiesošanās) un M10.

**Kas tas ir un kas nav.** Misija ir spēlējama, bet apvidus ir demo misijas apvidus, nevis Kliģene: lauku sēta ir ciema padome, pagalmā uzcelta nojume ir veikals, ceļa dienvidu gals ir Zaubes puse, ziemeļu — Taurupes puse, dīķa krasts ir savākšanās vieta („brasls pie Līčupes”). Koki un zeme ir novembra, lai gan datums ir 20. augusts. Visi partizāni izskatās kā demo kurjers (vasaras zemnieku drēbju modeļu nav); MG 34 un MP 40 modeļu nav — rokās Mosina un PPŠ modeļi. Norise ir spēles iecere no pavēles; vēsturiski zināms tikai datums, mērķi un tas, ka akcija izdevās.

- **Tēla izvēle (M1)** — `scripts/mission_browser.gd`: poga `scenario_button`, `role_choices()`, `open_roles()`, signāls `mission_requested`; `scripts/boot.gd`, `launch()`: palaiž `game.scenario.start(role)`. Izvēlami `roster` kaujinieki ar `izvelams=true` („Līdaka”, „Asaris”, „Rubenis”, „Mednis”, „Irbe”); komandieris nav. `assets/history/missions.json`: Kliģenei pielikts lauks `scenario` un mainīts teksts „Norādes spēlētājam”; `playable` palicis `false`, lai demo palaišanas vārti nemainās.
- **Scenārijs** — jauns `scripts/scenario.gd`: `start()`, `clear()`, `advance()`. Sākums 21.00 pēc Maskavas laika ar Kliģenes laikapstākļiem (`weather.load_mission()`), laika limits 40 min (`TIME_LIMIT`; `scripts/weather.gd`: jauns mainīgais `deadline`). Soļi pēc pavēles 3.b punkta: novērošana (20 s) → ceļu nosegšana → ciema padome un veikals → atiešana uz savākšanās vietu. Ciemā viens bruņots sargs; suņa nav.
- **Savējie kaujinieki** — jauns `scripts/ally.gd`: iet pa `landscape.path()`, tur pozīciju, pēc trauksmes šauj uz redzamiem sargiem (`shoot()`; precizitāte un attālums pēc ieroča, `WEAPONS`), tērē patronas no `roster.municija_uz_ieroci`, var krist. Sargi šauj uz kaujiniekiem `scenario.gd`, `crossfire()`; trauksmi izraisa pamanīts kaujinieks (`notices()`, `watch()`) vai šāviens.
- **Slēpnis (M10)** — 45 s pēc trauksmes no Zaubes puses pa ceļu nāk divi sargi (`send_reinforcements()`); ceļu nosegšanas kaujiniekam uzdevums „Slēpnis: apturi palīgspēkus…”, atskaitē — vai palīgspēki sasniedza ciemu. Bez trauksmes palīgspēku nav.
- **Iemiesošanās (M2)** — kaujinieka nāve akciju nebeidz (`scripts/game.gd`, `finish()` → `scenario.player_fell()`): sākas vērošana, A / D izvēlas, E iemiesojas izvēlamā biedrā (`scenario.take_over()`; vieta, veselība un patronas ir viņa). Komandierī un pretiniekā iemiesoties nevar. Esc — atteikties (akcija zaudēta). `scripts/spectator.gd`: `friends` (kuru acīm var skatīties) un `allies` (kuros var iemiesoties).
- **Spēlētāja ierocis** — `scripts/combat.gd`: `primary_kind` (izvēlētā kaujinieka garais ierocis ir 0. ierocis), `GUNS` papildināts ar `mp40`; granātas pēc `roster.granatas_katram`.
- **Atskaite** — `scenario.gd`, `report()`: soļi, slēpnis, kritušie ar iesaukām, pretinieka zaudējumi, tavi un biedru šāvieni, tēla maiņas, vēsturiskais iznākums no `missions.json`.
- `scripts/guard.gd`: `take_damage()` ar neobligātu šāvēja vietu (sargs reaģē uz biedra, nevis spēlētāja pusi). `scripts/mission_result.gd`: beigu virsraksts un teksts no scenārija. `tests/scenario_checks.gd`: 38 jaunas pārbaudes.
- Nav: Kliģenes apvidus; saglabāšana un ieraksti šajā misijā; civiliedzīvotāji; rati ar ložmetēju; „Dzērves” vietas maiņa pēc katra šāviena; biedri nelieto granātas un nepārlādē redzami; sargi kaujiniekus pamana pēc vienkāršota noteikuma (26 m priekšā, 6 m jebkurā virzienā), nevis pēc demo misijas aizdomu skalas.

## 0.42 — misijas atskaite un vērošana pēc nāves

Trešā kārta no darba „ieviest visu projekta čatos pārrunāto”: prasības M8 un M2 (demo misijā).

- **Misijas atskaite (M8)** — jauns `scripts/debrief.gd`: `report()` saliek atskaiti (iznākums, uzdevuma soļi, ilgums, savējo un pretinieka zaudējumi, šāvieni, granātas, pudeles, pretinieka izšautās patronas, paņemtie ieroči, veselība, tēla maiņas); `historical()` nolasa vēsturisko iznākumu no `assets/history/missions.json` (`debrief.vesturiski`). Demo misija ir izdomāta, tāpēc tai salīdzinājuma nav. `scripts/mission_result.gd`, `finish()`: atskaite pielikta beigu izvēlnes tekstam. Skaitītāji saglabājas (`scripts/combat.gd`, `save_data()`, lauks `debrief`).
- **Pēc tēla nāves (M2)** — jauns `scripts/spectator.gd`: beigu izvēlnē pēc nāves kreisais Alt sāk vērošanu (`start()`); pasaule turpina darboties, kamera ir izvēlētā dzīvā sarga galvā (A / D — nākamais), kreisais Alt pārslēdz brīvo kameru (W, A, S, D, atstarpe, Ctrl, pele), Esc atgriež beigu izvēlni. Iemiesošanās (`possess()`, E) ir sagatavota savējiem tēliem (`allies`), bet demo misijā savējo nav.
- `scripts/game.gd`: `active()` tagad ir patiess arī vērošanas laikā; jaunas `spectating()` un `playing()` (spēlētājs vada tēlu). Spēlētāja puses skripti (`combat.gd`, `kit.gd`, `weapon_wheel.gd`, `player.gd`, `throwables.gd` metiens) pārbauda `playing()`; `finish()` vērošanas laikā misiju otrreiz nebeidz. `scripts/guard.gd`, `can_see_player()`: kritušu kurjeru sargi vairs neredz, tāpēc pāriet uz meklēšanu un patruļu. `scripts/weather.gd`, `check_deadline()`: termiņš pārbauda `playing()`.
- `tests/after_checks.gd`: 22 jaunas pārbaudes.
- Nav: vērošana pēc aizturēšanas (tikai pēc nāves); suns vērošanas laikā var palikt pie ķermeņa; iemiesošanās kļūs lietojama līdz ar pirmo misiju, kurā ir vairāki partizāni.

## 0.41 — trofeju ieroči, granātas, mugursoma, sargu magazīnas

Otrā kārta no darba „ieviest visu projekta čatos pārrunāto”: prasības M3, M4, M5, M11 un M12 demo misijā.

- **Ieroča un patronu pacelšana (M4)** — jauns `scripts/kit.gd`: `offer()`, `pick_up()`, `lying()`. Pie kritušā sarga (līdz 1,8 m) ar E paņem viņa ieroci ar visām atlikušajām patronām. Ja spēlētājam jau ir tāda paša tipa trofeja — paņem tikai patronas; ja cita tipa — ieroči tiek apmainīti, iepriekšējais paliek pie ķermeņa. Kurjera paša šautenei (7,92 mm) padomju patronas neder.
- **Trofeju ierocis** — `scripts/combat.gd`: ieroča numurs 4, `trophy_kind`, `trophy_magazine`, `trophy_reserve`; ieroču dati vārdnīcā `GUNS` (Mosina šautene: 5 patronas, bojājums 100; PPŠ: 71 patrona, bojājums 34, automātiska uguns, kamēr tur šaušanas pogu). Piekļuve patronām caur `rounds()`, `spare()`, `set_rounds()`, `set_spare()`, `add_spare()`.
- **Neizmantotie ieroči uz muguras (M5)** — `combat.gd`: `update_back()`; paša šautene uz labā pleca (`BackRifle`), trofeja uz kreisā (`BackTrophy`). `scripts/art.gd`, `animate()`: muguras šautenes redzamību nosaka `back_primary`.
- **Rokas granāta un degmaisījuma pudele (M3)** — jauns `scripts/throwables.gd`; ieroču numuri 5 un 6, šaušanas poga met. Sākumā 2 granātas un 1 pudele (`START` — mans pieņēmums demo misijai). Granāta: deglis 4 s, atlec no virsmām; sprādziens nāvējošs līdz 4 m, bojājums dilst līdz 13 m, aiz sienas nesasniedz (`explode()`, `blast_damage()`, `exposed()`); izsit logus 9 m rādiusā; sargi sprādzienu dzird kā šāvienu. Pudele: saplīst pret pirmo virsmu, 14 s deg 2,6 m rādiusā, 25 bojājuma sekundē visiem, arī metējam (`ignite()`, `burn()`).
- **Mugursoma (M12)** — `kit.gd`: N noņem mugursomu (1,8 s), parāda saturu; cipars pārliek vienu porciju patronu uzkabē (1,8 s); kustība mugursomu aizver. Svars: patronas pēc `ROUND_KG` un lietas `PACK_ITEMS`; demo kurjeram 4,5 kg (15 šautenes un 16 pistoles patronas — mans pieņēmums). Pilna 20 kg soma palēnina par 15 % (`speed_factor()`, `scripts/player.gd`) un padara soļus par 30 % tālāk dzirdamus (`noise_factor()`, `scripts/guard.gd`, `hearing_range()`) — abi lielumi ir mans pieņēmums, prasībās tie vēl nav noteikti. Ja uzkabē patronu nav, pārlādēšana ņem tās no mugursomas un ilgst divreiz ilgāk (`combat.gd`, `reload_weapon()`, `reload_from_pack`).
- **Sargu magazīnas (M11)** — `scripts/guard.gd`: `magazine`, `reload_left`, `spend_round()`; PPŠ disks 71 (pārlādē 3,5 s), šautenes aptvere 5 (2,6 s); pārlādējot sargs nešauj.
- **Ieroču aplis** — `scripts/weapon_wheel.gd`: septiņi sektori (šautene, pistole, granāta, nazis, pudele, bez ieroča, trofeja); nepieejamie pelēki.
- **Saglabāšana** — `combat.gd`: `save_data()` pieliek `trophy`, `kit`, `throwables`; vecāki saglabājumi bez šiem laukiem ielādējas ar sākuma komplektu.
- Jauna skaņa `assets/audio/explosion.wav` (sintezēta). `tests/kit_checks.gd`: 56 jaunas pārbaudes.
- Nav: granātas vai pudeles modelis rokā (rokas ir tukšas), metiena animācija, sargu reakcija uz uguni (viņi no tās nebēg), patronu ielikšana atpakaļ mugursomā, biedru munīcija un pārapgāde (demo misijā biedru nav).

## 0.40 — lēciens, ieroču aplis, elpa, ekrāna efekti, tālo koku bildes

Pirmā kārta no darba „ieviest visu projekta čatos pārrunāto”: prasības M6 un M7 (`assets/history/requirements/LASI-MANI.md`) un piecas idejas no Sectorlock apskates.

- **Lēciens (M7)** — `scripts/player.gd`: `jump()`, `ledge_ahead()`, `update_jump()`; darbība `jump` (atstarpe). Parasts lēciens ~0,75 m (`JUMP_RISE`); ja 0,75 m priekšā ir šķērslis līdz 1,35 m (`VAULT_MAX`), lēciens ir tik augsts, lai tiktu pāri. Gaisā sadursmes kapsula ir 1,0 m augsta (tēls sarāvies), tāpēc var ielēkt logā (palodze 1,2 m); vesels stikls izbirst. Kājas gaisā pievilktas (`scripts/character_pose.gd`, `foot_target()`).
- **Ieroču aplis (M6)** — jauns `scripts/weapon_wheel.gd`; darbība `wheel` (Tab, turēt). Atverot spēle apstājas (`game.paused`), peles kustība izvēlas sektoru, atlaižot — `combat.switch_to()`. Ierakstu skatīšanā aplis neatveras (tur Tab paliek brīvās kameras pelei).
- **Elpa** — `scripts/player.gd`: `update_breath()`. Tēmējot ierocis šūpojas (`SWAY` 0,0035 rad; pietupies ×0,6, guļus ×0,35; pēc skrējiena līdz ×2,5). Ar skriešanas taustiņu elpu aiztur līdz 4 s (šūpošanās ×0,15), pēc tam 3 s jāatgūstas (×1,8). Tēmējot vairs nevar skriet.
- **Jauns `scripts/hud_effects.gd`**: sarkanas ekrāna malas pēc bojājuma un zem 50 veselības (`hit()`, `vignette_strength()`); brīdinājums un aptumšojums 15 m no kartes malas (`edge_distance()`); uzraksti „AIZTUR ELPU” / „ATGŪST ELPU”; pārbaudes komanda `freeze` (F7, `set_frozen()`), kas aptur sargus un suni.
- **Tālo koku bildes** — `scripts/art.gd`: `impostor_mesh()`, `IMPOSTORS`; `scripts/landscape.gd`: `add_multimeshes()` ar `far_mesh`, `IMPOSTOR_FROM` 110 m. Egļu un priežu vainagi tālāk par 110 m ir divi krustoti četrstūri ar izceptu attēlu (4 trijstūri 720 vietā). Attēli: `assets/textures/impostors/`, cep `tests/bake_impostors.gd`.
- `scripts/game.gd`: tikai `effects` izveide; `scripts/combat.gd`: `hurt()` paziņo efektiem; `scripts/settings.gd`: darbības `jump`, `wheel`, `freeze`.
- `tests/field_checks.gd`: 33 jaunas pārbaudes.
- Nav mērīts: cik kadru sekundē un cik ielādes laika tālo koku bildes ietaupa uz īstas videokartes.

## 0.39 — gaita un kreisais Alt skata pārslēgšanai

- `scripts/settings.gd`: darbības `view` noklusētais taustiņš ir kreisais Alt (`DEFAULTS`; `setup_actions()` noklusējumam uzliek `KEY_LOCATION_LEFT`, jo labais Alt latviešu izkārtojumā reizē nospiež Ctrl); `binding_text()` raksta „kreisais Alt”.
- Jauns `scripts/gait.gd` — visi gaitas skaitļi vienuviet, atkarīgi no ātruma m/s: `cycle()` (ceļš vienā ciklā), `contact()` (cik ilgi pēda uz zemes), `foot()` (potītes ceļš, papēža pacelšana, pēdas slīpums), `lean()` (rumpja noliekums), `pelvis_shift()`, `pelvis_turn()`, `arm_swing()`. Līdz 2,0 m/s tēls iet, no 2,8 m/s skrien.
- `scripts/character_pose.gd`: `foot_target()` ņem pēdas ceļu no `gait.gd` (agrāk — taisna līnija ar 60 % atbalstu jebkurā ātrumā); `pelvis_drop()` aprēķina, par cik jānolaiž iegurnis, lai kājas aizsniegtu soli neizstiepjoties; `legs()` pagriež pēdu (purngals uz augšu piezemējoties, uz leju atsperoties). Miera stāvoklī potīte ir modeļa pamatpozas vietā (`ankle_rest`).
- `scripts/art.gd`: jauna `gait_body()` — iegurņa šūpošanās un griešanās, krūšu pretgriešanās, rumpja noliekums; `animate()` to izsauc pirms ieroča novietošanas, ierocis un brīvās rokas seko krūtīm (`chest_shift`, `swing_l`, `swing_r`). Tēmējot noliekuma nav.
- `scripts/player.gd`, `scripts/guard.gd`, `scripts/replay.gd`: soļa fāze skaitās pēc `Gait.cycle()` un modelim nodod faktisko ātrumu (`gait_speed`). Spēlētājam ņem īsto ātrumu pēc sadursmēm — pret sienu atspiedies tēls vairs nesoļo uz vietas.
- Kustības ātrumi nav mainīti (3,3 m/s parasti, 5,2 m/s skrienot). 3,3 m/s cilvēkam ir viegls skrējiens, tāpēc parastā gaita tagad izskatās pēc viegla skrējiena, nevis sīkiem ātriem solīšiem.
- `tests/model_checks.gd`: 13 jaunas pārbaudes (soļa garums un biežums, pēdu neslīdēšana, kāju aizsniedzamība, iegurņa kustība, noliekums pēc ātruma) un mainīta taustiņa pārbaude.

## 0.38 — skats no tēla acīm

- `scripts/player.gd`: jauns mainīgais `first_person`; `set_first_person()` pārslēdz skatu, `eye_point()` aprēķina acu viduspunktu no modeļa skeleta (kauls `Head` un acu ābolu tīkli), `update_view()` šajā režīmā novieto kameras asi acīs (ar izlīdzināšanu pret soļu šūpošanos), paslēpj tēlu un rāda ieroci ar rokām nolaistu (`READY_RIFLE`, `READY_PISTOL`); tēmējot ierocis paceļas kā līdz šim. Skatu uz augšu šajā režīmā var pacelt līdz 1,1 rad (no aizmugures — 0,35). Cīniņā ar nazi un tvērienā skats uz laiku atgriežas aiz tēla.
- `scripts/settings.gd`: darbība `view` („Skats no acīm”), noklusētais taustiņš F; `scripts/game.gd`: tā pati darbība vadības uzrakstā.
- `scripts/pistol_model.gd`: `build()` samazina pistoļu materiālu metāliskumu līdz `METALLIC` 0,45 — pilnīgi metālisks tērauds apmākušās dienas gaismā izskatījās melns.
- `scripts/art.gd`, `pose_first_person_hands()`: rādītājpirksts pie pistoles ieliekts tāpat kā skatā no malas (0,30).
- `tests/model_checks.gd`: 8 jaunas pārbaudes (taustiņš, kamera acīs, acu augstums, nolaists ierocis, tēmēšana, guļus, pārslēgšana atpakaļ).

## 0.37 — lejupielādēti pistoļu modeļi

- `assets/models/p38.scn` un `tt33.scn` (blakus arī samazinātie `.glb`): lietotāja lejupielādētie Sketchfab modeļi, licence CC BY 4.0 — „Pistol Walther P38 (FREE)” (artyrlevitsky) un „TT-33 Tokarev (game ready)” (filiphak). Autori, saites un izmaiņas: `assets/models/PISTOLES-LICENCE.txt`.
- Sagatavošana: tekstūras samazinātas no 4096 uz 1024 punktiem (sākotnējie faili 115 MB un 50 MB; spēlē 10 MB un 6 MB); P38 materiāli pārvērsti no specular/glossiness uz metallic/roughness (sākotnējo failu Godot nespēja ielādēt); modeļi pagriezti ieroča telpā; TT-33 komplektā bijusī čaula un lode izņemtas. Skripts `tests/import_pistols.gd`.
- `scripts/pistol_model.gd` pārrakstīts: 0.36 paša būvētie modeļi izņemti, ielādē `.scn`; tēmēklis, grauds, spals un stobra gals izmērīti modeļos (konstante `KINDS`).
- P38 modelis ir īsais variants: garums 158 mm (standarta P38 ir 216 mm), grauds atrodas uz aizslēga. TT-33 — 200 mm.
- `scripts/art.gd`: `PISTOL_WRIST` pielāgots jaunajiem spaliem; tēmējot rādītājpirksts ir mēlītes aizsargā.
- Testi: konteinerā 568/568; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.37-tests-datora-linux.log`. Attēli: `parbaudes/0.37-pistolu-modeli.jpg`, `0.37-pistole.jpg`, `0.37-pistole-spele.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.36/`.

## 0.36 — pistoles un tēmēšana ar pistoli acu līmenī

- Jauns `scripts/pistol_model.gd`: Walther P38 un TT-33 uzbūvēti pēc īsto pistoļu izmēriem (P38: garums 216 mm, augstums 137 mm, stobrs 125 mm; TT-33: 194 / 134 / 116 mm) — aizslēgs, rāmis ar spalu, spala uzlikas, stobrs, mēlītes aizsargs, mēlīte, gailis, tēmēklis un grauds. Tie ir pēc izmēriem uzbūvēti modeļi, nevis lejupielādēti gatavi modeļi kā šautenēm. Agrākā pistole bija divi klucīši.
- `scripts/art.gd`, `weapon_model()`: kurjeram (kar98 komplekts) P38, pārējiem TT-33; meta `front_sight`, `rear_sight`, `grip_r`, `muzzle` nāk no modeļa.
- Tēmēšana: `scripts/aim_pose.gd`, jauna funkcija `apply_pistol()` — ķermenis ar labo plecu uz priekšu (`PISTOL_TURN`), labā roka izstiepta (`PISTOL_REACH` = 0,97 no rokas garuma), pistole pagriezta pa tēmēkļa–grauda līniju un nolikta tā, lai līnija iet caur labo aci; galva pagriezta uz mērķi. Agrāk pistole tēmējot bija krūšu augstumā.
- Tvēriens: `scripts/art.gd`, jauna funkcija `hold_pistol()` (konstante `PISTOL_WRIST`) — plauksta gar stobru, delna no labās puses pret spalu, pirksti aptver spalu, rādītājpirksts gar rāmi un saliecas šāviena brīdī; kreisā roka brīva gar sānu. 0.30 ieviestais šautenes tvēriens pistolei nederēja.
- Pirmās personas skats ar pistoli: `add_first_person_hands()` — īsta plauksta ar piedurkni (tikai labā roka) agrāko elipsoīdu vietā; `scripts/player.gd`, `update_view()` — izņemta pistoles augstuma labošana (−0,053), jo grauda augstumu tagad dod modelis.
- Pārbaudes `tests/model_checks.gd`: pistoles tips un izmērs, tēmēšana acu līmenī caur tēmēkļiem, izstiepta labā roka un brīva kreisā. Testi: konteinerā 568/568; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.36-tests-datora-linux.log`. Attēli: `parbaudes/0.36-pistole.jpg`, `0.36-pistole-spele.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.35/`.

## 0.35 — plāksnes jostas rajonā

- Cēlonis: iznīcinātāja modeļa tīklā `Uniform` (materiāls `Material.009` — soma un siksnas pie kreisā gurna) daļa virsotņu bija piesaistītas rokas kauliem (`LowerArm.L`, `UpperArm.L`), jo miera pozā plauksta karājas tām blakus. Paceļot roku tēmēšanai, šīs virsotnes aizstiepās līdzi un veidoja garas plāksnes.
- `scripts/model_fixes.gd`, jauna funkcija `detach_from_arms()` (konstante `ARM_REACH` = 0,11 m): svaru, kas pieder rokas kaulam, bet kura virsotne ir tālāk par 11 cm no šī kaula ass, pārdala pārējiem virsotnes kauliem vai rumpja kaulam pēc augstuma. Darbojas visiem tēliem un visiem tīkliem, izņemot plaukstas; izsaukums funkcijā `apply()` pirms pārējiem roku labojumiem.
- `scripts/aim_pose.gd`: rumpja pagrieziens (`CHEST_TURN`) sadalīts vienādi pa kauliem `Spine`, `Spine1`, `Chest` — agrāk viss pagrieziens bija vienā locītavā virs jostas un savērpa mēteli; `Spine1` pievienots kaulu sarakstam, ko poza katrā kadrā atiestata.
- Palikušais: īsie siksnu gali un somas siksna pie iznīcinātāja jostas ir paša modeļa ģeometrija (redzami arī miera pozā).
- Pārbaude `tests/model_checks.gd`: „nothing at the belt is tied to the arm bones”. Testi: konteinerā 559/559; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.35-tests-datora-linux.log`. Attēls `parbaudes/0.35-josta.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.34/`.

## 0.34 — rokas tālāk viena no otras, roku garums, vaigs pie laides

- Kreisās rokas tvēriens pārlikts uz priekšu: `scripts/art.gd`, funkcija `weapon_model()` — kar98 `grip_l` z = −0,28 (priekšloža pie tēmēkļa), Mosins z = −0,12 (priekšloža magazīnas priekšā), PPŠ `(0.006,-0.04,-0.29)` (zem stobra apvalka tieši diska magazīnas priekšā). 0.33 tvērieni bija pavilkti atpakaļ, jo roka neaizsniedzās.
- Cēlonis, kāpēc neaizsniedzās: modeļu rokas bija īsas — plecs–plaukstas locītava 0,26–0,29 no auguma (cilvēkam ap 0,31). `scripts/model_fixes.gd`, jauna funkcija `lengthen_arms()` un konstante `ARM_SHARE` = 0,31: augšdelmu un apakšdelmu vienmērīgi izstiepj gar kaulu asīm — pārvieto tīklu virsotnes (piedurknes, plaukstas, apsēji), kaulu miera vietas un ādas piesaistes; plaukstu izmērs nemainās. Kurjeram +18 %, iznīcinātājam +21 %, čekistam +6 %.
- Tēmēšanas stāja `scripts/aim_pose.gd`: rumpis vispirms pagriežas (`CHEST_TURN` = −0,6 rad, kreisais plecs uz priekšu) un tikai tad noliecas — agrāk pagrieziens pēc noliekšanās aizsvieda galvu sānis; kreisais plecs padots pretī priekšložai (`REACH_FORWARD`); galva sasvērta ar vaigu pie laides (`NECK_ROLL`, ne mazāk par `ROLL_RANGE.x`), laides gals sāniski nostājas atbilstoši (`POCKET_SIDE`); īkšķi tēmējot saliekti.
- Izmērīts tēmējot: attālums starp plaukstām gar ieroci 0,34 / 0,34 / 0,35 m (kurjers / iznīcinātājs / čekists); kreisais tvēriens pavilkts atpakaļ 0 / 5,6 / 0 cm; acs uz tēmēšanas līnijas 0,0 mm; acs 22–24 cm laides gala priekšā.
- Pārbaudes `tests/model_checks.gd`: „support hand holds the fore-end well ahead of the firing hand”, „arm from shoulder to wrist is 0.31 of the height”. Testi: konteinerā 556/556; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.34-tests-datora-linux.log`. Attēli: `parbaudes/0.34-rokas-temejot.jpg`, `0.34-spele.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.33/`.

## 0.33 — papildinājums 2026-11-11: sargu reakcija uz šāvienu no neredzamas vietas (demo misija)

- `scripts/squad.gd`: jauna funkcija `shot_estimate()` — līdz 40 m vai redzot šāvēju patruļa zina šāviena vietu precīzi, tālāk ar kļūdu 0,12 m uz katru metru (ne vairāk par 15 m). `hear_shot()` ziņo šo aptuveno vietu. Jauni stāvokļi `quiet`, `calm`, `shot_alert`.
- Ja šāvēju neviens neredz: sargi 45 s vēro šāviena vietu no aizsega, tad 35 s to pārmeklē (ja tā ir sētas aizsardzības joslā) un atgriežas maršrutā. Spēlētājs pa to laiku var atiet un pienākt no citas puses; šāvienu var izmantot uzmanības novēršanai. Jauns redzes kontakts atjauno kauju.
- `scripts/guard.gd`: jauna funkcija `blind_fire()` — pirmās 20 s pēc šāviena, šāvēju neredzot, sargs izšauj līdz 6 šāvieniem sāņus no pēdējās zināmās vietas (trāpa tikai nejauši). `take_damage()` vairs nenodod patruļai spēlētāja precīzo vietu, bet `shot_estimate()` rezultātu.
- Sargu munīcija tiek skaitīta: `scripts/guard.gd` — `ammo`, `ammo_capacity()` (PPŠ 142, šautene 60), `spend_round()`; katrs šāviens, arī neprecīzais, tērē patronu, un bez patronām sargs šaut nevar. `scripts/game.gd` atlikumu saglabā un ielādē (lauks `ammo`; vecākos saglabājumos tā nav — tad pilns krājums). Sargiem nav magazīnu maiņas un pārapgādes.
- Pavēlēs (`missions.json`) 4.a punktā pievienota pārapgāde un `roster.parapgade`: ir Stompakos, Āpuzniekos, Īlē, Čevera un Indāna–Grāvelsona bunkurā; citur tikai kritušo ieroči un patronas. Prasība M11 failā `assets/history/requirements/LASI-MANI.md`.
- Pavēlēs un `roster.mugursoma`: papildu munīcija mugursomā (puse no uzkabes normas) Stompakos, Kabilē, Zūros un Čevera grupai; prasība M12 ar lēmumiem: mugursomas noņemšana prasa laiku, poga N atver tās saturu, pārlādēšana no mugursomas ir divreiz ilgāka, mugursoma ietekmē ātrumu un troksni. Noņemšana un lietas paņemšana ilgst tikpat, cik pārlādēšana; ietilpība: 30 l un 20 kg (`roster.mugursoma.ietilpiba`). Pavēļu 4.b punktā un `roster.mugursoma.saturs_pec_ieroca` — mugursomas saturs ar svaru: papildu munīcija, pārtikas deva, pārsienamās paketes, blašķe, katliņš, telts pārklājs, zeķes, sīkumi, ziemā sega, binoklis.
- `tests/integration.gd`: 9 jaunas pārbaudes faila beigās. **Nav palaistas** — šajā sesijā nebija, ar ko palaist Godot; pārbaudīta tikai sintakse (gdparse).
- Iepriekšējās datnes: `rezerves-kopijas/pirms-savienu-reakcijas/`. Versijas numurs nav mainīts.

## 0.33 — tēmēšana: acs uz tēmēkļa un grauda līnijas, laide pret plecu

- `scripts/aim_pose.gd`, funkcija `apply()` pārrakstīta. Secība: (1) rumpis noliecas un pagriežas ar kreiso plecu uz priekšu (`SPINE_LEAN`, `CHEST_LEAN`, `CHEST_TURN`); (2) ierocis tiek pagriezts tā, lai līnija tēmēklis–grauds rāda uz priekšu; (3) laides gals nostājas pleca iedobē pleca locītavas priekšā (`POCKET`: 7 cm uz iekšu, 3 cm augšup, 7,5 cm uz priekšu); (4) augstuma starpību starp aci un līniju izlīdzina laides gala vieta uz pleca (`BUTT_SLIDE`) un pleca pacelšana (`SHRUG_MAX`); (5) kakls noliecas uz priekšu un sāniski, līdz labā acs ir uz līnijas (jauna funkcija `head_to()`, divi leņķi, Ņūtona soļi; robežas `LEAN_RANGE`, `ROLL_RANGE`).
- Agrāk ieroča vieta bija nemainīga (0,38 m tēla priekšā) neatkarīgi no ieroča garuma — Mosina laides gals atradās dziļi plecā; līniju rēķināja tikai caur graudu paralēli stobram.
- `scripts/art.gd`, konstante `AIM_POINTS` un funkcija `weapon_model()`: katram ierocim modelī izmērīts tēmēkļa iegriezums, grauds un laides gala vidus (meta `rear_sight`, `front_sight`, `butt`). Mosina `front_sight` no `assets/models/mosin.json` rādīja uz durkli (z = −0,90); īstais grauds ir pie z = −0,665.
- `scripts/art.gd`, `weapon_model()`: Mosina tvērieni pārlikti pēc modeļa — `grip_r` uz laides kakla (z = 0,28), `grip_l` priekšložā pie magazīnas (z = 0,03); kar98 `grip_l` pavirzīts 5 cm tuvāk aizslēgam, lai kreisā roka aizsniedzas.
- Izmērīts tēmējot: acs novirze no līnijas 0,0 mm visiem trim; laides gals 7,3–7,6 cm pleca locītavas priekšā; kakla noliece uz priekšu 14–24°, sāniski 1–11°.
- Pārbaudes: `tests/model_checks.gd` — „right eye is level with rear and front sight”, „stock butt rests against the front of the shoulder”; `tests/integration.gd` divas rindas pielāgotas (laides gala punkts no meta `butt`; acs uz līnijas caur tēmēkli un graudu). Testi: konteinerā 550/550; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.33-tests-datora-linux.log`. Attēli: `parbaudes/0.33-temesana.jpg`, `0.33-spele.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.32/`.

## 0.32 — galva tēmējot

- Cēlonis: `scripts/aim_pose.gd`, funkcija `apply()` galvas kaulu pārbīdīja par `(0.07,-0.12,0.02)` m — tēmējot galvas pamatne atradās ap 9 cm sānis un 4–5 cm zem kakla augšgala (galva „iegrimusi” plecā).
- Labojums: pārbīde izņemta. Galvu noliec kakls un galva pati — konstantes faila sākumā: `SPINE_LEAN`, `CHEST_LEAN`, `NECK_LEAN`, `NECK_ROLL`, `HEAD_LIFT`, `HEAD_ROLL`; galva sasveras pa labi ar vaigu pie laides. Labais plecs pacelts pie laides (`SHRUG`, kauls `Shoulder.R`). Ierocis tāpat kā līdz šim tiek pielikts pie labās acs.
- Mērījumi tēmējot (laides gals līdz pleca locītavai): kurjers 0,117 m, iznīcinātājs 0,155 m, čekists 0,120 m (0.31: 0,121 / 0,145 / 0,106 m — ar izmežģītu galvu).
- Pārbaudes `tests/model_checks.gd`: „aiming head stays on top of the neck” (kakla garums tēmējot = miera garums ±3 mm, galva virs kakla); siksnas pārbaude tēmējot tagad salīdzina ar ieroča augstumu. `tests/model_views.gd`: slēdzis `--aim`. Testi: konteinerā 544/544; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.32-tests-datora-linux.log`. Attēli: `parbaudes/0.32-temesanas-galva.jpg`, `0.32-spele.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.31/`.

## 0.31 — papildinājums 2026-11-11: pavēles ar pilnu savējo sastāvu, iesaukas, misijas atskaites dati

- Pavēlēs (`assets/history/missions.json`, lauks `order`) savējo spēku daļa pārrakstīta tā, kā to dotu pirms operācijas: katram kaujiniekam iesauka un ierocis, grupas un to uzdevumi, ieroču un munīcijas skaits, granātas, apģērbs, pārtika, medicīna, paroles un signāli. Kas avotos trūkst, ir izdomāts spēlei un uzskaitīts pielikumā „Kas pavēlē izdomāts spēlei”. Pavēlē lietotas tikai iesaukas; lielās vienībās — savas grupas dalībnieki un citu grupu komandieru iesaukas.
- Pretinieks pavēlē: „Zināms” (no avotiem) un „Pieņēmumi” (partizānu novērtējums pirms operācijas, izdomāts spēlei).
- Agrākais avotu saturs (vēsturiskā norise, dalībnieki ar īstajiem vārdiem, apģērba un bruņojuma pierādījumi) pārcelts uz pielikumiem; nekas nav izņemts.
- „Norādes spēlētājam”: spēlētājs ir ierindas kaujinieks un izvēlas tēlu no saraksta.
- `missions.json`: jauni lauki `roster` (sastāvs, ieroči, `izvelams`) un `debrief` (vēsturiskais iznākums salīdzināšanai misijas atskaitē).
- `assets/history/requirements/LASI-MANI.md`: prasības pavēles saturam un spēles mehānikām M1–M8 (tēla izvēle, turpināšana pēc nāves, granāta un degmaisījuma pudele, ieroču un patronu pacelšana, ieroči aiz muguras, TAB ieroču aplis, lēciens ar SPACE, misijas atskaite). Mehānikas spēles kodā vēl nav ieviestas.
- Snaiperšautene (Mauser 98k ar optiku; izdomāts spēlei, avotos tips nav minēts) pievienota Kliģenes novērotājam „Dzērvei” un Gostiņu Pļaviņu puses postenī „Krauklim” (tumsā šauj pa to automašīnu lukturiem, kuras neapstājas); Stompakos jau bija trīs.
- Prasībās pievienots M9 (šāviens no tāluma neatklāj šāvēja vietu; pretinieks šauj neprecīzi aptuvenā virzienā un meklē) un M10 (slēpnis kā uzdevums); slēpņa uzdevumi ierakstīti Kabiles un Kliģenes pavēlēs.
- Versijas numurs nav mainīts.

## 0.31 — ierocis siksnā, labā roka pāri laidei

- Labojums pret 0.30 (tur labā roka turēja laidi no apakšas): `scripts/art.gd`, funkcija `hold_grip()`, jauns parametrs `over` — nesot delna vērsta uz leju un guļ uz laides kakla no augšas (`OVER_STOCK` = 4 cm virs tvēriena punkta), pirksti pārliecas pāri laidei prom no ķermeņa. Izsaukums funkcijā `animate()` (mainīgais `slung`): spēkā, kamēr netēmē un neguļ; tēmējot paliek iepriekšējais tvēriens.
- Siksna: `scripts/art.gd`, jauna funkcija `update_sling()` un konstante `SLING_POINTS` (siksnas stiprinājumi katram ierocim: kar98, mosin, ppsh). Lente (2,8 cm) katrā kadrā tiek uzbūvēta mezglā `Sling`: nesot — no laides gala pāri labajam plecam, aiz kakla, pāri kreisajam plecam uz priekšložu; tēmējot un guļus — brīvi nokarājas zem ieroča. Pistolei un paslēptam ierocim siksnas nav.
- Pārbaudes `tests/model_checks.gd`: labā delna uz leju un locītava virs laides; siksnas gali pie stiprinājumiem un augšējais punkts virs kakla; tēmējot siksna zem kakla līmeņa. Testi: konteinerā 541/541; šī datora mapes datnes ar Linux Godot 4.7.2 — `parbaudes/0.31-tests-datora-linux.log`. Attēli: `parbaudes/0.31-siksna.jpg`, `0.31-spele.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.30/`.

## 0.30 — labā roka tur ieroci no apakšas

- `scripts/art.gd`, funkcija `hold_grip()`: labās plaukstas virzienu nosaka pleca vieta pret ieroci — pirksti iet zem laides kakla prom no pleca, delna vērsta augšup un balsta laidi no apakšas, locītava ir 2 cm zem tvēriena punkta. Agrāk plauksta bija vērsta gar ieroci ar delnu slīpi no sāniem un gāja cauri laidei.
- `scripts/art.gd`, funkcija `animate()`, pirkstu cikls: nesot garo ieroci, pirksti liecas ciešāk (posmu koeficienti 1,1 / 1,5 / 1,2), īkšķis pārliecas pāri laidei; mēlītes pirksts ir iztaisnots tikai tēmējot.
- Pārbaude `tests/model_checks.gd`: „right hand carries the stock from below” visiem trim tēliem. Testi: konteinerā 535/535; šī datora mapes datnes ar Linux Godot 4.7.2 — rezultāts `parbaudes/0.30-tests-datora-linux.log`. Attēls `parbaudes/0.30-laba-roka.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.29/`.

## 0.29 — papildinājums 2026-11-11: norādes spēlētājam un prasības misiju izveidei

- Misiju izvēlnē katras plānotās misijas apraksta sākumā jauns bloks „NORĀDES SPĒLĒTĀJAM”: loma, kas jāpanāk, kā rīkoties, no kā uzmanīties, gaisma un laikapstākļi, spēles mehānikas. Demo misijas aprakstam pievienotas norādes laukā `details`.
- Jauns: `project/assets/history/requirements/<id>.json` (10 misijas) un `LASI-MANI.md` — prasības misiju izveidei: loma, uzdevums, vieta, ieteiktais sākuma laiks (MSK un Unix), spēki, tēlu izskats, mērķi pa soļiem, ierobežojumi, vēsturiski vajadzīgie objekti, atvērtie jautājumi; kopīgās prasības un kods, kas pašlaik piesaistīts demo misijai. Spēle šos failus nelasa.
- `assets/history/missions.json`: lauks `requirements` ar ceļu uz prasību failu; `order` papildināts.
- `tests/integration.gd`: pavēles struktūras pārbaude sagaida arī bloku „NORĀDES SPĒLĒTĀJAM”; jauna pārbaude, ka prasību fails eksistē un ir derīgs.
- Pielikums „Norādes misijas būvei” (ar „Tēliem spēlē”) no izvēlnes izņemts — tas ir izstrādātājiem un paliek `requirements/<id>.json` (`buves_piezimes`, `telu_izskats.speles_teliem`) un `misiju-plani/MISIJU-PLANI.md`; izvēlnē pielikumi tagad ir A–E.
- Versijas numurs nav mainīts.

## 0.29 — uzšuve, smēķēšanas poza, pirmās personas rokas

- Kurjera mētelis: `assets/textures/characters26/partizans-coat.png` — aizgleznota vācu pakāpes uzšuve (gaiši zaļš trijstūris uz kreisās piedurknes; tekstūrā divās vietās: ap x 1780–2040, y 440–760 un x 1300–1440, y 1200–1370) un zaļā aproces uzšuve. Uzpleču zaļā apmale nav aiztikta.
- Smēķēšana: `scripts/smoking.gd`, funkcija `pose()` — labās plaukstas orientāciju aprēķina `art.hand_basis()` (pirksti uz mutes pusi un augšup, delna pret seju), plaukstas locītava atvirzīta tā, lai cigarete būtu starp rādītājpirkstu un vidējo pirkstu; kreisā plauksta tur sērkociņu kastīti delnā, nevis pie locītavas.
- Pirmās personas tēmēšana: `scripts/art.gd`, pirmās personas roku izveide funkcijā `weapon_model()` — `hands.position` mainīts no `(0,-1.5,0.15)` uz `(0,-1.64,0.46)`: pleci tagad ir kameras plaknē un zem acīm, nevis 31 cm kameras priekšā; piedurknes vairs nesākas ekrāna vidū.
- Pārbaudes `tests/model_checks.gd`: mētelī nav zaļo uzšuves pikseļu, smēķētāja delna vērsta pret seju, pirmās personas pleci nav kameras priekšā. Linux bez ekrāna: 532/532 (`parbaudes/0.29-tests-linux.log`). Šī datora mapes pašreizējās datnes (ar otras sesijas izmaiņām) ar Linux Godot 4.7.2 bez ekrāna: 569/569 (`parbaudes/0.29-tests-datora-linux.log`); `Testi.cmd` ar Windows Godot nav palaists, jo ekrāns bija bloķēts. Attēli: `parbaudes/0.29-uzsuve-un-temesana.jpg`, `0.29-smekesana.jpg`. Iepriekšējās datnes: `rezerves-kopijas/0.28/`.

## 0.28 — tēlu modeļu otrā kārta: kurjera augums, rokas, pakausis

- Kurjera augums 1,85 m: sākotnējais modelis bija 1,98 m (iznīcinātājs 1,74 m, čekists 1,66 m — nav mainīti). `scripts/model_fixes.gd`, konstante `HEIGHT`, funkcija `apply()` — mezglam `Body` uzliek vienmērīgu mērogu. Lai mērogs nebojātu pozas, vietās, kur ass vai bāze tika ņemta no skeleta pasaules bāzes, tā tagad tiek normalizēta: `scripts/aim_pose.gd` `turn()`, `scripts/art.gd` naža tvēriens un `align_aim_eye()` ass.
- Rokas tur ieroci: `scripts/art.gd` jaunas funkcijas `curl_finger()` (pirksts liecas ap asi „pirksta virziens × delnas normāle”, nevis ap kaula lokālo X) un `hand_basis()` (plaukstas kauls pagriezts tā, lai pirksti un delna rāda prasītajā virzienā katram modelim); `hold_grip()` un `scripts/aim_pose.gd` kreisās rokas delna vērsta uz augšu (tur ieroci no apakšas), labās — pret laides kaklu. `scripts/smoking.gd` pirksti liecas ar to pašu `curl_finger()`.
- Atbalsta rokas tvēriens: `scripts/art.gd` `reach_grip()` — ja kreisā roka līdz tvēriena punktam neaizsniedzas, punkts slīd pa ieroci uz aizslēga pusi (līdz 12 cm); nobīde glabājas skeleta meta `grip_slide_L`. `tests/integration.gd` trīs tvēriena pārbaudes (rindas ar `grip_slide_`) nobīdi ņem vērā.
- Pakausis: `model_fixes.gd` `smooth_normals()` sametina UV šuvi arī tur, kur abām šuves malām ir viens un tas pats u (šuve bija pāršķelta dažu milimetru platumā un izskatījās pēc tumšas četrstaru zvaigznes), aizver caurumus, kas mazāki par 2 cm, un pārrēķina normāles.
- `model_fixes.gd` `hide_neck_buttons()` paslēpj mēteļa pogu, kas čekistam karājās uz kakla virs apkakles; `slim_limbs()` ar `finger_factors()` sašaurina plaukstas un pirkstus (īkšķis 0,74, pārējie 0,70 no sākotnējā resnuma).
- Kurjera mētelis: jauna tekstūra `assets/textures/characters26/partizans-coat.png` (2048×2048) — aizgleznoti izstieptie siksnu traipi uz krūtīm un muguras; `model_fixes.gd` `retexture()` to uzliek materiālam `Material.003`. Ādas tekstūrām (`*-skin.png`) sānu josla aizpildīta ar spoguļotu ādu, nevis izplūdinājumu.
- Āda: `scripts/skin.gdshader` — reljefa perturbācija ierobežota (šuvēs vairs nerodas asi izciļņi), jauni parametri `tone` un `mottle`; `scripts/character_finish.gd` `HAND_TONE` pielīdzina plaukstu toni sejai.
- Pirmās personas tēmēšanas skats: `model_fixes.gd` `apply_first_person()` un `trim_shoulder()` — piedurknēm noņemta pleca daļa un nejauši plākšņi ar somas materiālu, kas aizsedza ekrāna malas; rokām tie paši labojumi kā tēlam. Izsaukums `scripts/art.gd`, pirmās personas roku izveide.
- Pārbaudes: `tests/model_checks.gd` (augums 1,85 m, sametināta šuve, poga, plaukstas orientācija, pirkstu liekšanās virziens, tīrā mēteļa tekstūra, pirmās personas piedurknes), `tests/quality_scene.gd` papildus uzņem tēmēšanas skatus. Linux bez ekrāna: 529/529 (`parbaudes/0.28-tests-linux.log`). Attēli: `parbaudes/0.28-rokas-un-augums.jpg`, `0.28-pakausis.jpg`, `0.28-spele.jpg`.
- Nav pārbaudīts uz šī datora: `Testi.cmd` un režīms „Augsta”. Smēķēšanas pozas plaukstas pagrieziens nav pārskatīts. Iepriekšējās datnes: `rezerves-kopijas/0.27/`.

## 0.27 — papildinājums 2026-11-11: misiju plāni pavēles struktūrā, soļu animācija, karšu izmērs

- Misiju izvēlnē katra plānotā misija sakārtota NATO piecu punktu pavēles struktūrā: 1. Situācija (darbības rajons, pretinieks, savējie spēki, pievienotie un atdalītie, civiliedzīvotāji), 2. Uzdevums, 3. Izpilde (iecere, darbības gaita pa soļiem, uzdevumi apakšvienībām, koordinējošie norādījumi), 4. Nodrošinājums, 5. Vadība un sakari; pārējais — pielikumos A–F. Iepriekšējais saturs saglabāts pilnībā.
- `assets/history/missions.json`: jauns lauks `order` (bloki `h1`, `h2`, `h3`, `text`, `image`, `steps`). Vecie lauki (`schemes`, `plan_text`, `sky`) paliek; izvēlne tos rāda tikai ierakstiem bez `order`.
- Jauns: `assets/history/steps/<id>-<k>.jpg` — izpildes soļu kadri (0 — sākuma stāvoklis; iepriekšējo soļu elementi bālāki).
- `scripts/mission_browser.gd`: pavēles bloku zīmēšana; soļu atskaņotājs (◀, ▶ Atskaņot/Pauze, ▶); kartes un grafiki nepārsniedz 62 % no loga augstuma; klikšķis atver attēlu pilnā izmērā ar ritināšanu, vilkšanu un tālummaiņu (Esc aizver).
- `assets/history/plans/<id>.json`: `pavele` (struktūra un soļi), taktiskajiem elementiem lauks `solis`.
- `tests/integration.gd`: 3 jaunas pārbaudes katrai vēsturiskajai misijai un 1 skatītājam.
- Iepriekšējās versijas: `rezerves-kopijas/pirms-paveles-strukturas/`.
- Versijas numurs nav mainīts.

## 0.27 — tēlu modeļu labojumi

`scripts/model_fixes.gd` ielādes brīdī labo sākotnējos modeļus (pašas `.scn` datnes nemainās): ādas tekstūrai aizpildīta melnā mala, kas pakausī veidoja melnu svītru (`assets/textures/characters26/`); sejas tīkla kakla pamatne savilkta, lai āda nespraustos cauri mēteļa pleciem; čekista formas cepure sašaurināta līdz galvas platumam un iecentrēta; iznīcinātāja žokejcepure uzbūvēta no jauna (sākotnējai cauri spīdēja galvvidus) ar jaunu nagu; partizāna cepure nolaista, tās nags uzbūvēts no jauna; partizāna piedurknes sašaurinātas ap kaulu asīm kopā ar piedurknes apsēju. Mīmikas formas un skeleta svari saglabāti. 18 jaunas pārbaudes (`tests/model_checks.gd`): 501/501 Linux bez grafikas. Attēli: `parbaudes/0.27-galvas.jpg`, `parbaudes/0.27-augumi.jpg`; apskatei no visām pusēm — `tests/model_views.gd`.

## 0.26 — papildinājums 2026-11-10: Saules un Mēness kustība, apģērbs un bruņojums

- Jauns: `project/assets/data/sky/<id>.json` (10 misiju vietas + `demo.json`) — Saules un Mēness tabulas ar 5 min soli, redzamais augstums ar refrakciju, notikumu brīži ar sekundes precizitāti.
- `scripts/weather.gd`: `load_site()`, `load_mission(id)`, `read_sky_table()`; `sample()` debess vērtības ņem no 5 min tabulas un papildus atdod `sun_alt_seen`, `moon_alt_seen`; Mēness fāzes interpolācija vairs nelūst pie 360°→0°. Sauli un Mēnesi zīmē redzamajā augstumā.
- `scripts/sky.gdshader`: jauns `moon_light_direction`; Mēness fāze un sirpja slīpums no Saules virziena. `moon_phase` parametrs paliek, bet zīmēšanā vairs netiek lietots.
- `tests/integration.gd`: 6 jaunas pārbaudes, kopā 483 (tabulas precizitāte, nezināma vieta, Īles saullēkts un Mēness riets, demo datu atjaunošana).
- `assets/history/missions.json`: laukā `plan_text` pievienota sadaļa „Apģērbs un bruņojums”, jauns lauks `sky_data`. `assets/history/plans/<id>.json`: `ekipejums`, `laiks.debess_tabula`.
- `misiju-plani/MISIJU-PLANI.md`: kopējais fons un sadaļa „Apģērbs un bruņojums” pie katras misijas.
- Iepriekšējās `weather.gd`, `sky.gdshader`, `integration.gd` versijas: `rezerves-kopijas/pirms-debess-tabulam/`.
- Versijas numurs nav mainīts.

## 0.26 — grafikas kvalitātes režīmi un tēlu materiāli

Divi grafikas kvalitātes režīmi: Zema (OpenGL, kā līdz šim) un Augsta (Forward+ ar SSAO, ādas zemvirsmas izkliedi, mīkstākām ēnām un SMAA). Izvēle iestatījumos; renderis pārslēdzas nākamajā palaišanā, un neveiksmes gadījumā spēle paliek Zemajā režīmā (`scripts/quality.gd`). Jauni tēlu materiāli abos režīmos: āda (`skin.gdshader`), acis (`eye.gdshader`), apģērbs, jostas un ieroči (`surface.gdshader`), auduma pūka (`cloth.gdshader`); visi lieto debess puslodes apgaismojumu, ko vada laikapstākļi (`scripts/character_finish.gd`). Mosin un PPŠ koka tonis pieskaņots apmākušai gaismai. Ceļa krāsa ņem vērā mitrumu. Ēnotāju krāsas Forward+ renderim pielāgo `scripts/shader_library.gd`, lai abi režīmi izskatītos vienādi. 44 jaunas pārbaudes (`tests/quality_checks.gd`): 477/477 Linux bez grafikas ar 0.25 misiju izvēlni. Salīdzinājuma attēli: `parbaudes/0.26-*.jpg`. Modeļu ģeometrija un tekstūras nav mainītas.

## 0.25 — papildinājums 2026-11-10 (2): vēsturiskās kartes, NATO apzīmējumi, laikapstākļi un debess

Misiju shēmas pārzīmētas ar NATO APP-6 apzīmējumiem uz padomju pēckara 1:25 000 un Latvijas armijas karšu pamatnes; izvēlne rāda visas misijas shēmas (`missions.json` lauks `schemes`) un Saules, Mēness un laikapstākļu grafiku (`sky`). Pievienoti stundu dati `assets/data/<id>.json` katrai misijai. `mission_browser.gd`: shēmu saraksts tiek veidots dinamiski. Pēc izmaiņām `Testi.cmd`: 433/433, izejas kods 0.


## 0.25 — papildinājums 2026-11-10: Misiju manevru shēmas

Misiju izvēlnē zem apraksta redzama manevru shēma un teksts „Spēku samērs / Norise” katrai no desmit plānotajām misijām (`missions.json` lauki `scheme`, `scheme2`, `scheme_caption`, `plan`, `plan_text`; `mission_browser.gd` — divi `TextureRect` un divi `Label`). Pievienoti plāni misiju būvei `assets/history/plans/` un apraksts `misiju-plani/MISIJU-PLANI.md`. Precizētas astoņu misiju koordinātas. Versijas numurs nav mainīts. Pēc izmaiņām palaists `Testi.cmd`: 433/433, izejas kods 0 (2026-11-10). Iepriekšējie faili: `rezerves-kopijas/pirms-misiju-shemam/`.


## 0.25

Demo misija atkal izvēlnes sākumā; vēsturiskās misijas hronoloģiski. Periodiska patruļas sasaukšanās ar četrām jaunām krievu replikām, atbildēm, kolēģu redzamības pārbaudi un meklēšanu pēc neatbildēšanas vai līķa pamanīšanas. Reakcija neiegūst slēptā spēlētāja koordinātas.


## 0.24.2

Visas misijas, ieskaitot demo, sakārtotas hronoloģiski. Spēlējamība un DEMO marķējums vairs nav atkarīgi no rindas numura. Datumu intervāliem izmanto sākuma datumu, mēneša notikumam saglabāta mēneša precizitāte.


## 0.24.1

Vārnas efekts aizstāts ar lietotāja iesūtīto ierakstu (0,85–7,65 s), mono PCM 44,1 kHz. Saglabāts ieraksta augstums un ātrums; īsi skaņas sākuma/beigu aptumšojumi novērš klikšķus.

## 0.24

Labota beigu izvēlnes ievade, nodalīta nāve un aizturēšana, necaurspīdīgi iestatījumi, meža turpinājums aiz robežas, vienots versijas numurs, funkcionāli skriptu nosaukumi. Attēlu uzņemšana nodalīta no spēles vadības. Spēlētāja ZIP neietver rediģējamos modeļu/audio avotus.

## Iepriekšējo versiju piezīmes (vēsturiskas, nav pašreizējā vadības instrukcija)

# Mežabrāļi — Slepenais kurjers · 0.23.1

Spēlējama Windows x64 versija. Kuldīgas apkārtne, 1948. gada 10. novembris, sākums 08:00 UTC. Vietējais sižets un karte ir izdomāti; laikapstākļiem un debesu pozīcijām izmantoti šī datuma dati.

## Jauns 0.23.1 — laiks un skaņas attālums

Jauna un atsākta misija sākas ar laika ātrumu 1×. Ielādējot saglabājumu, saglabājas tajā izvēlētais ātrums.
Sargu komandas dzirdamas līdz 45 m, suņa riešana līdz 180 m. Skaņa ar attālumu pakāpeniski samazinās. Rūcieni dzirdami līdz 30 m, smilkstēšana līdz 22 m. Tālās komandas neatklāj sevi ar subtitriem. Tie paši skaņas attālumi attiecas uz ieraksta skatīšanos.

## Jauns 0.23 — teksturēts dzīvnieka modelis

Iepriekšējo ģeometrisko stirnu aizstāj lejupielādēts Grab3D CC0 modelis ar kažoka tekstūru. Avots: https://grab3d.com/models/animals/deer/
Oriģināls ir baltastes briedis, nevis stirna. Demo pielāgojumā noņemti ragi, saīsināta aste un purns, mainītas proporcijas. Tas nav zooloģiski precīzs stirnas skenējums. Avota autors norāda AI-assisted izcelsmi.
Izveidots 16 kaulu skelets un miera, iešanas un bēgšanas animācijas. Tās lieto spēles dzīvnieki; saglabājas izbīļa uzvedība, saglabāšana un ierakstu atskaņošana. Animācijas ir pašu veidotas, nevis kustību ieraksts. Jaunajam modelim vēl nav individuālas nagu pielāgošanas reljefam.
Priekšskatījums: parbaudes/stirnu-animacija.mp4 un .gif. Pilnā pārbaude: 398/398. Izslēdzoties paliek 5 ObjectDB resursu atbrīvošanas brīdinājumi; skriptu kļūdu nav.

## Jauns 0.22 — stirnu kustība un tēmēšanas integrācija

Stirnām ir jauna ķermeņa forma, īsākas ausis, ziemas apmatojuma materiāls, dalīti nagi un četras trīs posmu kājas. Mierīgi pārvietojas 1,2 m/s ar četru soļu ritmu; izbīlī paātrinās līdz 7 m/s, pāriet lēcienveida bēgšanā. Atbalsta laikā nags paliek savā pasaules pozīcijā. Kustas ķermenis, kakls, galva un ausis. Kāju atbalsts pielāgojas reljefam. Tas ir paša veidots procedurāls demo modelis un animācija, nevis fotoreālistisks skenējums vai kustību ieraksts.

Saglabājas kustības fāze un ātrums; ierakstu skatīšanā atjaunojas un interpolējas arī stirnu kustība. Vecie saglabājumi joprojām tiek pieņemti. Priekšskatījumi: `parbaudes/stirnu-animacija.gif` un `.mp4`.

Pārstrādātā tēmēšana integrēta visiem trim tēliem stāvus un pietupienā. Rāpus poza izmanto iepriekšējo animāciju. Esc un tastatūras Pause aptur/atsāk spēli; ierakstā aptur/atsāk atskaņošanu, to neaizverot. Pilnā pārbaude: 398/398.

## Jauns 0.22 — izvēlnes dziesma, ieplecošana un distance

Lietotāja pievienotā Vilku dziesma “Bunkurs 13” skan ielādē un izvēlnēs, atkārtojas pēc beigām un apklust misijas laikā. Atgriežoties izvēlnē, turpina no tās pašas vietas. Iestatījumos ir atsevišķs “Izvēlnes mūzika” skaļums.

Tēmējot galva vairs netiek stiepta gar ieroča asi. Ieroča, pleca un abu plaukstu novietojums pielāgots acs līnijai; kakla pārvietošana ierobežota līdz 3,5 cm. Visu trīs tēlu veidu pozas pārbaudītas atsevišķi. Tās joprojām ir procedurālas prototipa animācijas.

Spēlētājs un dzīvie sargi fiziski saduras. Sargi samazina tuvošanos 1,5 m attālumā un cenšas atkāpties, kad distance kļūst mazāka par 1,25 m. Arī bunkura sakarniekam ir ķermeņa sadursme. Šaurās vietās iespējams īslaicīgs kustības sastrēgums.

## Jauns 0.21 — pusnogāzti koki

Mežā izklaidus pievienoti 12 pusnogāzti koki: seši balstās pret īstiem blakus augošiem stumbriem, sešus virs zemes notur pašu resnie, sazarotie zari. Redzami lūzuma celmi, šķembas un kaili zari. Divi piemēri izvietoti tuvāk ceļam no misijas sākuma uz bunkuru; pārējie izklaidus mežā, vismaz 55 m cits no cita.

Stumbriem un balsta zariem ir sadursmes; zemie šķēršļi iekļauti patruļu navigācijā. Balsta zari pieskaras reljefam. Izvietojums nešķērso ceļu, dīķi un ēku ieejas; galvenie stumbri neiet cauri nejaušiem blakus kokiem. Tās ir statiskas ainavas detaļas. Saglabājumi un iepriekšējās mehānikas paliek saderīgi.

382 automatizētas pārbaudes un abu koku tipu grafiska pārbaude; attēli `parbaudes/leaning21-0.png` un `parbaudes/leaning21-1.png`.

## Jauns 0.20 — kritušo tēlu poza, skatiens un brīvā kamera

Kritušajiem tēliem vairs nepiemēro tēmēšanas galvas korekciju. Iepriekš saglabāts COVER/CHALLENGE stāvoklis varēja pārvietot kritušā sarga galvu vairāk nekā metru prom no guļošā ķermeņa. Labojums darbojas dzīvajā spēlē un veco ierakstu atskaņošanā. Acs piesaistes koordināta tiek iegūta modeļa sākotnējā skeleta koordinātu sistēmā.

Sargu pamanīšana un palīgsektora virziens izmanto galvas skeleta faktisko pagriezienu; sarga kamera ierakstā atrodas pie galvas un skatās tās virzienā. Sektori tiek atjaunināti arī ieraksta atskaņošanā. Kritušajiem sargiem sektori nerādās.

**Brīvā kamera ierakstā:** WASD — pārvietoties, Q/E — lejup/augšup, pele — grozīt skatienu. Peles poga nav jātur. Shift paātrina kustību. **Tab** pārslēdz starp kameras vadību un brīvu kursoru laika joslai/pogām. Esc beidz skatīšanos. Citā kameras režīmā kursors atkal ir brīvs. Šī vadība aizstāj agrāko labās peles pogas turēšanu.

375 automatizētas pārbaudes, īsti krituša tēla un pagrieztas galvas attēli, kā arī esošā 2536 kadru ieraksta pārbaude ar grafisku atskaņošanu un tastatūras/peles ievadi bez peles pogas. Saglabātas 0.19 apsardzes robežas un 0.18 dzīvnieku novēršanas mehānikas.

## Jauns 0.19 — objekta apsardze un ieraksta ielādes labojums

Sargi sargā lauku sētu: navigācijas mērķi un kustība ierobežoti ar 100 m horizontālu rādiusu ap sētas misijas punktu. Ja pēdējā zināmā pretinieka vieta ir ārpus šīs teritorijas, kaujas grupa atgriežas aizsargāt māju; meklējošie sargi atgriežas patrulēšanas maršrutā. Robežas ietvaros saglabājas piesegšana, meklēšana un reakcija uz suņa riešanu.

Suns var atkāpties no saimnieka aptuveni 25 m, bet paliek arī sētas 100 m apsardzes teritorijā. Ja mērķis iziet no šīm robežām, suns pārtrauc vajāšanu un atgriežas pie saimnieka. Satvēriens ārpus robežas tiek atlaists. Ja saimnieks kritis, suns turas pie tuvākā dzīvā sarga vai sētas. Ārpus robežām dzirdēts vai saosts mērķis joprojām var izraisīt riešanu, bet ne neierobežotu dzīšanos pakaļ.

Izlabota veco ierakstu ielāde: smēķēšanas taimeris vienā simulācijas solī varēja kļūt nedaudz negatīvs, un pārāk stingra pārbaude noraidīja visu derīgo ierakstu. Jaunā versija pieņem šādu vecā formāta vērtību un atskaņošanā to normalizē; jaunajos ierakstos šis taimeris vairs nekļūst negatīvs. Lietotāja oriģinālie ieraksti netiek pārrakstīti. Pārbaudīts reālais 2536 kadru ieraksts, ielāde, pārlēkšana laikā un atgriešanās misijā. Ierakstu logam necaurspīdīgs fons un ietilpīgs paziņojums.

367 automatizētas pārbaudes; atsevišķa reālā ieraksta grafiska pārbaude. Veco ierakstu ceļi paliek tieši ierakstītie: jaunie apsardzes ierobežojumi maina dzīvo spēli, ne vēsturisko ieraksta saturu.

## Jauns 0.18 — suņa brīdinājums un uzbrukuma rūciens

Riešanai izmantoti trīs fragmenti no lietotāja pievienotā lielā suņa video. Suns rej, kad tālumā dzird vai saož spēlētāju vai stirnas, kā arī sadzird spēles vilku kaukšanu. Visos trīs gadījumos riešana ir vienāda un tuvumā esošie sargi sāk pārbaudīt suņa norādīto virzienu. Viņi nezina, vai cēlonis ir spēlētājs, stirnas vai vilki; dzīvnieki tādējādi var novērst patruļas uzmanību. Riešana norāda tuvāko meklēšanas vietu suņa virzienā, ne slēptā spēlētāja īsto pozīciju.

Kad suns ierauga spēlētāju, tas uzbrūk ar rūcienu, pārtraucot riešanas audio. Rūciens neatkārtojas katrā kadrā; ieķeroties tas turpinās, ievainojuma smilksts to pārtrauc. Zaudējot redzamību, suns atgriežas pēdu meklēšanā. Vilku kaukšana nepārtrauc jau sāktu uzbrukumu vai satvērienu. Dzirdi un ožu ietekmē vējš; skaņas izslēgšana spēlētājam nemaina suņa uztveri.

357 automatizētas pārbaudes, atsevišķa audio pārklāšanās pārbaude, grafiskā palaišana un svaigi izpakota arhīva testēšana. Ierakstu formāts paliek saderīgs ar 0.17. Visas iepriekšējās iespējas saglabātas.

## Jauns 0.17 — ieroči, novērošana, iestatījumi un ieraksti

- **0** — bez ieroča; **1** — nazis; **2** — pistole, ja tā ir inventārā; **3** — šautene. Misiju sāk ar šauteni. Demo inventārā sākumā ir arī pistole. Šautene redzama aiz muguras, kamēr izvēlēts cits ierocis vai tukšas rokas. Bunkura sakarniekam pistole makstī pie labā sāna.
- Kartē parādās tikai vizuāli pamanīti sargi: skats ekrānā, attālums līdz 85 m un neaizsegta redzes līnija no spēlētāja acīm. Zaudējot redzamību, blāvais punkts paliek pēdējā redzētajā vietā. Nekad neredzēti sargi netiek atklāti. Redzēto vietu vēsture saglabājas spēles saglabājumā.
- Izvēlies nazi un tuvojies sargam no aizmugures. Uzbrukums ar šaušanas pogu darbojas līdz 1,7 m, ja starp tēliem nav šķēršļa. Trieciens nogalina animācijas laikā, ne uzreiz pēc pogas nospiešanas. Sunim klusu naža uzbrukumu veikt nevar; tas tuvumā atklāj spēlētāju. Suņa satvēriena naža mehānika saglabāta.
- Neredzams un nedzirdams spēlētājs neatjaunina sargu mērķa atrašanās vietu. Patruļa turpina reaģēt uz pēdējo redzēto vai sadzirdēto vietu; suns joprojām izmanto dzirdi un ožu.
- Smēķēšanas sākumā redzama sērkociņu kastīte, sērkociņš un liesmiņa; vēlāk cigarete periodiski paliek mutē, atbrīvojot roku ierocim. Apdraudējums pārtrauc smēķēšanu.
- **Iestatījumi** pieejami misiju un pauzes izvēlnē: darbību taustiņi/peles pogas, kopējais skaļums, efekti, balsis, meža skaņas, 1280×720/1600×900/1920×1080, pilnekrāns, vertikālā sinhronizācija, peles jutība un skata leņķis. Izvēlies “Saglabāt un aizvērt”, lai saglabātu nākamajai palaišanai. Vienas pogas piešķiršana vairākām darbībām tiek noraidīta. Esc atceļ pogas maiņu. Brīvās ieraksta kameras vadība ir atsevišķa un fiksēta.

### Spēles ieraksts

1. Pauzes izvēlnē izvēlies **Sākt / apturēt ierakstu**, tad turpini misiju. HUD rāda ieraksta laiku.
2. Ar to pašu pogu apturi un saglabā ierakstu. **Skatīties ierakstus** pauzes izvēlnē vai **Ieraksti** misiju izvēlnē atver ierakstu sarakstu.
3. Atskaņotājā izvēlies spēlētāja acis, jebkura no trīs sargiem acis vai brīvo kameru. Laika josla ļauj pārlēkt uz citu brīdi; ātrumi 0,5×, 1×, 2× un 4×.
4. Brīvā kamera: turi labo peles pogu, WASD — pārvietoties, Q/E — lejup/augšup, Shift — ātrāk. “Beigt skatīties” atjauno turpināmo misiju un atgriež pauzē.

Tas ir šīs versijas spēles stāvokļu ieraksts, **ne MP4 video**. Ieraksta tēlu stāvokļus 10 reizes sekundē, ieročus, smēķēšanu, durvis, stiklus, laikapstākļus, stirnu stāvokļus, šāvienu trajektorijas un telpiskos skaņu notikumus. Starp kadriem pozīcijas interpolē. Maksimums 30 reāllaika minūtes vienā ierakstā; pie limita tas saglabājas automātiski. Pagaidām netiek ierakstītas katra pirksta kaula transformācijas, visi pārejošie daļiņu efekti un pēdu vēsture; animācijas atjauno no saglabātā stāvokļa. Pārejas starp ieraksta kadriem nav video precizitātē. Brīvā kamera var šķērsot objektus. Ierakstu savietojamība paredzēta 0.17 versijai; viena demo karte.

Ieraksti: `%APPDATA%/Godot/app_userdata/Mežabrāļi — Slepenais kurjers/ieraksti/`; iestatījumi tajā pašā spēles datu mapē `iestatijumi.cfg`. Lietotāja spēles saglabājums netiek pārrakstīts, skatoties ierakstu. Spēles aizvēršana ar loga vai izvēlnes pogu saglabā aktīvo ierakstu; piespiedu procesa pārtraukšana to negarantē.

Pārbaudes: 344 automatizēti testi, Godot importa un grafiskās palaišanas pārbaude, iestatījumu pogas pārsaistīšana caur loga ievadi un izpakotā ZIP atkārtota testēšana. Attēli un žurnāli mapē `parbaudes/`. Šī joprojām ir demo/prototipa versija, ne fotoreālistiska gala spēle.

## Jauns 0.16 — vārna un smēķēšanas pauzes

Vārnas ķērcienam izvēlas tuvējā meža koka atrašanās vietu, ne patvaļīgu punktu ap spēlētāju. Dienā starp iespējamiem ķērcieniem ir 65–140 reāllaika sekundes; naktī ķērciens neskan. Pauze un skaņas izslēgšana aptur taimeri.

Mierīga patruļa reizēm apstājas 10–15 sekundes smēķēt. Redzama cigarete, kvēlojošs gals, rokas pacelšana pie mutes un viegli dūmi vēja virzienā. Ieroci tur kreisā roka. Apsargi nesāk smēķēt meklēšanas vai kaujas laikā; pamanīts/sadzirdēts apdraudējums un ievainojums pārtrauc pauzi. Starp pauzēm parasti paiet 90–180 reāllaika sekundes; sākuma laiki apsargiem atšķiras. Tā ir kosmētiska animācija: pēc ielādes konkrētā smēķēšanas fāze netiek atjaunota.

304 automātiskās pārbaudes. Smēķēšanas animācijas īsts Godot ieraksts: parbaudes/smekesana16.gif.

## Jauns 0.15 — vējš, lauku sēta un meža dzīvnieki

- Visās 11 misiju izvēlnes sadaļās teksts, attēls un karte pieejami pašā izvēlnē bez ārēju saišu atvēršanas. Zūriem, Gostiņiem un Indāna–Grāvelsona grupai pievienotas skaidri apzīmētas mūsdienu piemiņas vietu fotogrāfijas; tās nav vēsturisku kauju vai grupu foto. Vēstures avoti un attēlu izcelsme saglabāta MISIJU-AVOTI.md.
- Spēles skatā vairs nav meteo datu avota saites vai ERA5 uzraksta. Rāda vēju NO debespuses un ātrumu m/s. Virziens papildināts no tā paša datuma ERA5 datiem. Skaņas un ožas ietekme ir spēles mehānika, ne pilna atmosfēras akustikas simulācija: pa vējam dzird tālāk un suns saož ievērojami tālāk, pret vēju mazāk. Ožas atklājums izraisa riešanu un patruļas meklēšanu. Arī šāvienu dzirdamības attālumu ietekmē vējš.
- Jaunas misijas sākums aptuveni 152 m no lauku mājas. Agrāk saglabāto spēļu pozīcijas netiek pārvietotas.
- Mežā vairāk garu kritalu un nolauztu stumbeņu; tie papildina esošo meža veģetāciju.
- Lauku sētai ir kūts un pirts pie dīķa ar atveramām durvīm. Noņemts nosaukums virs mājas. Mājas krāsns un dūmvads atrodas zem ārējā skursteņa; virtuves zona, guļamtelpa, gulta, skapis, plaukti, krēsli un galdi.
- Četri sānu logi ir reālas ailes, redzamas gan ārpusē, gan iekšpusē. Lode izsit stiklu un turpina ceļu; iespējams šaut abos virzienos. Stiklu stāvoklis saglabājas saglabājumā.
- Tēmēšanas poza pielāgota tēla augumam: pacelts plecs un galva pieliekta pie ieroča; acs sakrīt ar grauda līniju. Pārbaudīts arī abu roku satvēriens un laide pie pleca.
- Katru SPĒLES stundu pa mežu dodas četru stirnu bariņš. Tās bēg, ieraugot cilvēku vai dzīvu suni, un novirzās prom no lauku sētas. Suns tuvumā rej un seko stirnām; spēlētāja atklāšanai ir prioritāte. Dzīvnieku pozīcijas saglabājas. Stirnām ir vienkārši oriģināli 3D modeļi ar kāju animāciju, ne fotoreālistiski gala modeļi.
- Naktī katru spēles stundu atskan aptuveni 9 sekunžu vilku kaukšanas ieraksts; dienā tas neskan. Stundas notikums netiek atkārtots katrā kadrā. Vilku 3D tēli nav pievienoti.
- Šāvienam redzams gaišs telpisks uzplaiksnījums pie stobra un spēcīgāka īslaicīga gaisma.

Pārbaudīts: 297 automātiskas pārbaudes, Godot projekta imports un īsti spēles attēli. Avoti, Blender faili un Windows palaišanas vide ir arhīvā. Izpako jaunā mapē un palaid Spelet.cmd. Vecākie v8 saglabājumi ar divām durvīm joprojām tiek pieņemti; jaunās durvis un stikli tad sākas aizvērti/nesaplēsti.

Vizuālā apdare joprojām ir prototipa līmenī. Telpas un stirnas nav fotoreālistiska gala grafika; stundas režīms ir apzināti izvēlēta spēles uzvedība, ne apgalvojums par dzīvnieku precīzu dabisko diennakts ritmu.

## Jauns 0.14 — ieroča nešana un ieplecošana

Stāvus un pietupienā netēmējot šauteni tur šķērsām ķermeņa priekšā. Tēmējot tā pakāpeniski pagriežas uz priekšu un laide nonāk pie labā pleca. Ķermeņa augšdaļa pagriežas, ļaujot kreisajai rokai sasniegt pastobri. Atlaidot tēmēšanu, ierocis atgriežas nešanas pozā. Tas attiecas uz spēlētāju un abu tipu apsargiem. Rāpus saglabāta zemā ieroča poza; pistolei atsevišķa nolaista poza, bez šautenes ieplecošanas. Pirmās personas tēmēklis saglabāts.

276 automātiskas pārbaudes, tostarp visu trīs tēlu ieroča virziens, abas plaukstas abās pozās un laides tuvums plecam. Reāla Godot pārejas demonstrācija: `parbaudes/ieroca-pozas14.gif`.

## Jauns 0.13 — tēlu un animāciju pārstrāde

Palaid `Spelet.cmd`. Windows palaišanas vide un rediģējams Godot projekts ir komplektā. Izpako jaunā mapē; iepriekšējos saglabājumus šī versija nepārdēvē.

- Trīs atšķirīgas, oriģināli ģenerētas ādas tekstūras ar porām, lūpām, uzacīm, rugājiem un vecuma pazīmēm. Tās ir izdomātu tēlu materiāli, nevis vēsturisku cilvēku fotogrāfijas.
- Pārstrādāts sejas UV izklājums, gludāka sejas ģeometrija (vairāk nekā 27 tūkstoši virsotņu katrai sejai), saglabātas sešas mīmikas deformācijas un mirkšķināšana. Atsevišķi acu āboli, varavīksnenes un zīlītes.
- Atjaunotas oriģinālās apģērba tekstūras pilnā izšķirtspējā, auduma mikrostruktūra, telpiskas pogas, gludākas plaukstas un cepures. Pirmās personas šautenes skatā īstās skeletētās modeļa piedurknes.
- Analītiska roku un kāju locītavu vadība ar noteiktu elkoņa/ceļa saliekšanās virzienu. Atšķirīgi soļi uz priekšu, atpakaļ un sāniski. Mēteļa apakšmalas svari pārdalīti starp iegurni un augšstilbiem.
- Pakāpeniska ķermeņa, ieroča, galvas un potīšu pāreja rāpus un atpakaļ. Pārlādējot labā roka sniedzas pie munīcijas un ieroča aizslēga. Sprūda un satvēriena pirksti animēti.
- Saglabāta aizsardzība ar nazi pietupienā un rāpus; pārbaudīts naža vēziena augstums un asmens virziens.

Pārbaudes un reāli Godot attēli ir mapē `parbaudes`; kustību demonstrācija `animacijas13.gif`. Blender avoti ir `modelu-avoti/v13`. Ģenerēšanas režīms un uzvednes: `modelu-avoti/v13/TEKSTURU-UZVEDNES.md`.

Precīzs kvalitātes statuss: šis ir reāls grafikas un kustību uzlabojums, taču nav godīgi to nosaukt par pilnībā fotoreālistiskiem gala tēliem. Apģērba siluets un dažas deformācijas joprojām atklāj sākotnējā modeļa ierobežojumus; acīm nav pilna mitrās radzenes modeļa, nav kustību uztveršanas ierakstu, auduma fizikas vai visu pozu sadursmju risinājuma. Rāpus tuvcīņā iespējama ķermeņu pārklāšanās. Automātiskie testi apliecina uzskaitītos darbības nosacījumus, nevis māksliniecisku gala kvalitāti. Zemāk saglabāta iepriekšējo versiju izmaiņu vēsture.

## Jauns 0.12 — misiju izvēlne, titulbilde un tēlu apdare

Palaid `Spelet.cmd`. Atveras 11 misiju izvēlne. Tikai “Slepenais kurjers” ir spēlējama demo misija; pārējās desmit ir apskatāmi vēsturisku misiju pieteikumi, nevis gatavi līmeņi. Izvēlies ierakstu kreisajā pusē. Aprakstu var ritināt; avotu un kartes saites atver pārlūkā. Iebūvētā karte, foto un apraksti darbojas bez interneta. No spēles: Esc → Misiju izvēlne. Atkārtota demo palaišana sāk jaunu misiju; saglabājumu ielādei ir atsevišķa poga.

Ielādes laikā redzama Kabiles grupas vēsturiskā nometnes fotogrāfija ar spēles nosaukumu. Smagā meža izveide notiek pēc titulbildes parādīšanas. Posma indikators nav precīzs atlikušā laika aprēķins; pasaules izveides laikā tas var īslaicīgi nekustēties.

Tēli:
- Laide pārvirzīta gar ķermeņa ārpusi; roku ķēdē iesaistīts arī plecs. Pārbaudīta visu trīs tēlu laides pozīcija stāvus un pietupienā, saglabāti abu roku satvēriena testi.
- Sejām pievienotas uzacis, lūpu tonējums, vieglas acu dobuma ēnas, ādas mikrotonis un bārdas rugāji. Apdare piesaistīta sākotnējā modeļa koordinātām un saglabā sejas deformācijas.
- Acīm, ādai un vilnas audumam koriģēts spīdums. Cepurei auduma virsma un izšuvuma punkti, kas kustas līdzi galvai.
- Mirkšķināšana darbojas arī stāvot. Mīmika mainās tēmējot un cīnoties. Sprūda pirksts reaģē uz šāvienu; naža satvēriens un pārlādes pirkstu poza atšķiras.
- Šautenes pirmās personas skatā izmantotas skeletētas plaukstas un pirksti. Rokas pārvietotas zem tēmēšanas līnijas.
- Pietupiena pēdām pievienota soļu kustība. Rāpus ķermenis pārvietots atbilstošāk sadursmes kapsulai un koriģēta galvas poza. Cīņā rāpus suns pazemina satvēriena punktu un naža vēziens iet pa augšup vērstu loku. Spēlētāju piespiedu kārtā nepieceļ.

Statuss: tā joprojām ir uzlabota prototipa grafika, nevis pabeigti fotoreālistiski gala tēli. Seju skulptūrai, acu/plakstiņu ģeometrijai, mēteļa deformācijām un pilnībā dabiskām zemo pozu pārejām vēl vajag mākslinieka apdari. Nav pilna kustību uztveršanas animāciju komplekta. Pārbaudes apliecina konkrētus darbības nosacījumus, nevis visu iespējamo pozu savstarpējās sadursmes.

Vēsture: pievienoti septiņi dažādi arhīva attēli. Stompakiem un Īlei ir komandieru portreti, nevis grupas kaujas foto. Zūru, Gostiņu un Indāna–Grāvelsona grupu foto vēl nav pievienoti; tukšās vietas ir skaidri atzīmētas. Kartes punkti rāda aptuvenu apkārtni, ne rekonstruētas kaujas pozīcijas. Skatīt `MISIJU-AVOTI.md`.

0.10/0.11 saglabājumi saglabā savietojamību (`kurjers_v8.json`). Jaunais arhīvs jāizpako atsevišķā mapē. Loga virsrakstā ir 0.12.

## Jauns 0.11 — tēmēšana, PPŠ kārtas un apmākušā meža gaisma

- Pārveidots šautenes mērķēšanas skats. Aizmugures V veida robs un priekšējā grauda galotne tagad atrodas uz vienas skata līnijas ar šāviena staru; šautene pagriezta atbilstoši šai līnijai. Iepriekš ierocis tika pārbīdīts tikai pēc priekšējā elementa, tādēļ aizslēgs/aizmugure aizsedza tēmēšanu. Mērķē ar grauda galotni roba vidū. Labā peles poga — tēmēt, kreisā — šaut.
- Visi uzraksti un jautājuma/izsaukuma zīmes virs ienaidniekiem noņemti. Pavēles paliek balsī un subtitros; V diagnostiskie redzes sektori paliek atsevišķi ieslēdzami.
- PPŠ bruņotie sargi šauj trīs patronu īsām kārtām: 0,09 s starp šāvieniem un 1,4 s pauze pēc kārtas. Katra lode ir atsevišķs trāpījuma aprēķins/skaņa. Redzamības zudums, siena, nāve vai pārskrējiens pārtrauc kārtu. Šauteņu sargi saglabā atsevišķus šāvienus. PPŠ šāviena skaņa vēl ir sintezēts spēles efekts.
- Suņa smilkstēšanu aizstāj trīs 1,15 s fragmenti no lietotāja iesniegtā puppy crying.mp4 (sākumi 0,8 / 4,8 / 6,0 s). Apgrieztas malas, filtrēts zemfrekvences troksnis, regulēts skaļums. Trāpījums pārtrauc riešanu/rūkšanu un iepriekšējo smilkstu; varianti mainās secīgi. Smilksts nav bezgalīga cilpa.
- Apmākušā laikā vairs nav tiešās Saules gaismas arī pie daļēji augsta mākoņu seguma (>=55%). Atslēgti debesu spoguļatspīdumi uz slapjām virsmām, samazināts skuju spīdums un miglas pašgaismas spožums. Saglabājas izkliedēts debess apgaismojums. Debesu atspīdumu karte atjaunojas dinamiski, sākuma stāvoklis vairs nesatur saules disku.

201/201 automatizēta pārbaude: abu tēmēkļa punktu projekcija un trāpījums centrētā mērķī, kārtas garums/intervāls/pauze, šķēršļi, redzamības zudums, pārskrējiens, miris sargs, neesoši uzraksti un trīs atšķirīgi smilksta faili; saglabātas arī iepriekšējās misijas pārbaudes. Pārbaudīts redaktora imports un spēles attēls. Tuvplāna roku/piedurkņu modeļi joprojām ir vienkāršoti; nav apgalvojuma par profesionālu gala animāciju kvalitāti.

0.10 saglabājumi ir savietojami (`kurjers_v8.json`). Kārtas starpstāvoklis nav saglabāts: pēc ielādes sargs sāk ar normālu šaušanas pauzi. Aizver veco spēli, izpako šo ZIP atsevišķā mapē un palaid `Spelet.cmd`. Loga virsrakstā ir **0.11**, lai var atšķirt no vecajām kopijām.

Jaunais tēmēšanas attēls ir `parbaudes/temeklis.png`, meža apgaismojums — `parbaudes/augsts-mezs.png`, skaņas paraugs — `parbaudes/suna-smilksti.wav`.

## Jauns 0.10 — augstāks, blīvāks mežs un bunkura iekārtojums

- 9500 koki iepriekšējo 3141 vietā, pārsvarā priedes. Procedurālās audzes aptuvenais vidējais augstums 25,9 m; diapazons ap 10–36 m, ar zemāku paaugu, augstākām audzēm un atsevišķiem egļu puduriem. Stumbru diametri nav palielināti trīsreiz. Minimālā atstarpe starp stumbru centriem 2,7 m; zari nav necaurejamas sienas.
- 531 krūmu grupa, arī kaili lapu krūmu zari, zemākas eglītes, kritalas un esošie sūnu puduri. Krūmi izvietoti nevienmērīgi, daļa darbojas kā slēpšanās vietas.
- 3,4 m plats, līkumains lauku ceļš no kartes ziemeļu līdz dienvidu malai (540 m garumā), ar dubļainām riteņu sliedēm, neregulārām malām un reljefa augstuma maiņām. Ceļš redzams kartē. Bunkuram joprojām nav nopļautas stigas.
- Pie mājām aptuveni 19 × 13 m dīķis: fizisks sekls reljefa padziļinājums, ūdens virsma, niedres un akmeņi. Peldēšanas sistēma nav pievienota.
- Bunkura aizmugures sienā vertikāli piekārts Latvijas karogs (karmīnsarkans/balts/karmīnsarkans, joslu attiecība 2:1:2) un ierāmēts Oskara Kalpaka portrets. Izlabots griestu materiāls un samazināts lampas spožums.
- Ieejot bunkurā, mežabrālis saka “Cīņai sveiks!”, spēlētājs automātiski atbild “Cīņai sveiks!”. Ir abas balsis un subtitri. Izmantota latviešu sintētiskā balss, ne aktiera ieraksts. Saruna nenotiek caur sienu vai ārpus bunkura un neatkārtojas katrā kadrā; stāvoklis tiek saglabāts.
- Pilnīgi apmākušās debesīs izslēgts Saules/Mēness tiešais apgaismojums un redzamie diski, kā arī miglas Saules izkliede. Mākoņains debess gaišums paliek, taču Saules disks caur kokiem nedrīkst parādīties.

**Sāc jaunu misiju.** Jaunā karte izmanto atsevišķu `kurjers_v8.json`, jo mainījušās koku sadursmju vietas. Vecā 0.9 saglabājuma fails netiek pārrakstīts vai pārnests.

189/189 automatizētas pārbaudes: iepriekšējās misijas darbības, meža izmēri/blīvums, pilna ceļa ģeometrija un reljefs, dīķa padziļinājums, bunkura dekori, ieiešanas sasveicināšanās un atbilde, balss faili un apmākušās debesis. Pārbaudīts Godot redaktora imports un faktiskie ekrānattēli. 1280×720 pārbaudes ainā šajā MX130 datorā ap 50–56 FPS; tas nav visa līmeņa veiktspējas solījums.

Attēli: `parbaudes/augsts-mezs.png`, `lauku-cels.png`, `dikis.png`, `bunkura-iekspuse.png`. Pilns rediģējams Godot projekts un iepriekšējie modeļu avoti ir komplektā. Grafika joprojām ir prototipa līmenī, ne fotoreālistiska; koku vainagi un zemsedze vēl ir procedurāli.

Augstuma orientieris: LVM parastajai priedei norāda vidēji ap 30 m (tas nav visu Latvijas koku statistiskais vidējais): https://www.lvm.lv/jaunumi/3217-gada-koks-parasta-priede . Nacionālais botāniskais dārzs eglei min 20–50 m: https://datubaze.nbd.gov.lv/plant/2396 . Spēles audzes ir māksliniecisks modelis, ne konkrēta 1948. gada mežaudzes rekonstrukcija.

## Jauns 0.9 — iesūtīto tēlu integrācija

Spēlētājs izmanto `partizans`, pirmā patruļa `istrebikelis`, pārējās divas `cekists` no lietotāja mezabrali-3d-v10.5.zip. Oriģinālie modeļi pielāgoti Godot spēles sistēmai: 51 kauls (50 oriģinālie un kustību sakne), saglabāti pirksti un sešas sejas formas. Cepures pelēkais materiāls labots, jo GLB tas bija eksportēts balts.

- Deviņi kustību klipi: stāvēšana, iešana, skrējiens, rāpošana, pārlādēšanas kustība, krišana un trīs naža kustību varianti. Tie ir no jauna ģenerēti, nevis oriģinālā pakotnē atrastas animācijas.
- Divu roku satvēriens ar skeleta pielāgošanu katram ierocim. Pirksti saliecas, sejas mirkšķina kustībā un saspringst tēmēšanā/tuvcīņā.
- Kar98k, PPŠ-41 un Mosin atdalīti no nēsāšanas pozas un piesaistīti tēliem rokās. Spēlētāja Kar98k redzams arī mērķēšanas skatā; šāviena sākumpunkts piesaistīts modeļa stobram.
- Saglabāta esošā misija, patruļu uzvedība, durvis, suns, inventārs un 0.8 saglabājumu formāts. PPŠ vizuālais modelis neievieš jaunu automātiskās uguns režīmu.

**Vēl nav gala kvalitātes:** pirmās personas rokas/piedurknes un pistole paliek vienkāršotas; nav auduma fizikas, tāpēc mēteļa apakšdaļa pietupienā un rāpus var pārklāties ar kājām. Nav runas lūpu sinhronizācijas vai ar kustību uztveršanu ierakstītu animāciju. Roku/pirkstu un sejas tuvplāniem vēl vajadzīga mākslinieka apdare. Šī ir spēlējama integrācija, ne apgalvojums par AAA gala modeļiem.

175/175 automatizētas pārbaudes iziet. Godot redaktora imports un faktiskā spēles attēla iegūšana pārbaudīta šajā datorā. Pārbaudes un īstās spēles attēli atrodas `parbaudes`. Tēlu salīdzinājumam — `teli.png`. Avoti un pārveidošanas recepte — `modelu-avoti/v105`. Izpako visu ZIP un palaid `Spelet.cmd`; rediģēšanai `Redaktors.cmd`.

## Palaišana

Izpako VISU ZIP jaunā rakstāmā mapē un atver `Spelet.cmd`. Godot 4.7.2 ir komplektā, instalēšana un internets spēlēšanai nav vajadzīgs. `Redaktors.cmd` atver Godot projektu, `Testi.cmd` — automatizētās pārbaudes. Vajadzīgs Windows x64 un OpenGL 3.3 draiveris. Komplektā ir projekts un oficiālais dzinis, nevis atsevišķs parakstīts spēles instalators.

## Jaunumi 0.8 — bunkura maskējums, durvis un suņa ieraksti

- Noņemta taisnā izretinātā/nopļautā josla līdz bunkuram. Kokiem un zālei vairs nav šīs koridora atkāpes. Karte rāda mērķus, bet ne līniju, kas atgādinātu taku. Mežā tagad 3 141 koks un 139 086 zāles pušķi, papildus neliela veģetācija uz bunkura.
- Bunkurs ir zem neregulāra zemes uzkalniņa ar sūnainu/zemes materiālu, zāli un krūmiem; noņemts lielais uzraksts virs tā. Saglabāta padziļināta ieeja un funkcionāls interjers. Uzkalniņam ir fiziskas sadursmes. Lampai ieslēgtas ēnas, lai tā nespīdētu caur aizvērtu ieeju.
- Mājas un bunkura koka durvis sākumā ir aizvērtas. Pieej un spied E, lai atvērtu/aizvērtu. Durvis griežas uz eņģēm un bloķē kustību/šāvienus. Lai aizvērtu, atkāpies no vēršanās zonas. Sargi prot atvērt durvis, atkāpjoties mājā. Saglabājums glabā abas durvis; ielādē tās novietotas saglabātajā gala stāvoklī.
- Novērsta dokumentu saņemšana un nodošana caur sienām. Lai nodotu dokumentus, ieej bunkurā; kamēr esi tieši pie durvīm, E darbojas uz durvīm. Trešās patruļas sākuma maršruts ir pie mājas.
- Informācijas panelis augšējā kreisajā stūrī samazināts no aptuveni 490 px līdz 316 px platumā; virsraksts no 25 līdz 16, misijas teksts no 17 līdz 13. Laikapstākļu teksts nodalīts zem paneļa.
- Sintezētā riešana un rūkšana aizstātas ar īstiem CC0 suņu ierakstiem. Rūkšanas īsais ieraksts savienots ar pārlaidumu 2,4 s fragmentā; riešana apgriezta līdz 1,3 s fragmentam. Skaļums normalizēts, nav vienlaikus sakrautu riešanas atkārtojumu. Smilkstēšana vēl ir sintezēta.

YouTube saites izmantotas kā lietotāja norādītas atsauces, bet to audioceliņus šajā vidē neizdevās noklausīties. Nav pārbaudīta precīza akustiska līdzība, un video skaņa nav pārkopēta. Faktiskie ierakstu avoti un licences ir ASSETU-LICENCES.md. `parbaudes/suna-balsis.wav` satur riešanas un rūkšanas paraugu.

161 automatizēta pārbaude. Jaunie scenāriji ar īsto spēlētāja kustību pārbauda slēgtu durvju bloķēšanu un atvērtas mājas/bunkura ieejas šķērsošanu, durvju saglabāšanu/ielādi un aizvēršanas aizliegumu, ja vēršanās zonā atrodas tēls.

## Iepriekšējie uzlabojumi 0.7 — mežs, skaņas un patruļu sadarbība

- Karte pārveidota par retāku priežu mežu: 3 123 koki iepriekšējo 11 750 vietā. Vairāk nekā 70% ir priedes ar augstu vainagu; egles koncentrētas trīs nelielās audzēs, saglabāti arī lapu koki. Starp stumbru centriem vismaz 3,8 m; zariem nav necaurejamu sadursmju sienu. Reljefs un atsevišķi akmeņi/ēkas joprojām ir šķēršļi.
- No apkārtnes skaņas noņemtas melodiskās putnu dziesmas. Palicis vējš un reti, dienā atskaņoti vārnas saucieni (35–75 s intervāls). Tie ir sintezēti efekti, ne dabas ieraksti.
- Suns vajāšanas laikā rej aptuveni ik pēc 0,85 s, satvērienā rūc, ievainots smilkst. Smilkstiņa pārtrauc pašreizējo riešanu/rūkšanu, lai reakcija būtu dzirdama. Miris suns nesāk jaunas balsis.
- Šāvieni dzirdami un izraisa patruļas reakciju līdz 240 m. Trešais sargs no mājas skrien palīgā. Pirmie divi tur pozīcijas/aizsegu, līdz viņš nonāk 8 m attālumā; laika taimeris nevar aizvietot ierašanos. Ja trešais kritis, dzīvie pāriet uz sadarbību savā starpā.
- Pēc apvienošanās pārvietojas viens sargs, pārējie piesedz. Pārskrējieni mainās; kustību sāk tikai ar nekustīgu partneri, kuram ir redzes līnija uz spēlētāju. Skrējējs vienlaikus nešauj. Ja nav redzamības, sargi paliek aizsegā, nevis izliekas piesedzam.
- Palicis viens, sargs atkāpjas mājas iekšienē pa īstajām durvīm un nogaida 45 reālas spēles sekundes. Pēc tam, ja nav svaiga kontakta, sāk meklēšanu. Jauns šāviens sāk nogaidīšanu no jauna. Mājas navigācijā atvērts interjers un durvju ceļš.
- Misija jāizpilda līdz 1948-11-11 00:00 vietējā laikā. HUD rāda vietējo MSK (UTC+3), sākums 11:00, termiņš 00:00. Pie 60× laika ātruma pieejamas apmēram 13 reālas minūtes. Pusnaktī nepabeigta misija beidzas ar zaudējumu; pauzē laiks nekustas. Astronomisko/laikapstākļu datu aprēķini paliek UTC.
- Zem biezas mākoņu segas izslēgta tiešā saules gaisma, disks un saules izkliedes spīdums miglā. Izkliedētā dienasgaisma paliek.
- Krievu komandas pārģenerētas ar straujāku tempu, rupjāku tekstu, kompresiju un raupjuma slāni. Balss ir skaļāka, pievienots kopējās skaņas līmeņa ierobežotājs. Tā joprojām ir apstrādāta Piper balss, ne aktiera ierakstīti kliedzieni.

153 automatizētas pārbaudes; jaunajos testos sargs fiziski aizskrien līdz pārējiem un ieiet mājā, ne tikai maina stāvokli. Pārbaudīti pārskrējieni, pusnakts robeža un apmākušās debess gaisma. Patruļu sistēma joprojām ir vienkāršota spēles loģika, ne pilns taktiskais simulators.

## Iepriekšējie uzlabojumi 0.6 — modeļi un tuvcīņa

- Iepriekšējais suņa ģeometriskais aizvietotājs nomainīts pret 3dskillup.art teksturētu German Shepherd: 4 991 virsotne, 33 deformācijas kauli un 2K materiālu kartes. Spēlei izveidoti Idle, Walk, Run, Grip un Recoil klipi. Tas ir licencēts ārēja mākslinieka modelis, ne mūsu skulptūra.
- Jauns cilvēka pamattēls no Blender Studio Human Base Meshes, anatomiska galva/ķermenis, 20 kaulu skelets, 2K apģērba krāsu atlants, kabatas, apkakle, zābaki, josta, soma un cepure. Kurjeram un sargiem atšķiras krāsas un ekipējums. Apģērbs joprojām ir vienkāršots, ne muzeja līmeņa rekonstrukcija.
- Trīs tuvcīņas ķermeņa klipi un naža kustība ar sagatavošanos, vēzienu, trāpījumu un atvilkšanu. Kreisās rokas locītava seko suņa purnam; kāju pozas risinātājs tur potītes pie zemes. Novērsta kaulu pagriezienu uzkrāšanās atkārtotos animācijas kadros.
- Nazis parādās pēc pirmā aizsardzības klikšķa. Viens klikšķis dod vienu 0,6 sekunžu dūrienu, trāpījums pēc 0,3 s; trīs trāpījumi atbrīvo no vesela suņa. Nav patronu patēriņa vai automātiska atkārtojuma. Pauze aptur trāpījuma laiku, ielāde atceļ nepabeigtu trāpījumu. Suns pēc nāvējoša trāpījuma nogāžas 0,5 s laikā.
- Iekļauti rediģējami `modelu-avoti/human.blend`, `shepherd.blend`, spēles GLB/SCN datnes un faktisko spēles kadru animācijas paraugs `parbaudes/tuvcina.gif`.

**Gatavības statuss:** spēlējams uzlabojums, ne apstiprināts profesionālas gala grafikas komplekts. Suņa modelis ir detalizēts mākslinieka darbs; cilvēka apģērbs, sejas materiāli, plaukstu/pirkstu satvēriens un daļa kustību vēl prasa mākslinieka apdari. Nav sejas animācijas, kustību ieraksta, auduma simulācijas vai atsevišķa suņa žokļa skeleta. Zemas/rāpus pozas, nelīdzens reljefs un šķēršļi tuvcīņā vēl var dot vizuālu pārklāšanos. Atsevišķa plaukstas kontakta pārbaude nav pilnas pāru animācijas mākslinieciska kvalitātes garantija.

## Iepriekšējie uzlabojumi 0.4

- Suns pirmo riešanu sāk pēc skaņas vai smaržas atklāšanas; tuvākā patruļa pāriet meklēšanā. Skrējienu suns sadzird līdz 44 m, soļus līdz 26 m, pietupšanos līdz 12 m, rāpošanu līdz 4 m. Sarga skriešanas dzirdes attālums ir 8 m. Svaigu pēdu meklēšanas rādiuss 36 m, tuvās ķermeņa smaržas rādiuss 24 m. Tie ir spēles līdzsvara parametri, ne kinoloģiski mērījumi.
- Redzot spēlētāju līdz 18 m bez šķēršļa, suns sāk vajāt ar 6 m/s; tuvāk par 1,25 m kož, nodarot 12 veselības punktu bojājumu ne biežāk kā reizi 1,1 s. Siena bloķē kodienu. Sunim ir 65 veselības punkti, to var apturēt ar ieroci. Saglabājums glabā arī suņa veselību un vajāšanas stāvokli.
- Peles labā poga ieslēdz pirmās personas skatu pa īstiem ģeometriskiem atklātajiem ieroča tēmēkļiem. Tēls šajā skatā ir paslēpts, redzams ierocis un rokas. Parastā kamera nobīdīta pār labo plecu. Mērķēklis sakrīt ar šāviena virzienu; šķērslis pie stobra joprojām bloķē lodi.
- Abas šautenes rokas ar kaulu pozas risinātāju piesaistītas atsevišķiem satvēriena punktiem. Noņemta šautenes vienas rokas šaušanas poza.
- Četras krievu komandas ir dzirdamas balsī: “Стой! Бросай оружие! Руки вверх!”, “Собака взяла след! Проверьте лес!”, “В укрытие! Обходи справа!”, “Фас! Взять его!”. Latviešu tulkojumi paliek ekrānā. Balsis sintezētas ar Piper Denis; tās nav aktiera ierakstīti kaujas kliedzieni. Faili darbojas bez interneta. Komandu rinda ierobežo pārklāšanos, suņa pavadoņa komanda seko riešanai.
- Grafika: fotografētas priežu skuju materiālu kartes (Poly Haven), jauna sazarota skujkoku/krūmu ģeometrija, detalizētāki akmeņi/sūnas, auduma un šautenes koka virsmas, samazinātas tēlu galvas, pilnas piedurknes, mājas zelmiņi un durvju apmales, ceļa un jumta materiāli, malu izlīdzināšana.

## Saglabātās funkcijas

- 3 123 koku ar sadursmēm, egļu un vēlā rudens lapu koku silueti; 137 555 zāles pušķi ar attāluma ierobežotu attēlošanu. Nenopļautā pļavā zāle ir 1–1,5 m, pagalms/ceļš/taka īsāki. Pieejamas sūnu vietas un sezonai atbilstošas sausas ziedkopas.
- Fizisks viļņains reljefs, seklas ieplakas un peļķes ar virsmas kustību. Bunkurs joprojām 645,37 m no sētas — tieši 10× tālāk nekā sākotnējā versijā.
- Z ieslēdz/izslēdz pārvietošanos rāpus. Zemāka sadursmju forma, lēnāks ātrums, zemāka kamera un samazināta pamanāmība. Zem zema šķēršļa nevar piecelties tam cauri.
- Vizuālas pēdas dubļos/sniegā un ierobežota smaržas atmiņa. Vienai patruļai ir suns, kas seko svaigām pēdām, rej, vajā un kož. Lietus saīsina pēdu un smaržas saglabāšanos.
- Apsargi vispirms apstājas, tēmē un rāda pavēli “Стой! Бросай оружие!” ar latviešu tulkojumu. G ļauj padoties. Bez spēlētāja šāviena nav automātiskas tūlītējas pretuguns vai uzskriešanas virsū.
- Pēc šāviena/vainojuma patruļa pāriet kaujā: vadītājs meklē pārbaudītu aizsegu, citi mēģina pievilkties no sāniem. Tiek izmantots ceļu meklēšanas režģis, šķēršļu pārbaude un kopīga pēdējās zināmās atrašanās vietas atmiņa. Apsargi nešauj caur sienām.
- Apģērbs pārveidots pēc apskatītas 1947. gada MGB lauka fotogrāfijas: vienkāršs auduma formas siluets, garas piedurknes/bikses, zābaki, josta, plecu zīmes un laiviņcepure. Tas nav konkrētas Latvijas vienības precīzs muzeja līmeņa tērpa modelis.
- Lietus, slapjš sniegs, mākoņi, vēja ietekme uz zāli, sniega uzkrāšanās/kušana un diennakts apgaismojums. Saules/Mēness ceļi un Mēness fāze aprēķināti ar JPL DE421/Skyfield; laikapstākļi no Open-Meteo ERA5 tabulas. Sīkāk: `VESTURE-UN-LAIKAPSTAKLI.md`.

## Vadība

| Vadība | Darbība |
|---|---|
| W / S | Uz priekšu / atmuguriski |
| A / D | Sāniski bez tēla pagriešanas |
| ← / → | Pagriezt tēlu un kameru |
| Pele | Papildu pagriešana un skata augstums |
| C / Ctrl turēt | Pietupties |
| Z | Ieslēgt/izslēgt rāpošanu |
| Shift turēt | Skriet (ne rāpus) |
| Peles kreisā / labā | Šaut (suņa satvērienā — viens naža dūriens) / tēmēt |
| 1 / 2 / R | Šautene / pistole / pārlādēt |
| E | Saņemt vai nodot dokumentus |
| G | Padoties, kad patruļa izteikusi prasību |
| F5 / F9 | Saglabāt / ielādēt |
| M / V | Karte / redzes sektoru palīgs |
| F6 | Laika ātrums: 1× / 60× / 600× |
| F8 | Skaņa ieslēgta/izslēgta |
| Esc | Pauze un peles atbrīvošana |

## Misija un taktika

Saņem dokumentus uz galda lauku mājā (ieeja no dienvidiem) un nogādā sakarniekam bunkurā. Pie abiem nospied E. Sākums palicis tuvāk sētai; garāks ir piegādes posms. Kartes līnija palīdz orientēties uz bunkuru. Uzvarai nav jāšauj.

Garā zāle, pietupšanās un rāpošana mazina redzamību. Fiziski šķēršļi bloķē redzi un šāvienus. Suns var sajust nesenas pēdas arī tad, ja vizuāli esi paslēpies. Patruļas pavēles skan krieviski ar latviešu subtitriem. Atkāpjoties/slēpjoties var pārtraukt vizuālo kontaktu; pēc laika patruļa pāriet meklēšanā. Šaušana pārvērš kontaktu bruņotā sadursmē. G nozīmē misijas zaudējumu, nevis turpināmu gūsta epizodi.

Šautene 5 + 25 patronas, pistole 8 + 32; pārlādēšana 1,8 s. Veselība 100. Munīcijas papildināšana un ārstēšanās nav ieviesta.

## Laiks un precizitāte

Sākuma laiks ir 1948-11-10 08:00 UTC; noklusējuma ātrums 60×. Rīta datu ierakstā ir lietus un slapjš sniegs, +1,3 °C un pilna mākoņu sega. Saule ir virs horizonta, bet mākoņi to var aizsegt; Mēness sākuma stundā ir zem horizonta un netiek rādīts virs tā.

ERA5 ir reanalīze/reģionāla rekonstrukcija, nevis precīzs konkrētā meža meteoroloģiskais novērojums. Sniega segas biezums pieprasītajā tabulā nav pieejams, tāpēc segas uzkrāšanās/kušana ir skaidri nošķirta spēles simulācija. Mākoņu formas un nokrišņu daļiņas ir procedurālas. Iekļautais laika datu periods: 9.–12. novembris; tā beigās pulkstenis apstājas. Visi avoti un licences atsevišķajā dokumentā.

## Saglabāšana

Viena manuāla vieta: `user://kurjers_v7.json`, parasti `%APPDATA%\Godot\app_userdata\Mežabrāļi — Slepenais kurjers\`. 0.8 izmanto jaunu saglabājuma formātu un atsevišķu failu; vecie 0.5/0.6/0.7 saglabājumi paliek neskarti un netiek ielādēti.

Saglabā pozīciju/kameru, dokumentus, munīciju/veselību, rāpošanas stāvokli, patruļas un grupas reakciju, suņa pozīciju, pēdas/smaržu atmiņu, simulācijas laiku, sniega segas un mitruma stāvokli. Ielāde atceļ iesāktu pārlādēšanu un pārrēķina ceļus uz mērķiem. Karte, skaņas slēdzis un redzes palīgs nav saglabājuma daļa. Testi izmanto citu pagaidu failu.

## Pārbaudes un ierobežojumi

161 automatizēta integrācijas pārbaudes. Aptvertas sākotnējās misijas un ieroču funkcijas, vadība, jaunā zeme/taka, rāpošana un zems šķērslis, pēdas/suns, sniega modelis, vēsturiskie/astronomiskie dati, saglabāšana un taktisko stāvokļu maiņas. Papildus pārbaudīta suņa dzirde/oža, riešana, vajāšana, kodiena attālums un sienas, suņa saglabāšana, pirmās personas tēmēkļu ass, šāviens pa centrētu mērķi un abu plaukstu attālums līdz šautenes satvērieniem. 0.5 papildina satvēriena, naža animācijas laika, klikšķu ierobežošanas, patronu saglabāšanas, kustības bloķēšanas, pauzes, trīs secīgu dūrienu, ielādes un šaujamieroča atgriešanās pārbaudes. Grafiski pārbaudīta faktiskā Windows palaišana; ekrānattēli un žurnāli ir `parbaudes` mapē. Testi izmanto arī kontrolētas pozīcijas un tiešus stāvokļu izsaukumus, nevis pilnu cilvēka misijas izspēli.

Īsā 120 kadru grafikas parauga veiktspēja pie 1280×720 uz NVIDIA GeForce MX130 norādīta `parbaudes/render.log`. Tas nav veiktspējas solījums visā misijā vai citos datoros. Galīgā grafiskā pārbaude pabeigta ar izejas kodu 0 bez skriptu vai grafikas resursu kļūdām žurnālā.

Paliek prototipa ierobežojumi: stilizēta ģeometrija; rokas ir piesaistītas šautenei, taču pirksti, pārlādēšana un rāpošanas pārejas vēl nav profesionāli animētas; teksturēts skeleta suns ar šim projektam veidotiem kustību klipiem; pēdas ir atsevišķi nospiedumu modeļi; nav deformējama sniega vai pilnas hidroloģijas. Režģa navigācija un aizsega izvēle var iestrēgt sarežģītā situācijā. Patruļu skaits joprojām ir trīs; visa 645 m maršruta garumā vēl nav plaša notikumu/taktiskā scenārija. Nav fotoreālisma vai pilna vēsturiskās rekonstrukcijas apstiprinājuma.

## Projekts un licences

`project/project.godot`; galvenie moduļi `scripts/`: game, player, guard, combat, art, landscape, weather, squad, dog, tracks, sound, map. `tests/integration.gd` ir tests. Neviens fails nav ņemts no Death to Spies.

Oriģinālais kods un ģeometrija: MIT. Blender Studio cilvēka bāze, arhīvā atstātie Quaternius avoti un Poly Haven tekstūras: CC0. German Shepherd modelis: 3dskillup.art, CC BY 4.0; modificēts. Laikapstākļu dati: Open-Meteo / C3S / ECMWF, CC BY 4.0. Sīkāk `ASSETU-LICENCES.md` un `VESTURE-UN-LAIKAPSTAKLI.md`; Godot licences ir `runtime` mapē.
