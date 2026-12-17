"""Builds assets/data/adhkar.json from a JSON export of Hisn al-Muslim.

Usage: python3 tool/build_adhkar.py path/to/adhkar.json

The wording is never rewritten. Only three things happen to each text:
wrapping brackets are removed, the evening wording and the repeat note are moved
to their own fields, and the repeat count is taken from the note when the source
number disagrees with it (item 9 of the morning list says seven times, count 1).
"""
import json
import re
import sys

source = json.load(open(sys.argv[1], encoding="utf-8"))
by_id = {c["id"]: c for c in source}

# Items of the shared morning/evening list that the source limits to one time.
MORNING_ONLY = {19, 20, 21}
EVENING_ONLY = {23}
COUNT_FIXES = {9: 7}


def clean(item, morning_list):
    text = item["text"].strip()
    evening = [e.strip() for e in re.findall(r"\[([^\]]*)\]", text)]
    evening = [re.sub(r"^وإذا أمسى قال:\s*", "", e) for e in evening]
    text = re.sub(r"\s*\[[^\]]*\]", "", text).strip()
    note = ""
    if text.startswith("(("):
        end = text.rindex("))")
        note = re.sub(r"[()]", "", text[end + 2:]).strip(" .")
        text = text[2:end].strip()
    elif text.startswith("( ") and text.rstrip(". ").endswith(")"):
        text = text.rstrip(". ")[2:-1].strip()
    else:
        found = re.search(r"\(([^()]*)\)\.?$", text)
        if found:
            note = found.group(1)
            text = text[:found.start()].strip()
    count = COUNT_FIXES.get(item["id"], item["count"]) if morning_list else item["count"]
    return {"id": item["id"], "text": text, "evening": evening, "note": note, "count": count}


shared = [clean(i, True) for i in by_id[1]["array"]]
morning = [{**i, "evening": []} for i in shared if i["id"] not in EVENING_ONLY]
evening = [i for i in shared if i["id"] not in MORNING_ONLY]
waking = [clean(i, False) for i in by_id[3]["array"]]

out = {
    "book": "حصن المسلم - سعيد بن علي بن وهف القحطاني",
    "categories": [
        {"id": "waking", "items": waking},
        {"id": "morning", "items": morning},
        {"id": "evening", "items": evening},
    ],
}
with open("assets/data/adhkar.json", "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=2)
    f.write("\n")
for c in out["categories"]:
    print(c["id"], len(c["items"]))
