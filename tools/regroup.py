# 0.99.2: Kliģenes grupas pārkārtojums pēc lietotāja norādes — palīgspēki nāk tikai pa Zaubes ceļu, tāpēc
# novērotājs pēc zīmes nosedz Taurupes ceļu, ceļu nosegšana (MG 34, MP 40, optika) — Zaubes ceļu, triecienā iet četri.
# Lietošana: python3 tools/regroup.py project/assets/history/missions.json
import json, sys
path = sys.argv[1]
raw = open(path, encoding='utf-8').read()
data = json.loads(raw)
missions = data if isinstance(data, list) else data['missions']
m = [x for x in missions if x.get('id') == 'kligene'][0]
groups = {g['nosaukums']: g for g in m['roster']['grupas']}
watch, cover, strike = groups['Novērotājs'], groups['Ceļu nosegšana'], groups['Trieciengrupa']
mover = [p for p in cover['dalibnieki'] if p['iesauka'] == 'Līdaka']
assert len(mover) == 1, 'Līdaka jau pārcelts?'
cover['dalibnieki'].remove(mover[0]); mover[0].pop('vieta', None); strike['dalibnieki'].append(mover[0])
for p in cover['dalibnieki']: p['vieta'] = 'ceļš no Zaubes puses'
watch['dalibnieki'][0]['vieta'] = 'meža mala, pēc zīmes — ceļš no Taurupes puses'
watch['uzdevums'] = 'no meža malas novērot ciemu un dot zīmi, kad ceļš brīvs; pēc zīmes pāriet pie ceļa no Taurupes puses un to nosegt; ja pa to kāds nāk — brīdināt ar šāvienu, šaut no slēpņa pa vienam un pēc katra šāviena mainīt vietu'
cover['uzdevums'] = 'no aizsega nostāk no ceļa ar ložmetēju, mašīnpistoli un snaiperšauteni turēt zem uguns ceļu no Zaubes puses, pa kuru var atbraukt palīgspēki'
text = json.dumps(m['order'], ensure_ascii=False)
pairs = [
 ("• „Līdaka” (šautene Mosin) — Ceļu nosegšana, ceļš no Taurupes puses\\n• „Asaris” (rokas ložmetējs MG 34 un pistole) — Ceļu nosegšana, ceļš no Zaubes puses\\n• „Rubenis” (snaiperšautene Mauser 98k ar optiku) — Ceļu nosegšana, ceļš no Taurupes puses\\n• „Mednis” (triecienšautene StG 44) — Trieciengrupa\\n• „Irbe” (triecienšautene StG 44) — Trieciengrupa",
  "• „Asaris” (rokas ložmetējs MG 34 un pistole) — Ceļu nosegšana, ceļš no Zaubes puses\\n• „Rubenis” (snaiperšautene Mauser 98k ar optiku) — Ceļu nosegšana, ceļš no Zaubes puses\\n• „Mednis” (triecienšautene StG 44) — Trieciengrupa\\n• „Irbe” (triecienšautene StG 44) — Trieciengrupa\\n• „Līdaka” (šautene Mosin) — Trieciengrupa"),
 ("ceļu nosegšanai līdz Zaubes ceļam jāiet ap 950 m.", "ceļu nosegšanai līdz Zaubes ceļam jāiet ap 950 m, novērotājam no meža malas līdz Taurupes ceļam — ap 850 m."),
 ("• Vispirms novēro ciemu no meža malas, tad nosedz ceļus.", "• Vispirms novēro ciemu no meža malas, tad nosedz ceļus: galvenie spēki uz Zaubes ceļa, novērotājs uz Taurupes ceļa."),
 ("• Ceļu nosegšana (4), vecākais „Gulbis”: „Gulbis” (mašīnpistole MP 40), „Līdaka” (šautene Mosin), „Asaris” (rokas ložmetējs MG 34 un pistole), „Rubenis” (snaiperšautene Mauser 98k ar optiku).\\n• Trieciengrupa (3), vecākais „Mauriņš”: „Mauriņš” (mašīnpistole MP 40 un pistole), „Mednis” (triecienšautene StG 44), „Irbe” (triecienšautene StG 44).",
  "• Ceļu nosegšana (3), vecākais „Gulbis”: „Gulbis” (mašīnpistole MP 40), „Asaris” (rokas ložmetējs MG 34 un pistole), „Rubenis” (snaiperšautene Mauser 98k ar optiku).\\n• Trieciengrupa (4), vecākais „Mauriņš”: „Mauriņš” (mašīnpistole MP 40 un pistole), „Mednis” (triecienšautene StG 44), „Irbe” (triecienšautene StG 44), „Līdaka” (šautene Mosin)."),
 ("nosegt abus ceļus; triecienu veikt ātri", "nosegt abus ceļus — ar galvenajiem spēkiem ceļu no Zaubes puses, pa kuru var atbraukt palīgspēki, ar novērotāju ceļu no Taurupes puses; triecienu veikt ātri"),
 ("Novērotājam no meža malas novērot ciemu un dot zīmi.", "Novērotājam no meža malas novērot ciemu un dot zīmi; pēc zīmes pāriet pie ceļa no Taurupes puses."),
 ("Ceļu nosegšanas grupai ar ložmetēju no aizsega nostāk no ceļa nosegt ceļu no Zaubes puses, otram pārim — ceļu no Taurupes puses.", "Ceļu nosegšanas grupai ar ložmetēju no aizsega nostāk no ceļa nosegt ceļu no Zaubes puses; novērotājam — ceļu no Taurupes puses."),
 ("• Novērotājs („Dzērve”): no meža malas novērot ciemu un dot zīmi, kad ceļš brīvs; ar snaiperšauteni segt trieciengrupu un atiešanu; ja no Zaubes puses nāk palīgspēki — šaut no slēpņa pa vienam un pēc katra šāviena mainīt vietu.",
  "• Novērotājs („Dzērve”): " + watch['uzdevums'] + "."),
 ("• Ceļu nosegšana („Gulbis”): „Gulbim” un „Asarim” no aizsega nostāk no ceļa ar ložmetēju turēt zem uguns ceļu no Zaubes puses; otram pārim — „Līdakam” un „Rubenim” — ceļu no Taurupes puses.",
  "• Ceļu nosegšana („Gulbis”): „Gulbim” (mašīnpistole), „Asarim” (ložmetējs) un „Rubenim” (snaiperšautene) " + cover['uzdevums'] + "."),
 ("• Preces no veikala nes trieciengrupa un novērotājs.", "• Preces no veikala nes trieciengrupa."),
]
for old, new in pairs:
    old_j, new_j = old.replace('"', '\\"'), new.replace('"', '\\"')
    assert text.count(old_j) == 1, old[:60]
    text = text.replace(old_j, new_j)
m['order'] = json.loads(text)
out = json.dumps(data, ensure_ascii=False, indent=1 if '\n "' in raw or '\n {' in raw else None)
open(path, 'w', encoding='utf-8', newline='').write(out + ('\n' if raw.endswith('\n') else ''))
print('ok')
