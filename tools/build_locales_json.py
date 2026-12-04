#!/usr/bin/env python3
"""Merges the extra store listings into store/locales_all.json: ASC locale code -> fields.
Run from the repo root: python3 tools/build_locales_json.py"""
import importlib.util, json, re, sys
sys.path.insert(0, "store")
from localized_listings import LOCALES, LIMITS  # noqa: E402

def load(n):
    spec = importlib.util.spec_from_file_location(f"x{n}", f"store/extra_locales_{n}.py")
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    return m.LOCALES_EXTRA

extra = {}
for n in (1, 2, 3, 4):
    extra.update(load(n))

md = open("store/listing.md", encoding="utf-8").read()
def row(field):
    return re.search(r"\| " + field + r" \| `(.*?)` \|", md).group(1)
blocks = re.findall(r"```\n(.*?)\n```", md, re.S)
english = dict(name=row("App name"), subtitle=row("Subtitle"), keywords=row("Keywords"), promo=row("Promotional text"))
english["description"] = next(b for b in blocks if b.startswith("Speech to text without"))
english["whatsnew"] = next(b for b in blocks if b.startswith("• Select several notes"))

# Variants of a language already written.
for loc in ("English (Australia)", "English (Canada)", "English (U.K.)"):
    extra[loc] = dict(english)
extra["French (Canada)"] = dict(LOCALES["French"])
extra["Portuguese (Portugal)"] = dict(LOCALES["Portuguese (Brazil)"])
extra["Spanish (Spain)"] = dict(LOCALES["Spanish (Mexico)"])

CODES = {
 "Arabic": "ar-SA", "Bangla": "bn-BD", "Catalan": "ca", "Chinese (Simplified)": "zh-Hans", "Chinese (Traditional)": "zh-Hant",
 "Croatian": "hr", "Czech": "cs", "Danish": "da", "Dutch": "nl-NL", "English (Australia)": "en-AU", "English (Canada)": "en-CA",
 "English (U.K.)": "en-GB", "Finnish": "fi", "French (Canada)": "fr-CA", "Greek": "el", "Gujarati": "gu-IN", "Hebrew": "he",
 "Hindi": "hi", "Hungarian": "hu", "Indonesian": "id", "Italian": "it", "Japanese": "ja", "Kannada": "kn-IN", "Korean": "ko",
 "Malay": "ms", "Malayalam": "ml-IN", "Marathi": "mr-IN", "Norwegian": "no", "Odia": "or-IN", "Polish": "pl",
 "Portuguese (Portugal)": "pt-PT", "Punjabi": "pa-IN", "Romanian": "ro", "Russian": "ru", "Slovak": "sk", "Slovenian": "sl-SI",
 "Spanish (Spain)": "es-ES", "Swedish": "sv", "Tamil": "ta-IN", "Telugu": "te-IN", "Thai": "th", "Turkish": "tr",
 "Ukrainian": "uk", "Urdu": "ur-PK", "Vietnamese": "vi",
}
missing = set(CODES) - set(extra)
if missing:
    sys.exit(f"missing: {sorted(missing)}")
out, bad = {}, False
for name, code in CODES.items():
    d = extra[name]
    for f, lim in LIMITS.items():
        if len(d[f]) > lim:
            print("TOO LONG", name, f, len(d[f])); bad = True
    if ", " in d["keywords"]:
        print("space in keywords", name); bad = True
    out[code] = dict(language=name, **{k: d[k] for k in ("name", "subtitle", "keywords", "promo", "description", "whatsnew")})
json.dump(out, open("store/locales_all.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out), "locales written", "WITH PROBLEMS" if bad else "ok")
sys.exit(1 if bad else 0)
