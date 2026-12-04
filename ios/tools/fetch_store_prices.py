#!/usr/bin/env python3
"""Pull real US store prices for Mimi's sample-priced ingredients from Open Prices.

Open Prices (prices.openfoodfacts.org) is Open Food Facts' public database of shelf prices
that people log from stores and receipts. Each price has a store and a date. No account needed.

For each ingredient this script collects US prices from the last 12 months, keeps only those
it can turn into a price per gram (a known pack weight, or a loose price per kg) or per item,
drops outliers, and takes the median. An ingredient needs at least MIN_PRICES usable prices
from at least MIN_STORES different stores. Otherwise it keeps its sample price.

It also takes the same median within each U.S. Census region (Northeast, Midwest, South, West;
the regions BLS uses), from the state in each store's address, wherever a region alone has
enough prices. The app uses a region's median for people who shop there.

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
# A region's median replaces the national one in the app, so it needs a little more behind it.
MIN_REGION_PRICES = 5
MIN_REGION_STORES = 3
MAX_PAGES = 6

# name -> product categories to search, loose-produce categories, name keywords (any must match),
# name keywords to exclude, and whether the price is per item instead of per gram. `pieces` splits
# a per-item price: a lime or lemon cut into 8 wedges, so a wedge costs an eighth of one.
SPECS = {
    "Onion": dict(cats=["en:onions"], loose=["en:onions", "en:yellow-onions", "en:red-onions"], want=["onion"], avoid=["chopped", "fried", "crisp", "powder", "ring", "soup", "dip", "green"]),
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
    # Added Dec 2026: the most-used ingredients still on sample prices.
    # Shredded cheese: tried Dec 2026; 3 stores gave a $10/lb median, far above the BLS cheddar
    # average, so it stays a sample price until Open Prices has more.
    # "Shredded cheese": dict(cats=["en:shredded-cheeses", "en:grated-cheeses", "en:cheeses"], want=["shredded"], avoid=["parm", "romano", "pizza", "vegan"]),
    "Edamame": dict(cats=["en:edamame", "en:frozen-vegetables", "en:soybeans"], want=["edamame"], avoid=["dry roasted", "roasted", "snack", "pasta", "spaghetti", "chip", "crunch"]),
    "Firm tofu": dict(cats=["en:tofu", "en:tofus"], want=["tofu"], avoid=["silken", "baked", "smoked", "dessert", "skin", "noodle", "seasoned", "marinated", "puff"]),
    "Ground turkey": dict(cats=["en:ground-turkeys", "en:turkey-meats", "en:turkeys", "en:poultries"], want=["ground turkey"], avoid=["sausage", "patties", "patty", "burger", "meatball", "cooked", "chili"]),
    "Red lentils": dict(cats=["en:lentils", "en:red-lentils"], want=["red lentil"], avoid=["soup", "pasta", "chip", "meal", "curry", "rotini", "penne"]),
    "Breadcrumbs": dict(cats=["en:breadcrumbs", "en:bread-crumbs"], want=["bread crumb", "breadcrumb", "panko"], avoid=["stuffing", "coating mix", "gluten"]),
    "Frozen peas": dict(cats=["en:frozen-peas", "en:peas", "en:green-peas"], want=["pea"], avoid=["chickpea", "snap", "snow", "peanut", "split", "soup", "protein", "wasabi", "carrot", "black-eyed", "black eyed", "pigeon"]),
    "Enchilada sauce": dict(cats=["en:enchilada-sauces", "en:sauces"], want=["enchilada"], avoid=["kit", "meal", "frozen"]),
    "Rice noodles": dict(cats=["en:rice-noodles", "en:noodles", "en:asian-noodles"], want=["rice noodle", "rice stick", "pad thai", "vermicelli"], avoid=["kit", "sauce", "bowl", "cup", "meal", "soup", "instant"]),
    "Pumpkin seeds": dict(cats=["en:pumpkin-seeds", "en:seeds"], want=["pumpkin seed", "pepita"], avoid=["butter", "bar", "chocolate", "trail"]),
    "Roasted peppers": dict(cats=["en:roasted-red-peppers", "en:roasted-peppers", "en:peppers"], want=["roasted red pepper", "roasted pepper", "fire roasted pepper"], avoid=["dip", "hummus", "soup", "sauce", "spread", "pasta"]),
    "Salsa": dict(cats=["en:salsas", "en:salsa", "en:dips"], want=["salsa"], avoid=["queso", "dip mix", "cheese", "seasoning", "mix", "tortilla", "chip"]),
    "Heavy cream": dict(cats=["en:heavy-creams", "en:creams", "en:whipping-creams"], want=["heavy cream", "heavy whipping", "whipping cream"], avoid=["whipped", "topping", "sour", "ice", "coffee", "creamer", "spray", "aerosol"]),
    "Ketchup": dict(cats=["en:ketchup", "en:tomato-ketchups"], want=["ketchup", "catsup"], avoid=["packet", "mustard", "spicy", "sriracha"]),
    "Mustard": dict(cats=["en:mustards", "en:mustard"], want=["mustard"], avoid=["greens", "seed", "powder", "honey", "dressing", "sauce", "ground"]),
    "Pesto": dict(cats=["en:pestos", "en:pesto-sauces", "en:pesto"], want=["pesto"], avoid=["pasta", "chicken", "bread", "cracker", "pizza", "gnocchi", "ravioli"]),
    "Tzatziki": dict(cats=["en:tzatziki", "en:dips"], want=["tzatziki"], avoid=["chip", "mix", "seasoning"]),
    "Teriyaki sauce": dict(cats=["en:teriyaki-sauces", "en:sauces", "en:marinades"], want=["teriyaki"], avoid=["jerky", "chicken", "noodle", "bowl", "rice", "beef", "salmon", "seasoning", "mix"]),
    "Green curry paste": dict(cats=["en:curry-pastes", "en:pastes", "en:thai-curry-pastes"], want=["green curry"], avoid=["kit", "meal", "soup", "sauce"]),
    # Added Dec 2026 (2): more of the remaining sample-priced ingredients.
    "Garlic": dict(cats=["en:garlic"], loose="en:garlic", want=["garlic"], avoid=["powder", "salt", "minced", "bread", "sauce", "granulated", "roasted", "paste", "pepper", "peeled", "jar", "chopped", "crushed"]),
    "Corn tortilla": dict(cats=["en:corn-tortillas", "en:tortillas"], want=["corn tortilla"], avoid=["chip", "flour", "taco shell", "strip"]),
    "Flour tortilla": dict(cats=["en:flour-tortillas", "en:tortillas", "en:wheat-tortillas"], want=["flour tortilla", "tortillas"], avoid=["corn", "chip", "whole wheat", "low carb", "keto", "spinach", "tomato"]),
    "Burger bun": dict(cats=["en:hamburger-buns", "en:buns", "en:burger-buns"], want=["bun"], avoid=["hot dog", "sweet", "brioche", "pretzel", "gluten", "keto", "cinnamon"]),
    "Scallion": dict(cats=["en:spring-onions", "en:green-onions"], loose="en:spring-onions", want=["green onion", "scallion"], avoid=["dip", "chip", "cracker"]),
    "Sesame oil": dict(cats=["en:sesame-oils"], want=["sesame oil"], avoid=["chili", "blend"]),
    "Pita": dict(cats=["en:pita-breads", "en:pitas", "en:flatbreads"], want=["pita"], avoid=["chip", "cracker", "pocket sandwich"]),
    "Lime wedge": dict(cats=[], loose="en:limes", want=[], avoid=[], per_item=True, pieces=8),
    "Lemon wedge": dict(cats=[], loose="en:lemons", want=[], avoid=[], per_item=True, pieces=8),
}

# Grams per kitchen measure for the tablespoon-measured ingredients above.
GRAMS_PER_TBSP = {
    "Butter": 14.2, "Olive oil": 13.5, "Soy sauce": 16.0, "Mayo": 13.8, "Sour cream": 14.5,
    "Salsa": 16.0, "Heavy cream": 15.0, "Ketchup": 17.0, "Mustard": 15.0, "Pesto": 16.0,
    "Tzatziki": 15.0, "Teriyaki sauce": 18.0, "Green curry paste": 16.0, "Sesame oil": 13.6,
}


# U.S. Census regions, as BLS uses them.
REGIONS = {
    "northeast": "Connecticut Maine Massachusetts New_Hampshire Rhode_Island Vermont New_Jersey New_York Pennsylvania",
    "midwest": "Illinois Indiana Michigan Ohio Wisconsin Iowa Kansas Minnesota Missouri Nebraska North_Dakota South_Dakota",
    "south": "Delaware Florida Georgia Maryland North_Carolina South_Carolina Virginia District_of_Columbia West_Virginia "
             "Alabama Kentucky Mississippi Tennessee Arkansas Louisiana Oklahoma Texas",
    "west": "Arizona Colorado Idaho Montana Nevada New_Mexico Utah Wyoming Alaska California Hawaii Oregon Washington",
}
STATE_REGION = {state.replace("_", " "): region for region, states in REGIONS.items() for state in states.split()}


def region_of(location):
    """The Census region of a store, from the state named in its OpenStreetMap address."""
    parts = [p.strip() for p in (location.get("osm_display_name") or "").split(",")]
    for part in reversed(parts):
        if part in STATE_REGION:
            return STATE_REGION[part]
    return None


# Typical US weights for ingredients a recipe counts in pieces, so a per-gram shelf price can
# price one piece: a pita, a tortilla, a bun, a green onion, a clove of garlic.
GRAMS_PER_ITEM = {
    "Pita": 60.0, "Corn tortilla": 26.0, "Flour tortilla": 45.0, "Burger bun": 55.0,
    "Scallion": 15.0, "Garlic": 5.0,
}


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
    seen, obs = set(), []  # obs: (unit price, store, date, region)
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
            location = it.get("location") or {}
            store = f"{location.get('osm_name')} {location.get('osm_id')}" if location else f"location {it.get('location_id')}"
            obs.append((it["price"] / g, store, it["date"], region_of(location)))
    loose = spec.get("loose") or []
    for tag in [loose] if isinstance(loose, str) else loose:
        for it in prices({**base, "type": "CATEGORY", "category_tag": tag}):
            if it["id"] in seen or it.get("currency") != "USD":
                continue
            seen.add(it["id"])
            per = it.get("price_per")
            location = it.get("location") or {}
            store = f"{location.get('osm_name')} {location.get('osm_id')}" if location else f"location {it.get('location_id')}"
            if spec.get("per_item") and per == "UNIT":
                obs.append((it["price"] / spec.get("pieces", 1), store, it["date"], region_of(location)))
            elif not spec.get("per_item") and per == "KILOGRAM":
                obs.append((it["price"] / 1000, store, it["date"], region_of(location)))
    return summarize(obs)


def summarize(obs):
    """The median of these prices, or None without enough prices from enough stores."""
    if len(obs) < MIN_PRICES:
        return None
    # Drop prices far from the median (multi-buys, typos, bulk club packs gone wrong), then re-take it.
    mid = statistics.median(o[0] for o in obs)
    kept = [o for o in obs if mid / 4 <= o[0] <= mid * 4]
    stores = {o[1] for o in kept}
    if len(kept) < MIN_PRICES or len(stores) < MIN_STORES:
        return None
    dates = sorted(o[2] for o in kept)
    regions = {}
    for region in REGIONS:
        here = [o for o in kept if o[3] == region]
        here_stores = {o[1] for o in here}
        if len(here) >= MIN_REGION_PRICES and len(here_stores) >= MIN_REGION_STORES:
            here_dates = sorted(o[2] for o in here)
            regions[region] = dict(
                unit_price=statistics.median(o[0] for o in here), count=len(here), stores=len(here_stores),
                first=here_dates[0], last=here_dates[-1],
            )
    return dict(
        unit_price=statistics.median(o[0] for o in kept),
        count=len(kept), stores=len(stores), first=dates[0], last=dates[-1], regions=regions,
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
        status = "no" if result is None else (
            f"{result['count']} prices, {result['stores']} stores"
            + "".join(f"; {r} {v['count']}/{v['stores']}" for r, v in result["regions"].items())
        )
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
    def entry(name, r):
        per_item = SPECS[name].get("per_item", False)
        value = round(r["unit_price"] * 100, 4)
        field = "centsPerItem" if per_item else "centsPerGram"
        tbsp = GRAMS_PER_TBSP.get(name)
        extra = f", gramsPerTbsp: {tbsp}" if tbsp else ""
        item = GRAMS_PER_ITEM.get(name)
        extra += f", gramsPerItem: {item}" if item else ""
        return (
            f'"{name}": StorePrice({field}: {value}{extra}, priceCount: {r["count"]}, storeCount: {r["stores"]}, '
            f'firstDate: "{r["first"][:10]}", lastDate: "{r["last"][:10]}"),'
        )

    for name, r in sorted(found.items()):
        lines.append("        " + entry(name, r))
    lines += [
        "    ]",
        "",
        "    /// The same medians within one Census region, where that region alone has enough prices.",
        "    public static let byRegion: [PriceRegion: [String: StorePrice]] = [",
    ]
    for region in REGIONS:
        here = {n: r["regions"][region] for n, r in sorted(found.items()) if region in r["regions"]}
        if not here:
            lines.append(f"        .{region}: [:],")
            continue
        lines.append(f"        .{region}: [")
        lines += ["            " + entry(n, r) for n, r in here.items()]
        lines.append("        ],")
    lines += ["    ]", "}", ""]
    OUT.write_text("\n".join(lines))
    print(f"\n{len(found)} of {len(SPECS)} ingredients have store prices. Wrote {OUT}")


if __name__ == "__main__":
    main()
