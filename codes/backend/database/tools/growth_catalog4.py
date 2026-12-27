"""Writes database/seeders/catalog_growth4.sql: the vegetables, shak, fruit and fish sold in Bangladesh that the catalogue lacked
(December 2026), and numbers for local foods that had none. Figures come from the Food Composition Table for Bangladesh (tools/bd_fct.py)
where it has the food, else from USDA SR Legacy by id, else there are none: a food is never given a relative's numbers. Seasons only
where a source names the months (Hortex Foundation export list 2019, Banglapedia, dkrisi.com and AIS). No verdicts: those need a reviewer.

    USDA_SR_DIR=/path/to/FoodData_Central_sr_legacy_food_csv_2018-04 python3 growth_catalog4.py > ../seeders/catalog_growth4.sql
"""
import json

import bd_fct
import growth_catalog as g

RAW, BOILED = ("raw", "Raw", "কাঁচা"), ("boiled", "Boiled", "সেদ্ধ")
RAINY = [5, 6, 7, 8, 9, 10]


def bd(code, kind=RAW):
    return (*kind, "bd-fct", code)


def us(fdc, kind=RAW):
    return (*kind, "usda-sr", str(fdc))


DRIED = ("dried", "Dried", "শুকনো")
# category, subcategory, origin, usual price band, allergen, then the foods: (slug, en, bn, forms, season)
GROUPS = [
    ("vegetables", "gourds-pods", "local", 1, None, [
        ("kakrol", "Teasle gourd (kakrol)", "কাঁকরোল", [bd("03_0022"), bd("03_0039", BOILED)], RAINY),
        ("chalkumra", "Ash gourd (chalkumra)", "চালকুমড়া", [bd("03_0015")], RAINY),
        ("data", "Stem amaranth (data)", "ডাঁটা", [bd("03_0001")], None),
        ("kolar-mocha", "Banana flower (kolar mocha)", "কলার মোচা", [], None),
        ("kolar-thor", "Banana stem (kolar thor)", "কলার থোড়", [], None),
        ("kacha-kathal", "Green jackfruit (enchor)", "কাঁচা কাঁঠাল (এঁচোড়)", [], None),
        ("kacha-am", "Green mango (kacha am)", "কাঁচা আম", [], None),
        ("kamranga-shim", "Winged bean (kamranga shim)", "কামরাঙা শিম", [us(170476), us(170477, BOILED)], None),
        ("shapla", "Water lily stem (shapla)", "শাপলা", [], None),
        ("bombay-morich", "Naga chilli (bombay morich)", "বোম্বাই মরিচ", [], None),
    ]),
    ("vegetables", "roots", "local", 1, None, [
        ("kochur-loti", "Taro runners (kochur loti)", "কচুর লতি", [], None),
        ("kochur-mukhi", "Taro corms (kochur mukhi)", "কচুর মুখি", [bd("05_0001")], None),
        ("ol-kochu", "Elephant foot yam (ol kochu)", "ওলকচু", [bd("05_0003")], None),
        ("man-kochu", "Giant taro (man kochu)", "মানকচু", [bd("05_0004")], None),
        ("gach-alu", "Yam (gach alu, mete alu)", "গাছ আলু (মেটে আলু)", [bd("05_0010")], None),
        ("shimul-alu", "Cassava (shimul alu)", "শিমুল আলু (কাসাভা)", [us(169985)], None),
        ("shalgom", "Turnip (shalgom)", "শালগম", [bd("03_0032")], None),
        ("shakalu", "Yam bean (shakalu)", "শাকালু (শাঁখ আলু)", [us(170073)], None),
    ]),
    ("vegetables", "leafy", "local", 1, None, [
        ("data-shak", "Green amaranth (data shak)", "ডাঁটা শাক", [bd("04_0005"), bd("04_0033", BOILED)], None),
        ("note-shak", "Slender amaranth (note shak)", "নটে শাক", [bd("04_0024"), bd("04_0034", BOILED)], None),
        ("kata-note-shak", "Spiny amaranth (kata note shak)", "কাঁটানটে শাক", [bd("04_0003")], None),
        ("lau-shak", "Bottle gourd leaves (lau shak)", "লাউ শাক", [bd("04_0010")], None),
        ("kumra-shak", "Pumpkin leaves (kumra shak)", "মিষ্টি কুমড়া শাক", [bd("04_0022")], None),
        ("mula-shak", "Radish leaves (mula shak)", "মুলা শাক", [bd("04_0023")], None),
        ("pat-shak", "Jute leaves (pat shak)", "পাট শাক", [bd("04_0021")], None),
        ("helencha-shak", "Helencha (water herb)", "হেলেঞ্চা শাক", [bd("04_0031")], None),
        ("malancha-shak", "Alligator weed (malancha shak)", "মালঞ্চ শাক", [bd("04_0002")], None),
        ("methi-shak", "Fenugreek leaves (methi shak)", "মেথি শাক", [bd("04_0019")], None),
        ("dheki-shak", "Fern shoots (dheki shak)", "ঢেঁকি শাক", [bd("04_0018")], None),
        ("thankuni", "Asian pennywort (thankuni)", "থানকুনি পাতা", [bd("07_0012")], None),
        ("gima-shak", "Gima shak (bitter leaf)", "গিমা শাক", [bd("04_0016")], None),
        ("bokful-shak", "Agati leaves (bokful shak)", "বকফুল শাক", [bd("04_0001")], None),
        ("misti-alu-shak", "Sweet potato leaves (misti alu shak)", "মিষ্টি আলু শাক", [bd("04_0026")], None),
        ("bathua-shak", "Lamb's quarters (bathua shak)", "বথুয়া শাক", [us(169244), us(169245, BOILED)], None),
        ("nunia-shak", "Purslane (nunia shak)", "নুনিয়া শাক", [us(169274), us(169275, BOILED)], None),
        ("motor-shak", "Pea shoots (motor shak)", "মটর শাক", [], None),
        ("chola-shak", "Chickpea leaves (chola shak)", "ছোলা শাক", [], None),
        ("telakucha-shak", "Ivy gourd leaves (telakucha shak)", "তেলাকুচা শাক", [], None),
        ("pudina", "Mint leaves (pudina)", "পুদিনা পাতা", [us(173475)], None),
        ("bilati-dhonepata", "Long coriander (bilati dhonepata)", "বিলাতি ধনেপাতা", [], None),
        ("china-shak", "Bok choy (china shak)", "চায়না শাক (বক চয়)", [us(170390), us(170391, BOILED)], None),
    ]),
    ("vegetables", "leafy", "imported", 2, None, [
        ("china-cabbage", "Chinese cabbage (napa)", "চায়না বাঁধাকপি", [us(169979), us(169980, BOILED)], None),
        ("red-cabbage", "Red cabbage", "লাল বাঁধাকপি", [us(169977), us(169978, BOILED)], None),
        ("celery", "Celery", "সেলারি", [us(169988)], None),
        ("leek", "Leek", "লিক", [us(169246), us(168426, BOILED)], None),
    ]),
    ("vegetables", "gourds-pods", "imported", 3, None, [
        ("asparagus", "Asparagus", "অ্যাসপারাগাস", [us(168389)], None),
        ("brussels-sprouts", "Brussels sprouts", "ব্রাসেলস স্প্রাউট", [us(170383)], None),
        ("baby-corn", "Baby corn", "বেবি কর্ন", [], None),
        ("snow-peas", "Snow peas", "স্নো পি (খোসাসহ মটর)", [us(170010), us(170011, BOILED)], None),
    ]),
    ("fruits", "local", "local", None, None, [
        ("amra", "Hog plum (amra)", "আমড়া", [bd("08_0016")], RAINY),
        ("lotkon", "Burmese grape (lotkon)", "লটকন", [], [6, 7]),
        ("kodbel", "Kodbel (elephant apple)", "কদবেল", [bd("08_0011")], [9, 10, 11, 12]),
        ("chalta", "Chalta (dillenia)", "চালতা", [], [8, 9, 10, 11, 12]),
        ("dewa", "Monkey jack (dewa)", "ডেউয়া", [bd("08_0028")], [5, 6, 7]),
        ("karamcha", "Karanda (karamcha)", "করমচা", [], [8, 9, 10]),
        ("jamrul", "Wax apple (jamrul)", "জামরুল", [bd("08_0019")], [5, 6, 7]),
        ("golap-jam", "Rose apple (golap jam)", "গোলাপজাম", [bd("08_0020")], None),
        ("kau", "Cowa (kau fol)", "কাউফল", [], None),
        ("tal", "Palmyra fruit (paka tal)", "পাকা তাল", [bd("08_0034")], None),
        ("taler-shas", "Ice apple (taler shas)", "তালের শাঁস", [bd("08_0033")], None),
        ("nona-ata", "Bullock's heart (nona ata)", "নোনা আতা", [bd("08_0006")], None),
        ("bilati-gab", "Velvet apple (bilati gab)", "বিলাতি গাব", [bd("08_0036")], None),
        ("arboroi", "Star gooseberry (arboroi)", "অড়বরই", [], None),
        ("paniphal", "Water caltrop (paniphal)", "পানিফল", [], [9, 10, 11, 12, 1]),
        ("ashphal", "Longan (ashphal)", "আঁশফল (লংগান)", [us(169089)], None),
        ("rambutan", "Rambutan", "রাম্বুটান", [], None),
        ("chukur", "Roselle (chukur, tok fol)", "চুকুর (টক ফল)", [us(168170)], None),
    ]),
    ("fruits", "citrus-melon", "local", None, None, [
        ("futi", "Snap melon (futi)", "ফুটি", [bd("08_0027")], None),
        ("satkora", "Satkora (Sylhet citrus)", "সাতকরা", [], None),
        ("mosambi", "Sweet lime (mosambi)", "মোসাম্বি", [bd("08_0023")], None),
        ("grapefruit", "Grapefruit", "গ্রেপফ্রুট", [us(174673)], None),
    ]),
    ("fruits", "imported", "imported", 3, None, [
        ("mangosteen", "Mangosteen", "ম্যাঙ্গোস্টিন", [], None),
        ("durian", "Durian", "ডুরিয়ান", [us(168192)], None),
        ("soursop", "Soursop", "টক আতা (সাওয়ারসপ)", [us(167761)], None),
        ("nectarine", "Nectarine", "নেক্টারিন", [us(169914)], None),
        ("prunes", "Prunes (dried plums)", "শুকনো আলুবোখারা", [us(168162, DRIED)], None),
        ("dried-apricot", "Dried apricot", "শুকনো খুবানি", [us(173941, DRIED)], None),
    ]),
    ("proteins", "river-fish", "local", None, "fish", [
        ("shol", "Striped snakehead (shol)", "শোল মাছ", [bd("09_0067")], None),
        ("taki", "Spotted snakehead (taki)", "টাকি মাছ", [bd("09_0064")], None),
        ("gojar", "Giant snakehead (gojar)", "গজার মাছ", [], None),
        ("chitol", "Clown knifefish (chitol)", "চিতল মাছ", [bd("09_0019")], None),
        ("foli", "Bronze featherback (foli)", "ফলি মাছ", [bd("09_0011")], None),
        ("kalibaush", "Kalibaush (carp)", "কালিবাউশ মাছ", [bd("09_0012")], None),
        ("bata", "Bata fish", "বাটা মাছ", [bd("09_0009")], None),
        ("sarputi", "Olive barb (sarputi)", "সরপুঁটি মাছ", [bd("09_0006")], None),
        ("gonia", "Kuria labeo (gonia)", "গনিয়া মাছ", [bd("09_0037")], None),
        ("silver-carp", "Silver carp", "সিলভার কার্প মাছ", [bd("09_0062")], None),
        ("common-carp", "Common carp", "কার্পিও মাছ", [bd("09_0020")], None),
        ("grass-carp", "Grass carp", "গ্রাস কার্প মাছ", [], None),
        ("meni", "Mud perch (meni, bheda)", "মেনি (ভেদা) মাছ", [bd("09_0048")], None),
        ("bele", "Tank goby (bele)", "বেলে মাছ", [bd("09_0031")], None),
        ("baim", "Spiny eel (baim)", "বাইম মাছ", [], None),
        ("chapila", "River shad (chapila)", "চাপিলা মাছ", [bd("09_0034")], None),
        ("parshe", "Gold-spot mullet (parshe)", "পারশে মাছ", [bd("09_0045")], None),
    ]),
    ("proteins", "small-dried-fish", "local", None, "fish", [
        ("tengra", "Tengra (small catfish)", "টেংরা মাছ", [bd("09_0022")], None),
        ("gulsha", "Gulsha (small catfish)", "গুলশা মাছ", [bd("09_0027")], None),
        ("puti", "Pool barb (puti)", "পুঁটি মাছ", [bd("09_0007")], None),
        ("mola", "Mola carplet (mola)", "মলা মাছ", [bd("09_0043")], None),
        ("kachki", "River sprat (kachki)", "কাচকি মাছ", [bd("09_0025")], None),
        ("kajoli", "Gangetic ailia (kajoli)", "কাজলি মাছ", [bd("09_0026")], None),
        ("bacha", "Bacha (river catfish)", "বাচা মাছ", [bd("09_0013")], None),
        ("khalisha", "Banded gourami (khalisha)", "খলিশা মাছ", [bd("09_0032")], None),
        ("chela", "Razorbelly minnow (chela)", "চেলা মাছ", [bd("09_0040")], None),
        ("chanda", "Glassy perchlet (chanda)", "চান্দা মাছ", [bd("09_0016")], None),
        ("kakila", "Needlefish (kakila)", "কাকিলা মাছ", [bd("09_0063")], None),
        ("fesha", "Hairfin anchovy (fesha)", "ফ্যাসা মাছ", [bd("09_0002")], None),
    ]),
    ("proteins", "seafood", "local", None, "fish", [
        ("poa", "Croaker (poa)", "পোয়া মাছ", [bd("09_0021")], None),
        ("surma", "King mackerel (surma)", "সুরমা মাছ", [bd("09_0036")], None),
        ("lakkha", "Indian threadfin (lakkha)", "লাক্ষা মাছ", [bd("09_0035")], None),
        ("loitta", "Bombay duck (loitta)", "লইট্টা মাছ", [], None),
    ]),
    ("proteins", "seafood", "local", 3, "shellfish", [
        ("squid", "Squid", "স্কুইড", [us(174223)], None),
        ("lobster", "Spiny lobster", "লবস্টার", [us(174211)], None),
    ]),
    ("lentils", "nuts-seeds", "local", 1, None, [
        ("kathal-bichi", "Jackfruit seeds (kathaler bichi)", "কাঁঠালের বিচি", [bd("06_0008")], [5, 6, 7, 8]),
    ]),
    ("kitchen", "spices", "local", None, None, [
        ("chui-jhal", "Chui jhal (pepper stem)", "চুই ঝাল", [], None),
    ]),
]

# local foods already in the catalogue without a single number
FILLED = {
    "potol": [bd("03_0018")], "chichinga": [bd("03_0020")], "kacha-pepe": [bd("03_0025")], "kolmi-shak": [bd("04_0030")],
    "amloki": [bd("08_0012")], "bel": [bd("08_0043", ("ripe", "Ripe", "পাকা"))], "khesari": [bd("02_0007", ("dry", "Dry, uncooked", "শুকনো, রান্না ছাড়া"))],
    "koi": [bd("09_0017")], "pabda": [bd("09_0014")], "pangas": [bd("09_0047")], "rupchanda": [bd("09_0052")],
}
FILLED_MORE = {"chingri": [("raw-golda", "Golda (river prawn), raw", "গলদা, কাঁচা", "bd-fct", "09_0054"), ("raw-bagda", "Bagda (tiger prawn), raw", "বাগদা, কাঁচা", "bd-fct", "09_0055")]}
METHODS = {"raw": "raw", "boiled": "boiled", "raw-golda": "raw", "raw-bagda": "raw"}


def forms_sql(slug, forms):
    for form, en, bn, source, ref in forms:
        numbers = json.dumps(bd_fct.per100(ref)) if source == "bd-fct" else g.per100(ref)
        method = METHODS.get(form)
        yield ("INSERT INTO food_variants (food_id, slug, name, is_default, per_100g, source, source_ref, method, sort) "
               f"SELECT f.id, {g.q(form)}, {g.jb(en, bn)}, NOT EXISTS (SELECT 1 FROM food_variants x WHERE x.food_id = f.id), {g.q(numbers)}::jsonb, {g.q(source)}, {g.q(ref)}, "
               f"{g.q(method) if method else 'NULL'}, (SELECT COALESCE(max(sort), -1) + 1 FROM food_variants x WHERE x.food_id = f.id) FROM foods f WHERE f.slug = {g.q(slug)} ON CONFLICT (food_id, slug) DO NOTHING;")


def food_sql(group, food):
    category, kind, origin, cost, allergen, _ = group
    slug, en, bn, forms, season = food
    yield (f"INSERT INTO foods (slug, category_id, subcategory_id, name, origin, season, cost_band) SELECT {g.q(slug)}, c.id, s.id, {g.jb(en, bn)}, {g.q(origin)}, "
           f"{g.q(json.dumps(season)) + '::jsonb' if season else 'NULL'}, {cost or 'NULL'} FROM food_categories c JOIN food_subcategories s ON s.category_id = c.id AND s.slug = {g.q(kind)} "
           f"WHERE c.slug = {g.q(category)} ON CONFLICT (slug) DO NOTHING;")
    if allergen:
        yield f"INSERT INTO food_allergens (food_id, allergen) SELECT f.id, {g.q(allergen)} FROM foods f WHERE f.slug = {g.q(slug)} ON CONFLICT DO NOTHING;"
    yield from forms_sql(slug, forms)


if __name__ == "__main__":
    foods = [(group, food) for group in GROUPS for food in group[5]]
    print(f"-- {len(foods)} vegetables, shak, fruits and fish sold in Bangladesh that the catalogue lacked (2026-12-27), and numbers for {len(FILLED)} local foods that had none.")
    print("-- Figures: Food Composition Table for Bangladesh 2013 (bd-fct, by its food code), else USDA SR Legacy by id, else none. No verdicts until reviewed.")
    print("-- Generated by database/tools/growth_catalog4.py. Idempotent. Run by migration 0086 and the seeder.\n")
    for group, food in foods:
        print("\n".join(food_sql(group, food)))
    for slug, forms in [*FILLED.items(), *FILLED_MORE.items()]:
        print("\n".join(forms_sql(slug, forms)))
