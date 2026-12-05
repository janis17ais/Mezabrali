# Prasības vēsturisko misiju izveidei

Šajā mapē ir pa vienam failam katrai plānotajai misijai (`<id>.json`) un šīs kopīgās prasības. Spēle šos failus pašlaik nelasa; tie ir darba uzdevums tam, kas misiju būvēs. `missions.json` katram ierakstam ir lauks `requirements` ar ceļu uz attiecīgo failu.

Sagatavots 2026-11-11 no `misiju-plani/MISIJU-PLANI.md`, `assets/history/plans/<id>.json` un `missions.json`.

## Misijas faila lauki

| Lauks | Saturs |
|---|---|
| `speletaja_loma`, `uzdevums`, `iecere` | Kas ir spēlētājs un kas jāpanāk; uzdevums formulēts pēc notikumu gaitas, vēsturiska pavēle nav zināma |
| `vieta` | Koordinātas, to precizitāte, laukuma izmērs, norāde uz apvidus vektoriem |
| `laiks` | Ieteiktais sākuma laiks (MSK un Unix), atslēgas brīži, datu aptvere, ielādes izsaukums, gaisma un laikapstākļi |
| `speki`, `telu_izskats` | Abu pušu sastāvs, apģērbs un bruņojums ar ticamības zīmēm |
| `merki_pa_soliem` | Izpildes soļi = misijas mērķu secība; `pamats` rāda, vai solis ir no avota vai iecere |
| `apaksvienibu_uzdevumi`, `ierobezojumi_un_koordinacija`, `nodrosinajums`, `vadiba`, `sakari_un_signali` | Pavēles 3.–5. punkta saturs |
| `buves_piezimes`, `vesturiskais_iznakums` | Izmēri, skaitļi un iznākums, kas jāievēro |
| `vesturiski_vajadzigie_objekti` | Ēkas, tehnika, ieroči un parādības, ko avoti min |
| `jaizlemj_vai_janoskaidro_pirms_buves` | Atvērtie jautājumi; bez atbildes uz tiem attiecīgā daļa paliek pieņēmums |

## Kopīgās prasības

1. **Avoti pirms būves.** Katru faktu misijā var izsekot līdz avotam (`plans/<id>.json`, lauks `avoti`). Kas avotos nav, misijā un aprakstā paliek apzīmēts kā pieņēmums vai iecere.
2. **Apvidus.** Būvē pēc vēsturiskās kartes (shēmas ar Latvijas armijas un PSRS Ģenerālštāba pamatni) un salīdzina ar `apvidus_musdienu` vektoriem; OpenStreetMap rāda mūsdienu stāvokli. Shēmu koordinātas ir lokāli metri no izcelsmes punkta (`plans/<id>.json`, `shemas[].izcelsme`, `skats_m`). Kartes piesaiste ir aptuvena — desmiti metru.
3. **Taktiskie elementi.** Vienību un līniju vietas ņem no `plans/<id>.json` → `taktiskie_elementi` (metri, SIDC kods, `ticamiba`, `solis`). Elementi ar `ticamiba` = „pieņēmums” nav vēsturiski apstiprināti.
4. **Laiks, laikapstākļi, debess.** Misija ielādē savu vietu ar `weather.load_mission(id)` un iestata `weather.timestamp`. Stundu laikapstākļi ir ERA5 reanalīze, nevis mērījums kaujas vietā; Saules un Mēness tabula ir ar 5 min soli. Dati aptver četras diennaktis (`laiks.datu_aptvere_unix`) — misijas laiks nedrīkst iziet ārpus tām.
5. **Kods, kas pašlaik piesaistīts demo misijai un jāpārveido, pirms var palaist otru misiju** (stāvoklis 2026-11-11; pirms darba pārbaudīt, vai nav mainījies):
   - `scripts/weather.gd`: sākuma `timestamp`, konstante `DEADLINE`, `check_deadline()` teksts par 1948. gada 11. novembri, `status()` rinda „Termiņš 00:00”;
   - `scripts/game.gd`: jaunas misijas sākumā `weather.restore()` saņem demo sākuma laiku;
   - `scripts/mission_browser.gd`: `launch_selected()` palaiž tikai ierakstu ar `playable` = true, un palaišanas signāls nenodod misijas `id`;
   - `tests/integration.gd`: pārbaude „exactly one playable mission”.
6. **Mērķi.** Misijas mērķu secība atbilst `merki_pa_soliem`; izvēlnes pavēles 3.b punkts un soļu kadri jāatjauno, ja secība mainās.
7. **Vēsturiskais iznākums.** Kur `buves_piezimes` vai `vesturiskais_iznakums` prasa saglabāt iznākumu (Īle, Indāns–Grāvelsons), misija ir noturēšanās uz laiku, nevis uzvara; kā to attēlot, ir atvērts jautājums attiecīgajā failā.
8. **Tēli.** Apģērbu un ieročus veido pēc `telu_izskats`; [F] un [A] ir saistoši, [V] ir pieļaujams pieņēmums, [?] jāatstāj neitrāli. Fotogrāfiju saites ir `MISIJU-AVOTI.md`.
9. **Civiliedzīvotāji.** Kur tie minēti (`speki.civiliedzivotaji`), misijai jāparedz, kas ar tiem notiek.
10. **Apraksts spēlētājam.** Bloks „Spēles mehānikas” jāatjauno, kad ieviestas M1–M12 (piemēram, munīcijas pacelšana). Kad misija kļūst spēlējama, `missions.json` blokā „NORĀDES SPĒLĒTĀJAM” jāaizstāj rinda par to, ka misija ir plānota, un norādes jāsaskaņo ar faktiskajām mehānikām.
11. **Pārbaudes.** Katrai jaunai misijai `tests/integration.gd` pievieno vismaz: vietas datu ielāde un sākuma laiks; mērķu secība līdz uzvarai; neveiksmes nosacījums; saglabāšana un ielāde misijas vidū; izvēlnes ieraksts ar derīgiem attēliem.
12. **Dokumenti.** Izmaiņas ieraksta `IZMAINAS.md`; jaunus avotus — `MISIJU-AVOTI.md`; jaunus resursus un licences — `ASSETU-LICENCES.md`.

## Pavēles saturs (prasība no 2026-11-11)

- Aprakstā drīkst teikt, ka kaut kas nav zināms. Pavēlē par savējiem spēkiem viss ir noteikts; kas avotos trūkst, tiek izdomāts: cik ložmetēju, šauteņu, patronu, granātu, kas kurā grupā.
- Pavēlē raksta tikai iesaukas. Ja dalībnieku maz — visus ar iesaukām; ja daudz un viņi ir atsevišķās grupās — savas grupas dalībniekus un citu grupu komandieru iesaukas.
- Par pretinieku: kas zināms no avotiem — sadaļā „Zināms”; pārējais kā partizānu pieņēmumi pirms operācijas — sadaļā „Pieņēmumi”.
- Viss izdomātais ir uzskaitīts pielikumā „Kas pavēlē izdomāts spēlei” un laukā `izdomats_spelei`; sastāvs — `missions.json` → `roster`.

## Spēles mehānikas, kas jāievieš (prasība no 2026-11-11; stāvoklis: nav ieviestas)

| Nr. | Prasība | Kas spēlē jau ir (pārbaudīt pirms darba) |
|---|---|---|
| M1 | Pirms misijas ar daudziem partizāniem spēlētājs izvēlas, kurš viņš būs. Spēlētājs ir tikai ierindas kaujinieks, ne komandieris (`roster`, `izvelams`). | Izvēlne palaiž tikai demo misiju ar vienu kurjeru. |
| M2 | Pēc spēlētāja tēla nāves spēle turpinās: var vērot citu dalībnieku — arī pretinieka — acīm, brīvi pārvietot kameru vai iemiesoties citā tēlā, kas nav komandieris. | Ierakstu atskaņošanā ir sarga acu kamera un brīvā kamera (`scripts/replay.gd`); spēles laikā nāve beidz misiju (`scripts/mission_result.gd`). |
| M3 | Var mest rokas granātu un degmaisījuma pudeli. | Nav. |
| M4 | Var pacelt mirušā biedra vai ienaidnieka ieroci un patronas. | Munīciju papildināt nevar. |
| M5 | Neizmantotie ieroči paliek aiz muguras. | Šautene bez ieroča rokās tiek nesta uz muguras; kopš 0.31 ierocim ir siksna (`scripts/art.gd`). |
| M6 | TAB aptur spēli un parāda ieroču izvēles apli (kā „Red Dead” spēlēs). | Ieročus izvēlas ar 0–3; TAB ierakstu brīvajā kamerā atbrīvo peli (`scripts/replay.gd`) — jāsaskaņo. |
| M7 | SPACE — lēciens: uzlēkt uz akmens, pārlēkt guļošam kokam un sētai, ielēkt cauri logam. | Lēciena nav; logu stikli ir sasitami (`scripts/breakable_glass.gd`). |
| M8 | Pēc misijas — misijas atskaite: kā bija vēsturiski un kā sanāca spēlētājam (`missions.json` → `debrief`: iznākums, kritušie, gūstā, pretinieka zaudējumi, ilgums; `salidzinat`). | `scripts/mission_result.gd` rāda tikai uzvaras vai zaudējuma tekstu. |
| M9 | Šāviens no tāluma neatklāj šāvēja vietu. Bruņota sadursme var sākties, bet pretinieks zina tikai aptuvenu virzienu: šauj kaut kur šāvēja virzienā, ļoti neprecīzi, un bezvērtīgi tērē munīciju; pēc tam meklē, no kurienes šauts. Jo tālāk šāvējs un jo ātrāk viņš maina vietu, jo mazāk iespēju, ka viņu atrod. | Daļēji ieviests demo misijā 2026-11-11 (`scripts/squad.gd`: `shot_estimate()`, vērošana 45 s, pārmeklēšana 35 s; `scripts/guard.gd`: `blind_fire()`); testi vēl nav palaisti. Nav: sargu munīcijas uzskaite, kļūdas atkarība no reljefa un vēja. |
| M10 | Slēpnis kā uzdevums misijā: sagaidīt amatpersonu vai čekistu ciema malā vai auto uz ceļa, nošaut vai apšaudīt un atrauties. Pavēlēs tas jau ierakstīts Kabilē („Džoņa” postenis pret auto no Kuldīgas puses), Kliģenē („Dzērve” pret palīgspēkiem no Zaubes) un Gostiņos („Krauklis” šauj pa automašīnu lukturiem). | Nav. |
| M11 | Munīciju uzskaita visiem — spēlētājam, biedriem un pretiniekam; kam patronas beigušās, tas šaut nevar. Sākuma krājums: `missions.json` → `roster.municija_uz_ieroci`. Dažās misijās ir pārapgāde (`roster.parapgade`: Stompaki, Āpuznieki, Īle, Čevers, Indāns–Grāvelsons); pārējās — tikai kritušo ieroči un patronas (M4). | Demo misijā kopš 2026-11-11 skaita sargu patronas (`scripts/guard.gd`: `ammo`, `spend_round()`; PPŠ 142, šautene 60; saglabājas `scripts/game.gd`); testi vēl nav palaisti. Sargiem nav magazīnu maiņas un pārapgādes. Spēlētāja munīcija jau tiek skaitīta (`scripts/combat.gd`). |
| M12 | Uz lielākām kaujām, operācijām un atiešanu kaujinieks papildus uzkabē esošajai munīcijai var ielikt munīciju mugursomā (`roster.mugursoma`; pavēlēs: Stompaki, Kabile, Zūri, Čevers — puse no uzkabes normas). Lēmumi (2026-11-11): mugursomas noņemšana prasa laiku; ar pogu N („noliktava”) atver mugursomas saturu; pārlādēšana no mugursomas prasa divreiz ilgāku laiku — patronas vispirms jāpārliek uz uzkabi un tad no uzkabes jāielādē ierocī; mugursoma ietekmē ātrumu un troksni. Mugursomā nākotnē būs ne tikai patronas, bet arī, piemēram, stacionārās sprāgstvielas, mīnas, striķis. Mugursomas noņemšana un lietas paņemšana ilgst tikpat, cik ieroča pārlādēšana (demo misijā 1,8 s). Ietilpība (`roster.mugursoma.ietilpiba`): tilpums 30 l — padomju mantu maiss ([aif.ru](https://aif.ru/society/history/nosha-po-plechu-kak-sidor-poyavilsya-v-armii-i-prosluzhil-v-ney-poltora-veka)); 5 patronu aptvere 7,92×57 aizņem 0.059 l un sver 0.143 kg, 7,62×54R — 0.081 l un 0.121 kg (rēķināts no patronas gabarītiem; izmēri un svari apaļoti, pirms ieviešanas jāpārbauda). Pēc tilpuma ietilptu 512 un 370 aptveres, tas ir, ap 73 un 45 kg, tāpēc noteicošais ir svars: spēles pieņēmums — 20 kg, tas ir, 139 Mauser aptveres (695 patronas) vai 164 Mosina aptveres (820 patronas). Svara robeža 20 kg ir apstiprināta (2026-11-11). Somas saturs katrai misijai un ierocim — `roster.mugursoma.saturs_pec_ieroca`: papildu munīcija, sausā pārtikas deva, pārsienamās paketes, blašķe, katliņš, telts pārklājs, zeķes, sīkumi, ziemā sega; grupu vecākajiem, novērotājiem un snaiperiem binoklis. Magazīnu, disku un lenšu, kā arī sadzīves lietu svari un tilpumi ir aptuveni pieņēmumi un jāpārbauda. Sprāgstvielām, mīnām un striķim vienības tilpums un svars vēl jānosaka. Vēl jānosaka arī ātruma un trokšņa izmaiņas lielums. | Nav; demo misijā ir tikai magazīnā un rezervē esošās patronas (`scripts/combat.gd`). Poga N iestatījumos (`scripts/settings.gd`, `DEFAULTS`) pašlaik nav aizņemta. |

Katrai mehānikai, to ieviešot: jauna darbība iestatījumos (`scripts/settings.gd`, `DEFAULTS` un `LABELS`), saglabāšana un ielāde, ierakstu atskaņošana, pārbaudes `tests/integration.gd`, ieraksts `IZMAINAS.md` un vadības tabula `LASIT-MANI.md`.
