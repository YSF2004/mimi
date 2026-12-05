import Foundation

/// How an ingredient is sold in a typical US supermarket.
///
/// `amount` is in the same unit the recipes use for that ingredient (grams, ml, tbsp, tsp,
/// cloves or pieces), and on the same basis its price uses: rice and dried beans are priced
/// dry and used cooked, so their bag is stated in cooked grams. The sizes are common shelf
/// sizes, not a particular store's, and the app says so.
public struct Pack: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// A sealed pack: a block, can, jar, bag, bottle, box or tray.
        case pack
        /// A whole thing picked up loose: an onion, an avocado, a head of garlic.
        case piece
        /// Cut or weighed to order at the counter, so nothing is left over.
        case byWeight
    }

    public let kind: Kind
    public let amount: Double
    public let one: String
    public let many: String
    /// The size on the label, "14 oz". Nil for loose things.
    public let size: String?

    public init(kind: Kind, amount: Double, one: String, many: String? = nil, size: String? = nil) {
        self.kind = kind
        self.amount = amount
        self.one = one
        self.many = many ?? one + "s"
        self.size = size
    }
}

private let gramsPerOunce = 28.3495

private func pack(_ ounces: Double, _ one: String, _ many: String? = nil, size: String? = nil) -> Pack {
    Pack(kind: .pack, amount: ounces * gramsPerOunce, one: one, many: many, size: size ?? "\(Format.number(ounces)) oz")
}

/// A pack stated in the recipe's own unit (ml, tbsp, tsp, pieces).
private func pack(amount: Double, _ one: String, _ many: String? = nil, size: String) -> Pack {
    Pack(kind: .pack, amount: amount, one: one, many: many, size: size)
}

/// Bought dry, used cooked: the bag in cooked grams.
private func dryBag(pounds: Double, yield: Double) -> Pack {
    Pack(kind: .pack, amount: pounds * 453.592 * yield, one: "bag", size: "\(Format.number(pounds)) lb, dry")
}

private func piece(_ grams: Double, _ one: String, _ many: String? = nil) -> Pack {
    Pack(kind: .piece, amount: grams, one: one, many: many)
}

private let counter = Pack(kind: .byWeight, amount: 0, one: "", size: nil)

/// tbsp in a jar or bottle that holds `ounces` by weight (thick sauces: about 15 g a tbsp).
private func tbspIn(_ ounces: Double) -> Double { (ounces * gramsPerOunce / 15).rounded(.down) }

public enum Packs {
    public static let byName: [String: Pack] = [
        // Meat and fish
        "Ahi tuna": counter,
        "Salmon fillet": counter,
        "Sirloin steak": counter,
        "Chicken breast": pack(24, "pack", size: "about 1.5 lb"),
        "Chicken thigh": pack(24, "pack", size: "about 1.5 lb"),
        "Pork chop": pack(20, "pack", size: "about 1.25 lb"),
        "Ground beef": pack(16, "pack", size: "1 lb"),
        "Ground turkey": pack(16, "pack", size: "1 lb"),
        "Shrimp": pack(16, "bag", size: "1 lb, frozen"),
        "Char siu bits": pack(8, "pack"),
        "Canned tuna": pack(5, "can"),

        // Produce
        "Avocado": Pack(kind: .piece, amount: 1, one: "avocado"),
        "Bell pepper": piece(160, "pepper"),
        "Broccoli": piece(300, "crown"),
        "Cabbage": piece(900, "head"),
        "Carrot": pack(16, "bag", size: "1 lb"),
        "Cucumber": piece(300, "cucumber"),
        "Garlic": Pack(kind: .piece, amount: 10, one: "head"),
        "Lemon wedge": Pack(kind: .piece, amount: 6, one: "lemon"),
        "Lime wedge": Pack(kind: .piece, amount: 6, one: "lime"),
        "Mushrooms": pack(8, "pack"),
        "Onion": piece(150, "onion"),
        "Potatoes": piece(225, "potato", "potatoes"),
        "Romaine": piece(400, "head"),
        "Scallion": Pack(kind: .piece, amount: 7, one: "bunch", many: "bunches"),
        "Shredded carrot": pack(10, "bag"),
        "Tomato": piece(150, "tomato", "tomatoes"),
        "Zucchini": piece(200, "zucchini", "zucchini"),
        "Green beans": pack(12, "bag"),

        // Dairy and eggs
        "Butter": pack(amount: 32, "box", "boxes", size: "1 lb, 4 sticks"),
        "Cheddar": pack(8, "block"),
        "Eggs": Pack(kind: .pack, amount: 12, one: "dozen", many: "dozen"),
        "Feta": pack(6, "tub"),
        "Firm tofu": pack(14, "block"),
        "Greek yogurt": pack(32, "tub"),
        "Heavy cream": pack(amount: 16, "carton", size: "8 fl oz"),
        "Parmesan": pack(5, "wedge"),
        "Shredded cheese": pack(8, "bag"),
        "Sour cream": pack(amount: tbspIn(16), "tub", size: "16 oz"),
        "Tzatziki": pack(amount: tbspIn(8), "tub", size: "8 oz"),

        // Bakery
        "Bread slice": pack(amount: 20, "loaf", "loaves", size: "20 slices"),
        "Burger bun": pack(amount: 8, "pack", size: "8 buns"),
        "Corn tortilla": pack(amount: 30, "pack", size: "30 tortillas"),
        "Flour tortilla": pack(amount: 10, "pack", size: "10 tortillas"),
        "Pita": pack(amount: 6, "pack", size: "6 pitas"),

        // Grains, beans and dry goods
        "Cooked rice": dryBag(pounds: 2, yield: 2.6),
        "Black beans": dryBag(pounds: 1, yield: 2.4),
        "Kidney beans": dryBag(pounds: 1, yield: 2.4),
        "Pinto beans": dryBag(pounds: 1, yield: 2.4),
        "White beans": dryBag(pounds: 1, yield: 2.4),
        "Chickpeas": Pack(kind: .pack, amount: 240, one: "can", size: "15 oz"),
        "Dried pasta": pack(16, "box", "boxes", size: "1 lb"),
        "Rice noodles": pack(14, "pack"),
        "Quinoa": pack(12, "bag"),
        "Green lentils": pack(16, "bag", size: "1 lb"),
        "Red lentils": pack(16, "bag", size: "1 lb"),
        "Breadcrumbs": pack(15, "can"),
        "Peanuts": pack(16, "jar"),
        "Pumpkin seeds": pack(8, "bag"),

        // Cans and jars
        "Crushed tomatoes": pack(28, "can"),
        "Diced tomato": pack(14.5, "can"),
        "Enchilada sauce": pack(10, "can"),
        "Marinara": pack(24, "jar"),
        "Olives": pack(6, "jar"),
        "Roasted peppers": pack(12, "jar"),
        "Chicken broth": pack(amount: 946, "carton", size: "32 fl oz"),
        "Vegetable broth": pack(amount: 946, "carton", size: "32 fl oz"),
        "Coconut milk": pack(amount: 400, "can", size: "13.5 fl oz"),

        // Frozen
        "Edamame": pack(12, "bag"),
        "Frozen peas": pack(12, "bag"),
        "Frozen spinach": pack(10, "box", "boxes"),
        "Peas and carrots": pack(12, "bag"),
        "Roasted vegetable mix": pack(12, "bag"),

        // Oils, sauces and spices
        "Olive oil": pack(amount: 33, "bottle", size: "16.9 fl oz"),
        "Sesame oil": pack(amount: 30, "bottle", size: "5 fl oz"),
        "Soy sauce": pack(amount: 20, "bottle", size: "10 fl oz"),
        "Ginger-soy sauce": pack(amount: 20, "bottle", size: "10 fl oz"),
        "Teriyaki sauce": pack(amount: 20, "bottle", size: "10 fl oz"),
        "Sesame sauce": pack(amount: 20, "bottle", size: "10 fl oz"),
        "Miso glaze": pack(amount: 20, "bottle", size: "10 fl oz"),
        "Tahini dressing": pack(amount: 20, "bottle", size: "10 fl oz"),
        "Lemon dressing": pack(amount: 32, "bottle", size: "16 fl oz"),
        "Chimichurri": pack(amount: 16, "jar", size: "8 fl oz"),
        "Pesto": pack(amount: tbspIn(6), "jar", size: "6 oz"),
        "Green curry paste": pack(amount: tbspIn(4), "jar", size: "4 oz"),
        "Chipotle in adobo": pack(amount: tbspIn(7), "can", size: "7 oz"),
        "Salsa": pack(amount: tbspIn(16), "jar", size: "16 oz"),
        "Ketchup": pack(amount: tbspIn(20), "bottle", size: "20 oz"),
        "Mayo": pack(amount: tbspIn(30), "jar", size: "30 oz"),
        "Mustard": pack(amount: tbspIn(8), "bottle", size: "8 oz"),
        "Curry powder": pack(amount: 28, "jar", size: "2 oz"),
        "Chili spice blend": pack(amount: 26, "jar", size: "2.5 oz"),
        "Warm spice blend": pack(amount: 24, "jar", size: "2 oz"),
        "Sesame seeds": pack(amount: 19, "jar", size: "2 oz"),
    ]
}

/// What to put in the basket for one grocery row: how many packs, what they cost and what's left.
public struct PackPlan: Hashable, Sendable {
    public let pack: Pack
    /// Whole packs or pieces to buy. 0 for counter items, which are cut to the amount.
    public let count: Int
    /// The estimated price of what's bought, at the row's own price per unit.
    public let cents: Int
    /// What's left after the recipe, in the row's unit.
    public let leftover: Double

    /// What to pick up: "1 block (14 oz)", "2 onions", "about 11 oz at the counter".
    public func text(needed: Double) -> String {
        switch pack.kind {
        case .byWeight:
            return "about \(Format.weight(grams: needed)) at the counter"
        case .piece, .pack:
            let noun = count == 1 ? pack.one : pack.many
            let size = pack.size.map { " (\($0))" } ?? ""
            return "\(count) \(noun)\(size)"
        }
    }

    /// The share of what's bought that the recipe doesn't use, 0 to 1.
    public var leftoverShare: Double {
        let bought = Double(count) * pack.amount
        return bought > 0 ? max(0, leftover / bought) : 0
    }
}

/// The pack plan for a row, or nil when Mimi doesn't know how it's sold.
public func packPlan(for row: GroceryRow) -> PackPlan? {
    guard let pack = Packs.byName[row.name], row.quantity > 0 else { return nil }
    if pack.kind == .byWeight || pack.amount <= 0 {
        return PackPlan(pack: pack, count: 0, cents: row.priceCents, leftover: 0)
    }
    // 1% slack, so 400.0000001 g of a 400 g pack is one pack, not two.
    let count = max(1, Int((row.quantity / pack.amount - 0.01).rounded(.up)))
    let bought = Double(count) * pack.amount
    let cents = Int((Double(row.priceCents) * bought / row.quantity).rounded())
    return PackPlan(pack: pack, count: count, cents: max(row.priceCents, cents), leftover: bought - row.quantity)
}

/// What the rows cost at the register: whole packs, not just the share the dinners use.
public struct Checkout: Hashable, Sendable {
    /// What the dinners use, the same sum the list has always shown.
    public let usedCents: Int
    /// Whole packs; rows without a known pack count at what they use.
    public let registerCents: Int
    public var leftoverCents: Int { max(0, registerCents - usedCents) }
}

public func checkout(_ rows: [GroceryRow]) -> Checkout {
    Checkout(
        usedCents: rows.reduce(0) { $0 + $1.priceCents },
        registerCents: rows.reduce(0) { $0 + (packPlan(for: $1)?.cents ?? $1.priceCents) }
    )
}

extension Format {
    /// US weights for shoppers: "11 oz", "1.5 lb". Under a pound in whole ounces (at least 1).
    public static func weight(grams: Double) -> String {
        let ounces = grams / gramsPerOunce
        if ounces < 15.5 { return "\(max(1, Int(ounces.rounded()))) oz" }
        let pounds = (ounces / 16 * 4).rounded() / 4
        return "\(number(pounds)) lb"
    }
}
