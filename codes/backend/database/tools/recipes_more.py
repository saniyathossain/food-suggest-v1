"""Writes database/seeders/recipes_more.sql from one or more recipe JSON files in the shape of seeders/recipes.json (slug, title, summary,
kind, minutes, servings, difficulty, ingredients, steps, tips). Every ingredient's `food` must be a catalogue slug or null; the SQL links
each recipe to the foods it uses (recipe_foods), so its fit per condition is derived at read time. No photo yet (media_id NULL: the page
shows the stand-in artwork until one is added). Idempotent: ON CONFLICT DO NOTHING.

    python3 recipes_more.py ../seeders/recipes_more.json > ../seeders/recipes_more.sql
"""
import json
import sys


def q(text):
    return "'" + text.replace("'", "''") + "'"


def j(value):
    return q(json.dumps(value, ensure_ascii=False)) + "::jsonb"


def main(paths):
    recipes = []
    for path in paths:
        recipes += json.load(open(path, encoding="utf-8"))
    seen = set()
    print("-- More recipes: lighter home versions of everyday Bangladeshi dishes (database/seeders/recipes_more.json, written by")
    print("-- database/tools/recipes_more.py). Linked to the catalogue foods they use; their fit per condition is derived from those foods at read")
    print("-- time. General guidance only: no doses, no claims to treat. No photo yet (the page shows the artwork stand-in). Idempotent.\n")
    for index, r in enumerate(recipes):
        assert r["slug"] not in seen, r["slug"]
        seen.add(r["slug"])
        print(
            "INSERT INTO recipes (slug, kind, title, summary, prep_minutes, cook_minutes, servings, difficulty, ingredients, steps, tips, media_id, video_url, sort) VALUES ("
            f"{q(r['slug'])}, {q(r['kind'])}, {j(r['title'])}, {j(r['summary'])}, {r['prep_minutes']}, {r['cook_minutes']}, {r['servings']}, {q(r['difficulty'])}, "
            f"{j(r['ingredients'])}, {j(r['steps'])}, {j(r['tips'])}, NULL, NULL, 0) ON CONFLICT (slug) DO NOTHING;"
        )
        foods = sorted({i["food"] for i in r["ingredients"] if i["food"]})
        listed = ", ".join(q(slug) for slug in foods)
        print(f"INSERT INTO recipe_foods (recipe_id, food_id) SELECT r.id, f.id FROM recipes r JOIN foods f ON f.slug IN ({listed}) WHERE r.slug = {q(r['slug'])} ON CONFLICT DO NOTHING;\n")


if __name__ == "__main__":
    main(sys.argv[1:])
