# NOVECOJIS kopš 0.99.2: grupu sadalījumu un vietas tagad raksta tools/regroup.py (visa ceļu nosegšana uz Zaubes ceļa).
# Ieraksta Kliģenes sastāvā (missions.json, roster) katram ceļu nosegšanas grupas kaujiniekam lauku "vieta" — kuru ceļu viņš sedz —
# un to pašu pasaka pavēles tekstā. Sadalījums: scenario.gd, COVER_SIDE.  Lietošana: python3 tools/roster_places.py project/assets/history/missions.json
import json, sys
PATH = sys.argv[1]
PLACES = {"Gulbis": "ceļš no Zaubes puses", "Asaris": "ceļš no Zaubes puses", "Līdaka": "ceļš no Taurupes puses", "Rubenis": "ceļš no Taurupes puses"}
data = json.load(open(PATH, encoding="utf-8"))
mission = [m for m in data if m["id"] == "kligene"][0]
for unit in mission["roster"]["grupas"]:
    for member in unit["dalibnieki"]:
        if member["iesauka"] in PLACES: member["vieta"] = PLACES[member["iesauka"]]
changes = [
 ("• „Līdaka” (šautene Mosin) — Ceļu nosegšana", "• „Līdaka” (šautene Mosin) — Ceļu nosegšana, ceļš no Taurupes puses"),
 ("• „Asaris” (rokas ložmetējs MG 34 un pistole) — Ceļu nosegšana", "• „Asaris” (rokas ložmetējs MG 34 un pistole) — Ceļu nosegšana, ceļš no Zaubes puses"),
 ("• „Rubenis” (snaiperšautene Mauser 98k ar optiku) — Ceļu nosegšana", "• „Rubenis” (snaiperšautene Mauser 98k ar optiku) — Ceļu nosegšana, ceļš no Taurupes puses"),
 ("• Ceļu nosegšana („Gulbis”): no aizsega nostāk no ceļa ar ložmetēju turēt zem uguns ceļu no Zaubes puses; otram pārim — ceļu no Taurupes puses.",
  "• Ceļu nosegšana („Gulbis”): „Gulbim” un „Asarim” no aizsega nostāk no ceļa ar ložmetēju turēt zem uguns ceļu no Zaubes puses; otram pārim — „Līdakam” un „Rubenim” — ceļu no Taurupes puses."),
]
done = 0
for block in mission["order"]:
    for key in ("text",):
        if isinstance(block.get(key), str):
            for old, new in changes:
                if old in block[key] and new not in block[key]:
                    block[key] = block[key].replace(old, new); done += 1
json.dump(data, open(PATH, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print("places", sum(1 for u in mission["roster"]["grupas"] for m in u["dalibnieki"] if "vieta" in m), "text changes", done)
