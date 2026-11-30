import Foundation

public let samplePriceSource = "Sample prices · Nov 2026"

private func ing(_ id: String, _ name: String, _ qty: Double, _ unit: String, _ cents: Int) -> Ingredient {
    Ingredient(id: id, name: name, quantityPerServing: qty, unit: unit, priceCentsPerServing: cents)
}

public enum Fixtures {
    public static let featuredMealId = "miso-salmon-bowl"

    public static let meals: [Meal] = [
        Meal(
            id: "miso-salmon-bowl", name: "Miso salmon bowl",
            description: "Seared miso-glazed salmon over rice with avocado and charred broccoli.",
            photo: .asset("photo-salmon"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 32, kcal: 560, priceCentsPerServing: 485,
            ingredients: [
                ing("salmon-fillet", "Salmon fillet", 150, "g", 360),
                ing("rice-1", "Cooked rice", 180, "g", 35),
                ing("avocado-1", "Avocado", 0.5, "", 55),
                ing("broccoli-1", "Broccoli", 80, "g", 25),
                ing("miso-glaze", "Miso glaze", 1, "tbsp", 10),
            ],
            note: "Best when recovery is the priority.", priceSource: samplePriceSource
        ),
        Meal(
            id: "sesame-tofu-bowl", name: "Sesame tofu bowl",
            description: "Crisped sesame tofu over rice with carrot, edamame and a sesame sauce.",
            photo: .asset("photo-tofu"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 24, kcal: 480, priceCentsPerServing: 295,
            ingredients: [
                ing("tofu-firm", "Firm tofu", 200, "g", 120),
                ing("rice-2", "Cooked rice", 180, "g", 35),
                ing("carrot-1", "Shredded carrot", 50, "g", 20),
                ing("edamame-1", "Edamame", 60, "g", 70),
                ing("sesame-sauce", "Sesame sauce", 1, "tbsp", 50),
            ],
            note: "Keeps you near your nutrition goal.", priceSource: samplePriceSource
        ),
        Meal(
            id: "chicken-fajita-bowl", name: "Chicken fajita bowl",
            description: "Seared chicken breast with peppers, onion, rice, salsa and lime.",
            photo: .gradient(fromHex: 0xF4B25F, toHex: 0xB4510F), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 35, kcal: 520, priceCentsPerServing: 520,
            ingredients: [
                ing("chicken-breast-1", "Chicken breast", 180, "g", 380),
                ing("bell-pepper-1", "Bell pepper", 80, "g", 45),
                ing("onion-1", "Onion", 40, "g", 15),
                ing("rice-3", "Cooked rice", 150, "g", 30),
                ing("salsa-1", "Salsa", 2, "tbsp", 40),
                ing("lime-1", "Lime wedge", 1, "", 10),
            ],
            note: "Fastest way to hit your protein number.", priceSource: samplePriceSource
        ),
        Meal(
            id: "black-bean-quesadilla", name: "Black bean quesadilla",
            description: "Melted cheese and black beans folded into a griddled tortilla, with salsa.",
            photo: .gradient(fromHex: 0xE3F1E8, toHex: 0x1F7A4D), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 22, kcal: 540, priceCentsPerServing: 310,
            ingredients: [
                ing("tortilla-1", "Flour tortilla", 2, "", 60),
                ing("black-beans-1", "Black beans", 150, "g", 45),
                ing("cheese-1", "Shredded cheese", 40, "g", 120),
                ing("salsa-2", "Salsa", 2, "tbsp", 40),
                ing("sour-cream-1", "Sour cream", 1, "tbsp", 20),
                ing("bell-pepper-2", "Bell pepper", 40, "g", 25),
            ],
            note: "A lighter, cheaper stand-in for fajita night.", priceSource: samplePriceSource
        ),
        Meal(
            id: "turkey-chili", name: "Turkey chili",
            description: "Ground turkey simmered with kidney beans, tomato and warm spice.",
            photo: .gradient(fromHex: 0xB4510F, toHex: 0x14261E), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 30, kcal: 420, priceCentsPerServing: 340,
            ingredients: [
                ing("ground-turkey-1", "Ground turkey", 150, "g", 220),
                ing("kidney-beans-1", "Kidney beans", 120, "g", 40),
                ing("diced-tomato-1", "Diced tomato", 100, "g", 30),
                ing("onion-2", "Onion", 30, "g", 10),
                ing("chili-spice-1", "Chili spice blend", 1, "tsp", 10),
                ing("cheddar-1", "Cheddar", 20, "g", 30),
            ],
            note: "Make a double batch, it holds well.", priceSource: samplePriceSource
        ),
        Meal(
            id: "red-lentil-stew", name: "Red lentil stew",
            description: "Red lentils simmered with tomato, carrot, coconut milk and warm spice.",
            photo: .gradient(fromHex: 0xF4B25F, toHex: 0x5A675F), tags: [.quick, .under8],
            timeMinutes: 25, proteinG: 21, kcal: 380, priceCentsPerServing: 195,
            ingredients: [
                ing("red-lentils-1", "Red lentils", 100, "g", 55),
                ing("diced-tomato-2", "Diced tomato", 100, "g", 35),
                ing("onion-3", "Onion", 30, "g", 10),
                ing("carrot-2", "Carrot", 50, "g", 15),
                ing("warm-spice-1", "Warm spice blend", 1, "tsp", 10),
                ing("coconut-milk-1", "Coconut milk", 60, "ml", 70),
            ],
            note: "The cheapest way to eat tonight.", priceSource: samplePriceSource
        ),
        Meal(
            id: "greek-chicken-salad", name: "Greek chicken salad",
            description: "Grilled chicken with cucumber, tomato, feta, olives and a lemon dressing.",
            photo: .gradient(fromHex: 0x1F7A4D, toHex: 0xE3F1E8), tags: [.highProtein, .quick],
            timeMinutes: 15, proteinG: 38, kcal: 410, priceCentsPerServing: 810,
            ingredients: [
                ing("chicken-breast-2", "Chicken breast", 180, "g", 580),
                ing("cucumber-1", "Cucumber", 60, "g", 25),
                ing("tomato-1", "Tomato", 60, "g", 30),
                ing("feta-1", "Feta", 30, "g", 80),
                ing("olives-1", "Olives", 20, "g", 35),
                ing("lemon-dressing-1", "Lemon dressing", 1, "tbsp", 30),
                ing("pita-1", "Pita", 1, "", 30),
            ],
            note: "The highest protein option tonight.", priceSource: samplePriceSource
        ),
        Meal(
            id: "white-bean-salad", name: "White bean salad",
            description: "White beans with cucumber, tomato, feta, olives and a lemon dressing.",
            photo: .gradient(fromHex: 0xE8E1D4, toHex: 0x1F7A4D), tags: [.quick, .under8],
            timeMinutes: 10, proteinG: 18, kcal: 360, priceCentsPerServing: 270,
            ingredients: [
                ing("white-beans-1", "White beans", 150, "g", 55),
                ing("cucumber-2", "Cucumber", 60, "g", 25),
                ing("tomato-2", "Tomato", 60, "g", 30),
                ing("feta-2", "Feta", 35, "g", 95),
                ing("olives-2", "Olives", 20, "g", 35),
                ing("lemon-dressing-2", "Lemon dressing", 1, "tbsp", 30),
            ],
            note: "No stove needed, ready in ten minutes.", priceSource: samplePriceSource
        ),
        Meal(
            id: "beef-steak-bowl", name: "Beef steak bowl",
            description: "Sliced sirloin over rice with chimichurri, roasted peppers and avocado.",
            photo: .gradient(fromHex: 0x14261E, toHex: 0xB4510F), tags: [.highProtein],
            timeMinutes: 25, proteinG: 40, kcal: 610, priceCentsPerServing: 860,
            ingredients: [
                ing("sirloin-1", "Sirloin steak", 180, "g", 630),
                ing("rice-4", "Cooked rice", 150, "g", 30),
                ing("chimichurri-1", "Chimichurri", 1, "tbsp", 40),
                ing("roasted-peppers-1", "Roasted peppers", 80, "g", 40),
                ing("onion-4", "Onion", 40, "g", 15),
                ing("lime-2", "Lime wedge", 1, "", 10),
                ing("avocado-2", "Avocado", 0.3, "", 95),
            ],
            note: "A steakhouse dinner for less than takeout.", priceSource: samplePriceSource
        ),
        Meal(
            id: "shrimp-stir-fry", name: "Shrimp stir fry",
            description: "Shrimp with broccoli and bell pepper over rice noodles in a ginger-soy sauce.",
            photo: .gradient(fromHex: 0xF4B25F, toHex: 0x1F7A4D), tags: [.highProtein, .quick, .under8],
            timeMinutes: 18, proteinG: 28, kcal: 430, priceCentsPerServing: 440,
            ingredients: [
                ing("shrimp-1", "Shrimp", 150, "g", 300),
                ing("broccoli-2", "Broccoli", 80, "g", 25),
                ing("bell-pepper-3", "Bell pepper", 60, "g", 35),
                ing("rice-noodles-1", "Rice noodles", 100, "g", 40),
                ing("ginger-soy-1", "Ginger-soy sauce", 1, "tbsp", 25),
                ing("garlic-1", "Garlic", 2, "cloves", 15),
            ],
            note: "A weeknight stir-fry that still hits your number.", priceSource: samplePriceSource
        ),
        Meal(
            id: "egg-fried-rice", name: "Egg fried rice",
            description: "Fried rice with egg, peas and carrots, scallion and a little char siu.",
            photo: .gradient(fromHex: 0xFAF6EF, toHex: 0xF4B25F), tags: [.quick, .under8],
            timeMinutes: 12, proteinG: 20, kcal: 480, priceCentsPerServing: 240,
            ingredients: [
                ing("eggs-1", "Eggs", 2, "", 50),
                ing("rice-5", "Cooked rice", 180, "g", 35),
                ing("peas-carrots-1", "Peas and carrots", 60, "g", 30),
                ing("scallion-1", "Scallion", 1, "", 10),
                ing("soy-sauce-1", "Soy sauce", 1, "tbsp", 15),
                ing("sesame-oil-1", "Sesame oil", 1, "tsp", 20),
                ing("char-siu-1", "Char siu bits", 40, "g", 80),
            ],
            note: "Uses up whatever rice you already have.", priceSource: samplePriceSource
        ),
        Meal(
            id: "veggie-power-bowl", name: "Veggie power bowl",
            description: "Quinoa and chickpeas with roasted vegetables, tahini dressing and seeds.",
            photo: .gradient(fromHex: 0xE3F1E8, toHex: 0xF4B25F), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 14, kcal: 390, priceCentsPerServing: 210,
            ingredients: [
                ing("quinoa-1", "Quinoa", 120, "g", 45),
                ing("chickpeas-1", "Chickpeas", 100, "g", 35),
                ing("roasted-veg-1", "Roasted vegetable mix", 120, "g", 55),
                ing("tahini-1", "Tahini dressing", 1, "tbsp", 45),
                ing("pumpkin-seeds-1", "Pumpkin seeds", 15, "g", 30),
            ],
            note: "The lightest option, best for a smaller dinner.", priceSource: samplePriceSource
        ),
    ]
}
