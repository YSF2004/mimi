#!/usr/bin/env python3
"""Pull real US store prices for Mimi's sample-priced ingredients from Open Prices.

Open Prices (prices.openfoodfacts.org) is Open Food Facts' public database of shelf prices
that people log from stores and receipts. Each price has a store and a date. No account needed.

For each ingredient this script collects US prices from the last 12 months, keeps only those
it can turn into a price per gram (a known pack weight, or a loose price per kg) or per item,
drops outliers, and takes the median. An ingredient needs at least MIN_PRICES usable prices
from at least MIN_STORES different stores. Otherwise it keeps its sample price.

Writes ios/MimiCore/Sources/MimiCore/StorePrices.swift. Run from the repo root:
    python3 ios/tools/fetch_store_prices.py
"""
import datetime as dt
import json
import re
import statistics
import time
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://prices.openfoodfacts.org/api/v1/prices"
OUT = Path(__file__).resolve().parents[1] / "MimiCore/Sources/MimiCore/StorePrices.swift"
MIN_PRICES = 3
MIN_STORES = 2
MAX_PAGES = 6

# name -> product categories to search, loose-produce category, name keywords (any must match),
# name keywords to exclude, and whether the price is per item instead of per gram.
SPECS = {
    "Onion": dict(cats=["en:onions"], loose="en:onions", want=["onion"], avoid=["chopped", "fried", "crisp", "powder", "ring", "soup", "dip", "green"]),
    "Cucumber": dict(cats=["en:cucumbers"], loose="en:cucumbers", want=["cucumber"], avoid=["pickle"]),
    "Bell pepper": dict(cats=["en:sweet-peppers", "en:peppers"], loose="en:bell-peppers", want=["bell pepper", "sweet pepper"], avoid=["roasted", "jalape", "chili", "hot", "flake", "black", "ground", "stuffed", "corn"]),
    "Diced tomato": dict(cats=["en:canned-tomatoes"], want=["diced", "tomato"], avoid=["sauce", "paste", "soup", "ketchup", "sun"]),
    "Crushed tomatoes": dict(cats=["en:canned-tomatoes"], want=["crushed", "tomato"], avoid=["sauce", "paste", "soup", "ketchup", "sun"]),
    "Feta": dict(cats=["en:feta"], want=["feta"], avoid=[]),
    "Dried pasta": dict(cats=["en:pastas", "en:spaghetti", "en:dry-pastas"], want=["spaghetti", "penne", "pasta", "rotini", "fusilli", "linguine", "rigatoni", "macaroni"], avoid=["sauce", "salad", "fresh", "ravioli", "tortellini", "meal", "cheese", "gluten", "lasagna"]),
    "Chicken thigh": dict(cats=["en:chickens", "en:poultries"], want=["thigh"], avoid=["breaded", "nugget", "cooked", "fried", "wing"]),
    "Carrot": dict(cats=["en:carrots"], loose="en:carrots", want=["carrot"], avoid=["cake", "juice", "shredded"]),
    "Coconut milk": dict(cats=["en:coconut-milks"], want=["coconut milk"], avoid=["beverage", "drink", "yogurt", "creamer", "ice"]),
    "Olives": dict(cats=["en:olives"], want=["olive"], avoid=["oil", "stuffed", "tapenade"]),
    "Parmesan": dict(cats=["en:parmigiano-reggiano"], want=["parm"], avoid=[]),
    "Salmon fillet": dict(cats=["en:salmon-fillets", "en:salmons"], want=["salmon"], avoid=["smoked", "canned", "pink salmon", "pouch", "jerky", "lox", "burger", "cake"]),
    "Broccoli": dict(cats=["en:broccoli"], loose="en:broccoli", want=["broccoli"], avoid=["slaw", "rice", "soup", "cheese"]),
    "Quinoa": dict(cats=["en:quinoa"], want=["quinoa"], avoid=["bowl", "meal", "pasta", "chip", "bar"]),
    "Chickpeas": dict(cats=["en:canned-chickpeas", "en:chickpeas"], want=["chickpea", "garbanzo"], avoid=["hummus", "pasta", "snack", "roasted", "crisp", "flour"]),
    "Shrimp": dict(cats=["en:shrimps"], want=["shrimp"], avoid=["cocktail", "tempura", "breaded", "dumpling", "chip", "ramen", "sauce"]),
    "Green beans": dict(cats=["en:green-beans"], want=["green bean"], avoid=["casserole", "fried"]),
    "Green lentils": dict(cats=["en:lentils"], want=["lentil"], avoid=["soup", "pasta", "chip", "red", "meal", "curry"]),
    "Chicken broth": dict(cats=["en:chicken-broths"], want=["broth", "stock"], avoid=["concentrate", "bouillon", "cube", "powder", "soup"]),
    "Vegetable broth": dict(cats=["en:vegetable-broths"], want=["broth", "stock"], avoid=["concentrate", "bouillon", "cube", "powder", "soup"]),
    "Marinara": dict(cats=["en:pasta-sauces", "en:tomato-sauces"], want=["marinara", "pasta sauce", "tomato basil"], avoid=["pizza", "alfredo", "pesto", "vodka", "cheese"]),
    "Canned tuna": dict(cats=["en:canned-tunas"], want=["tuna"], avoid=["salad", "kit", "pouch", "creations", "sandwich"]),
    "Greek yogurt": dict(cats=["en:greek-style-yogurts"], want=["plain"], avoid=["vanilla", "strawberry", "honey", "blueberry", "peach", "cherry", "lemon", "coconut", "bar", "dip"]),
    "Frozen spinach": dict(cats=["en:spinachs", "en:frozen-vegetables"], want=["spinach"], avoid=["dip", "artichoke", "souffle", "pie", "pasta", "creamed", "baby"]),
    "Peanuts": dict(cats=["en:peanuts"], want=["peanut"], avoid=["butter", "brittle", "chocolate", "candy", "m&m", "cluster", "honey"]),
    "Mushrooms": dict(cats=["en:mushrooms"], loose="en:mushrooms", want=["mushroom"], avoid=["soup", "dried", "sauce", "jerky", "extract", "gummy", "coffee"]),
    "Zucchini": dict(cats=["en:zucchini"], loose="en:zucchini", want=["zucchini", "squash"], avoid=["bread", "noodle", "chip", "fries"]),
    "Cabbage": dict(cats=["en:cabbages"], loose="en:cabbages", want=["cabbage", "slaw"], avoid=["kimchi", "sauerkraut", "roll"]),
    "Mozzarella": dict(cats=["en:mozzarella"], want=["mozzarella"], avoid=["stick", "pizza", "fresh pearls"]),
    "Butter": dict(cats=["en:butters"], want=["butter"], avoid=["peanut", "almond", "apple", "cookie", "cashew", "shea", "garlic", "spread"]),
    "Olive oil": dict(cats=["en:olive-oils"], want=["olive oil"], avoid=["spray", "infused", "truffle"]),
    "Soy sauce": dict(cats=["en:soy-sauces"], want=["soy", "tamari", "shoyu"], avoid=["packet", "sweet", "dumpling", "marinade", "teriyaki", "noodle"]),
    "Mayo": dict(cats=["en:mayonnaises"], want=["mayo", "mayonnaise"], avoid=["chipotle", "sriracha", "garlic", "wasabi", "dressing", "spicy", "avocado", "packet"]),
    "Sour cream": dict(cats=["en:sour-creams"], want=["sour cream"], avoid=["dip", "onion", "chive"]),
    "Avocado": dict(cats=[], loose="en:avocados", want=[], avoid=[], per_item=True),
}

# Grams per kitchen measure for the tablespoon-measured ingredients above.
GRAMS_PER_TBSP = {"Butter": 14.2, "Olive oil": 13.5, "Soy sauce": 16.0, "Mayo": 13.8, "Sour cream": 14.5}


def fetch(params):
    url = API + "?" + urllib.parse.urlencode(params)
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                return json.load(r)
        except Exception:
            time.sleep(2 * (attempt + 1))
    raise RuntimeError(f"Open Prices did not answer: {url}")


def prices(params):
    items, page = [], 1
    while page <= MAX_PAGES:
        d = fetch({**params, "size": 100, "page": page})
        items += d.get("items", [])
        if page >= (d.get("pages") or 1):
            break
        page += 1
    return items


def grams(product):
    qty, unit = product.get("product_quantity"), (product.get("product_quantity_unit") or "").lower()
    if not qty or qty <= 0:
        return None
    # A real pack weight only: a bare number with no unit, or a few grams, is too often a count.
    if unit in ("g", "ml"):
        g = float(qty)
    elif unit in ("kg", "l"):
        g = float(qty) * 1000
    else:
        return None
    return g if g >= 20 else None


def collect(name, spec, since):
    base = {"location__osm_address_country_code": "US", "date__gte": since}
    seen, obs = set(), []  # obs: (unit price, store, date)
    for cat in spec["cats"]:
        for it in prices({**base, "product__categories_tags__contains": cat}):
            if it["id"] in seen or it.get("currency") != "USD":
                continue
            seen.add(it["id"])
            product = it.get("product") or {}
            title = (product.get("product_name") or "").lower()
            if spec["want"] and not any(w in title for w in spec["want"]):
                continue
            if any(a in title for a in spec["avoid"]):
                continue
            g = grams(product)
            if not g or spec.get("per_item"):
                continue
            store = (it.get("location") or {}).get("osm_name") or f"location {it.get('location_id')}"
            obs.append((it["price"] / g, store, it["date"]))
    if spec.get("loose"):
        for it in prices({**base, "type": "CATEGORY", "category_tag": spec["loose"]}):
            if it["id"] in seen or it.get("currency") != "USD":
                continue
            seen.add(it["id"])
            per = it.get("price_per")
            store = (it.get("location") or {}).get("osm_name") or f"location {it.get('location_id')}"
            if spec.get("per_item") and per == "UNIT":
                obs.append((it["price"], store, it["date"]))
            elif not spec.get("per_item") and per == "KILOGRAM":
                obs.append((it["price"] / 1000, store, it["date"]))
    if len(obs) < MIN_PRICES:
        return None
    # Drop prices far from the median (multi-buys, typos, bulk club packs gone wrong), then re-take it.
    mid = statistics.median(p for p, _, _ in obs)
    kept = [o for o in obs if mid / 4 <= o[0] <= mid * 4]
    stores = {s for _, s, _ in kept}
    if len(kept) < MIN_PRICES or len(stores) < MIN_STORES:
        return None
    dates = sorted(d for _, _, d in kept)
    return dict(
        unit_price=statistics.median(p for p, _, _ in kept),
        count=len(kept), stores=len(stores), first=dates[0], last=dates[-1],
    )


def month_label(iso):
    return dt.date.fromisoformat(iso[:10]).strftime("%b %Y")


def period_label(first, last):
    """ "Jun–Nov 2026" within a year, "Dec 2025–Nov 2026" across two. """
    a, b = dt.date.fromisoformat(first[:10]), dt.date.fromisoformat(last[:10])
    if a.year == b.year:
        return f"{a:%b}–{b:%b %Y}"
    return f"{a:%b %Y}–{b:%b %Y}"


def main():
    today = dt.date.today()
    since = (today.replace(day=1) - dt.timedelta(days=365)).replace(day=1).isoformat()
    found = {}
    for name, spec in SPECS.items():
        result = collect(name, spec, since)
        status = "no" if result is None else f"{result['count']} prices, {result['stores']} stores"
        print(f"{name:16} {status}")
        if result:
            found[name] = result
    first = min(r["first"] for r in found.values())
    last = max(r["last"] for r in found.values())

    lines = [
        f"// Generated by ios/tools/fetch_store_prices.py on {today.isoformat()}. Do not edit by hand.",
        "// Source: Open Prices by Open Food Facts (prices.openfoodfacts.org), US shelf prices people",
        "// logged from stores and receipts. Data licensed ODbL. Each entry is the median of real prices.",
        "",
        "public enum StorePrices {",
        '    /// The months the prices were logged in.',
        f'    public static let periodLabel = "{period_label(first, last)}"',
        "",
        "    public static let byName: [String: StorePrice] = [",
    ]
    for name, r in sorted(found.items()):
        per_item = SPECS[name].get("per_item", False)
        value = round(r["unit_price"] * 100, 4)
        field = "centsPerItem" if per_item else "centsPerGram"
        tbsp = GRAMS_PER_TBSP.get(name)
        extra = f", gramsPerTbsp: {tbsp}" if tbsp else ""
        lines.append(
            f'        "{name}": StorePrice({field}: {value}{extra}, priceCount: {r["count"]}, storeCount: {r["stores"]}, '
            f'firstDate: "{r["first"][:10]}", lastDate: "{r["last"][:10]}"),'
        )
    lines += ["    ]", "}", ""]
    OUT.write_text("\n".join(lines))
    print(f"\n{len(found)} of {len(SPECS)} ingredients have store prices. Wrote {OUT}")


if __name__ == "__main__":
    main()
