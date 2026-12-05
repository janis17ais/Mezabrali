# Vēsturiskā vide un laikapstākļu dati — 0.3

Misija sākas 1948. gada 10. novembrī 08:00 UTC izdomātā meža teritorijā pie Kuldīgas. Astronomijas aprēķina koordinātas: 56,97° N, 21,97° E. Apvidus ģeometrija nav konkrēta zemesgabala ģeodēzisks modelis.

## Kas pamatots datos

Laikapstākļi: Open-Meteo Historical Weather API, modelis ERA5 (C3S/ECMWF). Iekļautas 96 stundas no 1948-11-09 00:00 līdz 1948-11-12 23:00 UTC: temperatūra, lietus, sniegs, nokrišņi, mākoņainība un vēja ātrums. Dati spēlē interpolēti starp stundām. Tabula `project/assets/data/1948-11-kuldiga.json` ietver pieprasījuma adresi, tīkla punkta koordinātas, transformāciju aprakstu un avotu.

Misijas sākumā iegūtais stundas ieraksts: +1,3 °C, lietus 0,3 mm, snigšana 1,19 cm, mākoņainība 100 %, vējš 33,5 km/h. Šī ir ERA5 telpiska atmosfēras rekonstrukcija, nevis termometra/nokrišņu mērījums konkrētajā spēles mežā. Tā nevar pierādīt katras minūtes faktisko laiku vai konkrētu mākoņu formu.

Saules/Mēness topocentriskie augstumi un azimuti, kā arī Mēness fāze aprēķināti ar Skyfield un NASA/JPL DE421 efemerīdu. 08:00 UTC Saules augstums ir 10,6386°, Mēness augstums −40,9158°. Tāpēc Mēness šajā rītā NAV redzams virs horizonta. Bieza mākoņu sega aizsedz arī Saules disku. Spēle neparāda abus debesu ķermeņus vienlaikus tikai dekorācijas dēļ. Debesu pozīcijas interpolētas no stundas vērtībām; nav astronomisko novērojumu precizitātes vai atmosfēras refrakcijas modeļa.

Datu perioda beigās pulkstenis apstājas; vēlāku datumu dati netiek izdomāti. Pēc noklusējuma laiks rit 60× ātrāk; F6 pārslēdz 1×, 60× un 600×. Interfeisā vienmēr rādīts UTC, izvairoties no nepamatota pieņēmuma par vēsturiskās vietējās laika joslas nobīdi.

## Kas ir vizuāla/fizikas simulācija

Mākoņu konkrētās formas un kustības, atsevišķu lietus pilienu/sniegpārslu trajektorijas, vēja vizuālā iedarbība uz zāli un sniega segas kušana ir vienkāršota simulācija. Iegūtajā vēsturiskajā tabulā `snow_depth` nav pieejams. Tāpēc sākuma segas biezums nav apgalvots kā zināms vēsturisks fakts: tas sākas no nulles un uzkrājas pēc snigšanas, kūstot pozitīvā temperatūrā. Tas ir spēles virsmas modelis, nevis precīza sniega segas rekonstrukcija.

Augsne, peļķes, sūnas, sausās ziedkopas un atmirušie ziedu stublāji ir sezonai pielāgota mākslinieciska vide. Novembra ainavā nav vasaras ziedošas pļavas. Nenopļautās pļavas zāles garums ir 1–1,5 m; sētas pagalms, ceļš un taka ir zemāki. Zem meža kokiem daļa zemsedzes ir īsāka. Pēdas ir vizuāli nospiedumi ar dzīves ilgumu un suņa izmantojamu smaržas atmiņu, nevis deformējama sniega tilpuma sistēma.

## MGB apģērba atsauce

Vizuāli apskatīta fotogrāfija ar MGB iekšējā karaspēka v/č 3229 karavīriem Smilnicas apkārtnē, katalogā datēta 1947. gada 11. maijā:
https://waralbum.ru/226506/

Tajā redzamas laiviņcepures, lauka gimnastjorkas, jostas un zābaki. Spēles variantā noņemts iepriekšējā modeļa mūsdienīgas bruņu vestes/ķiveres siluets; izmantots pielāgots neitrāls Quaternius tēls ar auduma formas pārklājumiem, garām piedurknēm, biksēm, augstiem zābakiem, jostu, plecu zīmēm un cepuri. Fotogrāfija nav Latvijas vienības attēls un pati par sevi nepierāda konkrētas 1948. gada novembra patruļas ekipējumu. Modelis ir stilizēta interpretācija; precīzas pakāpes, konkrētas vienības atšķirības un sezonālais ekipējums vēl nav pilnībā rekonstruēti. Atsauces fotogrāfija arhīvā netiek pārdalīta.

## Avoti un licences

Weather data by Open-Meteo.com — https://open-meteo.com/ — CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
Datu licence: https://open-meteo.com/en/licence
Historical Weather API: https://open-meteo.com/en/docs/historical-weather-api
ERA5: https://www.ecmwf.int/en/forecasts/datasets/complete-era5-global-atmospheric-reanalysis
Skyfield/JPL: https://rhodesmill.org/skyfield/planets.html

Pārveidojumi: atlasīts četru dienu periods, pievienoti astronomiskie aprēķini; spēlē izmantota interpolācija un atsevišķs sniega virsmas modelis. Nav autora vai datu piegādātāju atbalsta/apstiprinājuma apgalvojuma. Atsauces pārbaudītas 2026-10-31.

0.7: HUD rāda vēsturisko vietējo MSK (UTC+3), datu avots un ephemerīdas paliek UTC. Misijas termiņš ir 1948-11-11 00:00 MSK = 1948-11-10 21:00 UTC. https://www.timeanddate.com/time/change/latvia/riga?year=1948


0.15: 96 stundām papildināts wind_direction_10m no Open-Meteo ERA5, 56.97 N, 21.97 E, 1948-11-09–12 UTC. Interpolācija pa īsāko leņķi. Virziens norāda, NO kurienes pūš vējš. Spēles HUD avota norādes noņemtas; šī izcelsmes dokumentācija saglabāta. Dzirdes/ožas reizinātāji ir spēles mehānika.

## Vēsturisko misiju laikapstākļi un debess (2026-11-10)

Katrai no desmit plānotajām misijām `project/assets/data/<id>.json` satur 96 stundu rindas tādā pašā formātā kā `1948-11-kuldiga.json`: ERA5 (Open-Meteo, `models=era5`) temperatūra, relatīvais mitrums, nokrišņi, lietus, snigšana, mākoņainība (kopējā un zemā), vēja ātrums, virziens un brāzmas, spiediens; Saules un Mēness topocentriskais augstums un azimuts, Mēness elongācija (`moon_phase`, grādi) un apgaismotā daļa (`moon_illumination`, %). Aprēķins: Skyfield ar JPL DE421, redzamās (apparent) pozīcijas. `snow_depth` avotā ir tukšs.

Neapstrādātās ERA5 atbildes ar pieprasījuma adresi: `misiju-plani/era5/<id>.json`. Dienu kopsavilkumi (krēslas, lēkti un rieti, kulminācijas), notikuma brīžu tabulas un salīdzinājums ar avotu liecībām: `misiju-plani/MISIJU-PLANI.md` un `project/assets/history/plans/<id>.json`, lauks `laiks`. Grafiki: `project/assets/history/sky/<id>.jpg`.

Laiks visur dots toreizējā vietējā Maskavas laikā (UTC+3); datnēs `time` un `unix` ir UTC. ERA5 ir reanalīze tuvākajā tīkla punktā, nevis mērījums kaujas vietā. Divās vietās tā nesakrīt ar atmiņām: Zūru kaujai atmiņās minēts sals līdz −30 °C, ERA5 zemākā vērtība ir −12,6 °C; Stompaku izlaušanās naktij avotos minēta stipra snigšana, ERA5 rāda vieglu snigšanu vakarā.

## Saules un Mēness 5 minūšu tabulas (2026-11-10)

`project/assets/data/sky/<id>.json` — pa vienai tabulai katrai no desmit vēsturisko misiju vietām un `demo.json` demo misijai (Kuldīgas apkārtne, 56.97, 21.97). Aptver tās pašas četras diennaktis, ko stundu laikapstākļu fails; solis 300 s, 1141 punkts.

Lauki: `sun_alt`, `moon_alt` — augstums bez atmosfēras; `sun_az`, `moon_az` — azimuts no ziemeļiem caur austrumiem; `sun_alt_seen`, `moon_alt_seen` — redzamais augstums ar refrakciju (Beneta formula, kā Skyfield; ERA5 temperatūra un spiediens, demo failam 1010 hPa, jo spiediena tur nav; zem −1° netiek piemērota); `moon_phase` — Mēness un Saules ekliptiskā garuma starpība grādos; `moon_illumination` — apgaismotā diska daļa %; `moon_distance_km`. `events` — krēslu sākumi un beigas (−6°, −12°, −18°), saullēkts un saulriets (augšmala, standarta refrakcija 34′), Saules un Mēness kulminācijas, Mēness lēkts un riets, fāžu brīži — ar sekundes precizitāti UTC un Maskavas laikā.

Aprēķins: Skyfield ar JPL DE421, topocentriskās redzamās pozīcijas, WGS84, augstums virs jūras līmeņa 0 m. Pārbaude: tabulas vērtības stundu punktos sakrīt ar stundu failu vērtībām (starpība zem 10⁻¹²°). Lineāra interpolācija starp 5 minūšu punktiem atšķiras no efemerīdas ne vairāk kā par 0,0041° (pārbaudītas 5 vietas, visi starppunkti); starp stundas vērtībām atšķirība bija līdz 0,58°.

Spēlē (`scripts/weather.gd`): `load_site()` ielādē stundu failu un tabulu, `load_mission(id)` — vēsturiskās misijas vietu; `sample()` debess vērtības ņem no tabulas, laikapstākļus — no stundu rindām. Sauli un Mēnesi zīmē redzamajā augstumā (`*_alt_seen`); gaismas stiprums, dzīvnieku un skaņu sliekšņi lieto augstumu bez refrakcijas kā līdz šim. `scripts/sky.gdshader`: Mēness disku apgaismo īstais Saules virziens, tāpēc fāze un sirpja slīpums pret horizontu izriet no ģeometrijas; iepriekš terminators vienmēr bija vertikāls un apgaismotā puse bija spoguļota. Ja tabulas faila nav vai tas nav derīgs, spēle interpolē starp stundas vērtībām kā iepriekš.

Nav modelēts: vietas augstums virs jūras līmeņa un reljefa horizonts (meža siena aizsedz zemu Sauli agrāk par aprēķināto rietu), Mēness diska redzamā izmēra maiņa ar attālumu, zvaigznes un planētas. Demo faila 2. rindkopā minētais teikums par interpolāciju no stundas vērtībām uz demo misiju vairs neattiecas.
