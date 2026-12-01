import Foundation

public let samplePriceSource = "Sample prices · Nov 2026"

/// An ingredient with an illustrative sample price.
private func ing(_ id: String, _ name: String, _ qty: Double, _ unit: String, _ cents: Int) -> Ingredient {
    Ingredient(id: id, name: name, quantityPerServing: qty, unit: unit, priceCentsPerServing: cents)
}

/// An ingredient priced from a published U.S. average. `cookedYield` converts a cooked weight
/// back to the dry weight the price is for: rice roughly 2.6x its dry weight, dried beans 2.4x.
private func usAvg(
    _ id: String, _ name: String, _ qty: Double, _ unit: String,
    _ price: USAveragePrice, cookedYield: Double = 1
) -> Ingredient {
    Ingredient(
        id: id, name: name, quantityPerServing: qty, unit: unit,
        priceCentsPerServing: price.cents(for: qty / cookedYield),
        priceSource: .usAverage(seriesId: price.seriesId), purchaseYield: cookedYield
    )
}

private typealias US = USAveragePrices.Series

public enum Fixtures {
    public static let featuredMealId = "miso-salmon-bowl"

    public static let meals: [Meal] = [
        Meal(
            id: "miso-salmon-bowl", name: "Miso salmon bowl",
            description: "Seared miso-glazed salmon over rice with avocado and charred broccoli.",
            photo: .asset("photo-salmon"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 32, kcal: 560,
            ingredients: [
                ing("salmon-fillet", "Salmon fillet", 150, "g", 360),
                usAvg("rice-1", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("avocado-1", "Avocado", 0.5, "", 55),
                ing("broccoli-1", "Broccoli", 80, "g", 25),
                ing("miso-glaze", "Miso glaze", 1, "tbsp", 10),
            ],
            note: "Best when recovery is the priority.", craving: .japaneseBowl
        ),
        Meal(
            id: "sesame-tofu-bowl", name: "Sesame tofu bowl",
            description: "Crisped sesame tofu over rice with carrot, edamame and a sesame sauce.",
            photo: .asset("photo-tofu"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 24, kcal: 480,
            ingredients: [
                ing("tofu-firm", "Firm tofu", 200, "g", 120),
                usAvg("rice-2", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("carrot-1", "Shredded carrot", 50, "g", 20),
                ing("edamame-1", "Edamame", 60, "g", 70),
                ing("sesame-sauce", "Sesame sauce", 1, "tbsp", 50),
            ],
            note: "Keeps you near your nutrition goal.", craving: .japaneseBowl
        ),
        Meal(
            id: "chicken-fajita-bowl", name: "Chicken fajita bowl",
            description: "Seared chicken breast with peppers, onion, rice, salsa and lime.",
            photo: .asset("photo-chicken-fajita-bowl"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 35, kcal: 520,
            ingredients: [
                usAvg("chicken-breast-1", "Chicken breast", 180, "g", US.chickenBreast),
                ing("bell-pepper-1", "Bell pepper", 80, "g", 45),
                ing("onion-1", "Onion", 40, "g", 15),
                usAvg("rice-3", "Cooked rice", 150, "g", US.riceUncooked, cookedYield: 2.6),
                ing("salsa-1", "Salsa", 2, "tbsp", 40),
                ing("lime-1", "Lime wedge", 1, "", 10),
            ],
            note: "Fastest way to hit your protein number.", craving: .texMex
        ),
        Meal(
            id: "black-bean-quesadilla", name: "Black bean quesadilla",
            description: "Melted cheese and black beans folded into a griddled tortilla, with salsa.",
            photo: .asset("photo-black-bean-quesadilla"), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 22, kcal: 540,
            ingredients: [
                ing("tortilla-1", "Flour tortilla", 2, "", 60),
                usAvg("black-beans-1", "Black beans", 150, "g", US.beansDried, cookedYield: 2.4),
                ing("cheese-1", "Shredded cheese", 40, "g", 120),
                ing("salsa-2", "Salsa", 2, "tbsp", 40),
                ing("sour-cream-1", "Sour cream", 1, "tbsp", 20),
                ing("bell-pepper-2", "Bell pepper", 40, "g", 25),
            ],
            note: "A lighter, cheaper stand-in for fajita night.", craving: .texMex
        ),
        Meal(
            id: "turkey-chili", name: "Turkey chili",
            description: "Ground turkey simmered with kidney beans, tomato and warm spice.",
            photo: .asset("photo-turkey-chili"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 30, kcal: 420,
            ingredients: [
                ing("ground-turkey-1", "Ground turkey", 150, "g", 220),
                usAvg("kidney-beans-1", "Kidney beans", 120, "g", US.beansDried, cookedYield: 2.4),
                ing("diced-tomato-1", "Diced tomato", 100, "g", 30),
                ing("onion-2", "Onion", 30, "g", 10),
                ing("chili-spice-1", "Chili spice blend", 1, "tsp", 10),
                usAvg("cheddar-1", "Cheddar", 20, "g", US.cheddar),
            ],
            note: "Make a double batch, it holds well.", craving: .chiliStew
        ),
        Meal(
            id: "red-lentil-stew", name: "Red lentil stew",
            description: "Red lentils simmered with tomato, carrot, coconut milk and warm spice.",
            photo: .asset("photo-red-lentil-stew"), tags: [.quick, .under8],
            timeMinutes: 25, proteinG: 21, kcal: 380,
            ingredients: [
                ing("red-lentils-1", "Red lentils", 100, "g", 55),
                ing("diced-tomato-2", "Diced tomato", 100, "g", 35),
                ing("onion-3", "Onion", 30, "g", 10),
                ing("carrot-2", "Carrot", 50, "g", 15),
                ing("warm-spice-1", "Warm spice blend", 1, "tsp", 10),
                ing("coconut-milk-1", "Coconut milk", 60, "ml", 70),
            ],
            note: "The cheapest way to eat tonight.", craving: .chiliStew
        ),
        Meal(
            id: "greek-chicken-salad", name: "Greek chicken salad",
            description: "Grilled chicken with cucumber, tomato, feta, olives and a lemon dressing.",
            photo: .asset("photo-greek-chicken-salad"), tags: [.highProtein, .quick],
            timeMinutes: 15, proteinG: 38, kcal: 410,
            ingredients: [
                usAvg("chicken-breast-2", "Chicken breast", 180, "g", US.chickenBreast),
                ing("cucumber-1", "Cucumber", 60, "g", 25),
                usAvg("tomato-1", "Tomato", 60, "g", US.tomatoes),
                ing("feta-1", "Feta", 30, "g", 80),
                ing("olives-1", "Olives", 20, "g", 35),
                ing("lemon-dressing-1", "Lemon dressing", 1, "tbsp", 30),
                ing("pita-1", "Pita", 1, "", 30),
            ],
            note: "The highest protein option tonight.", craving: .greekSalad
        ),
        Meal(
            id: "white-bean-salad", name: "White bean salad",
            description: "White beans with cucumber, tomato, feta, olives and a lemon dressing.",
            photo: .asset("photo-white-bean-salad"), tags: [.quick, .under8],
            timeMinutes: 10, proteinG: 18, kcal: 360,
            ingredients: [
                usAvg("white-beans-1", "White beans", 150, "g", US.beansDried, cookedYield: 2.4),
                ing("cucumber-2", "Cucumber", 60, "g", 25),
                usAvg("tomato-2", "Tomato", 60, "g", US.tomatoes),
                ing("feta-2", "Feta", 35, "g", 95),
                ing("olives-2", "Olives", 20, "g", 35),
                ing("lemon-dressing-2", "Lemon dressing", 1, "tbsp", 30),
            ],
            note: "No stove needed, ready in ten minutes.", craving: .greekSalad
        ),
        Meal(
            id: "beef-steak-bowl", name: "Beef steak bowl",
            description: "Sliced sirloin over rice with chimichurri, roasted peppers and avocado.",
            photo: .asset("photo-beef-steak-bowl"), tags: [.highProtein],
            timeMinutes: 25, proteinG: 40, kcal: 610,
            ingredients: [
                usAvg("sirloin-1", "Sirloin steak", 180, "g", US.sirloinSteak),
                usAvg("rice-4", "Cooked rice", 150, "g", US.riceUncooked, cookedYield: 2.6),
                ing("chimichurri-1", "Chimichurri", 1, "tbsp", 40),
                ing("roasted-peppers-1", "Roasted peppers", 80, "g", 40),
                ing("onion-4", "Onion", 40, "g", 15),
                ing("lime-2", "Lime wedge", 1, "", 10),
                ing("avocado-2", "Avocado", 0.3, "", 95),
            ],
            note: "A steakhouse dinner for less than takeout.", craving: .steakNight
        ),
        Meal(
            id: "shrimp-stir-fry", name: "Shrimp stir fry",
            description: "Shrimp with broccoli and bell pepper over rice noodles in a ginger-soy sauce.",
            photo: .asset("photo-shrimp-stir-fry"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 18, proteinG: 28, kcal: 430,
            ingredients: [
                ing("shrimp-1", "Shrimp", 150, "g", 300),
                ing("broccoli-2", "Broccoli", 80, "g", 25),
                ing("bell-pepper-3", "Bell pepper", 60, "g", 35),
                ing("rice-noodles-1", "Rice noodles", 100, "g", 40),
                ing("ginger-soy-1", "Ginger-soy sauce", 1, "tbsp", 25),
                ing("garlic-1", "Garlic", 2, "cloves", 15),
            ],
            note: "A weeknight stir-fry that still hits your number.", craving: .wok
        ),
        Meal(
            id: "egg-fried-rice", name: "Egg fried rice",
            description: "Fried rice with egg, peas and carrots, scallion and a little char siu.",
            photo: .asset("photo-egg-fried-rice"), tags: [.quick, .under8],
            timeMinutes: 12, proteinG: 20, kcal: 480,
            ingredients: [
                usAvg("eggs-1", "Eggs", 2, "", US.eggs),
                usAvg("rice-5", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("peas-carrots-1", "Peas and carrots", 60, "g", 30),
                ing("scallion-1", "Scallion", 1, "", 10),
                ing("soy-sauce-1", "Soy sauce", 1, "tbsp", 15),
                ing("sesame-oil-1", "Sesame oil", 1, "tsp", 20),
                ing("char-siu-1", "Char siu bits", 40, "g", 80),
            ],
            note: "Uses up whatever rice you already have.", craving: .wok
        ),
        Meal(
            id: "veggie-power-bowl", name: "Veggie power bowl",
            description: "Quinoa and chickpeas with roasted vegetables, tahini dressing and seeds.",
            photo: .asset("photo-veggie-power-bowl"), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 14, kcal: 390,
            ingredients: [
                ing("quinoa-1", "Quinoa", 120, "g", 45),
                ing("chickpeas-1", "Chickpeas", 100, "g", 35),
                ing("roasted-veg-1", "Roasted vegetable mix", 120, "g", 55),
                ing("tahini-1", "Tahini dressing", 1, "tbsp", 45),
                ing("pumpkin-seeds-1", "Pumpkin seeds", 15, "g", 30),
            ],
            note: "The lightest option, best for a smaller dinner.", craving: .grainBowl
        ),
        Meal(
            id: "teriyaki-chicken-bowl", name: "Teriyaki chicken bowl",
            description: "Glazed chicken thigh over rice with cucumber, scallion and sesame.",
            photo: .asset("photo-teriyaki-chicken-bowl"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 34, kcal: 590,
            ingredients: [
                ing("chicken-thigh-1", "Chicken thigh", 160, "g", 230),
                usAvg("rice-6", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("cucumber-3", "Cucumber", 60, "g", 25),
                ing("scallion-2", "Scallion", 1, "", 10),
                ing("teriyaki-1", "Teriyaki sauce", 2, "tbsp", 60),
                ing("sesame-seeds-1", "Sesame seeds", 1, "tsp", 30),
            ],
            note: "More protein than salmon, for less.", craving: .japaneseBowl
        ),
        Meal(
            id: "black-bean-burrito-bowl", name: "Black bean & egg burrito bowl",
            description: "Black beans and two eggs over rice with salsa, cheese and lime.",
            photo: .asset("photo-black-bean-burrito-bowl"), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 26, kcal: 560,
            ingredients: [
                usAvg("black-beans-2", "Black beans", 150, "g", US.beansDried, cookedYield: 2.4),
                usAvg("eggs-2", "Eggs", 2, "", US.eggs),
                usAvg("rice-7", "Cooked rice", 150, "g", US.riceUncooked, cookedYield: 2.6),
                ing("salsa-3", "Salsa", 2, "tbsp", 40),
                ing("cheese-2", "Shredded cheese", 30, "g", 90),
                ing("lime-3", "Lime wedge", 1, "", 10),
                ing("bell-pepper-4", "Bell pepper", 40, "g", 15),
            ],
            note: "All the fajita flavor, half the price.", craving: .texMex
        ),
        Meal(
            id: "three-bean-chili", name: "Three-bean chili",
            description: "Kidney, black and pinto beans simmered with tomato, onion and chili spice.",
            photo: .asset("photo-three-bean-chili"), tags: [.under8],
            timeMinutes: 30, proteinG: 24, kcal: 410,
            ingredients: [
                usAvg("kidney-beans-2", "Kidney beans", 100, "g", US.beansDried, cookedYield: 2.4),
                usAvg("black-beans-3", "Black beans", 100, "g", US.beansDried, cookedYield: 2.4),
                usAvg("pinto-beans-1", "Pinto beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("diced-tomato-3", "Diced tomato", 100, "g", 30),
                ing("onion-5", "Onion", 30, "g", 10),
                ing("chili-spice-2", "Chili spice blend", 1, "tsp", 10),
                usAvg("cheddar-2", "Cheddar", 20, "g", US.cheddar),
            ],
            note: "Still a bowl of chili, just beans instead of meat.", craving: .chiliStew
        ),
        Meal(
            id: "chickpea-egg-greek-salad", name: "Chickpea & egg Greek salad",
            description: "Chickpeas and boiled egg with cucumber, tomato, feta, olives and lemon.",
            photo: .asset("photo-chickpea-egg-greek-salad"), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 27, kcal: 450,
            ingredients: [
                ing("chickpeas-2", "Chickpeas", 150, "g", 60),
                usAvg("eggs-3", "Eggs", 2, "", US.eggs),
                ing("cucumber-4", "Cucumber", 60, "g", 25),
                usAvg("tomato-3", "Tomato", 60, "g", US.tomatoes),
                ing("feta-3", "Feta", 30, "g", 80),
                ing("olives-3", "Olives", 20, "g", 35),
                ing("lemon-dressing-3", "Lemon dressing", 1, "tbsp", 30),
                ing("pita-2", "Pita", 1, "", 30),
            ],
            note: "The same Greek salad, with the protein from pantry staples.", craving: .greekSalad
        ),
        Meal(
            id: "chicken-broccoli-stir-fry", name: "Chicken & broccoli stir fry",
            description: "Chicken breast and broccoli in a ginger-soy sauce over rice noodles.",
            photo: .asset("photo-chicken-broccoli-stir-fry"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 18, proteinG: 33, kcal: 470,
            ingredients: [
                usAvg("chicken-breast-3", "Chicken breast", 150, "g", US.chickenBreast),
                ing("broccoli-3", "Broccoli", 120, "g", 35),
                ing("rice-noodles-2", "Rice noodles", 100, "g", 40),
                ing("ginger-soy-2", "Ginger-soy sauce", 1, "tbsp", 25),
                ing("garlic-2", "Garlic", 2, "cloves", 15),
                ing("scallion-3", "Scallion", 1, "", 10),
                ing("sesame-oil-2", "Sesame oil", 1, "tsp", 15),
            ],
            note: "More protein than shrimp, same wok, same sauce.", craving: .wok
        ),
        Meal(
            id: "chimichurri-chicken-bowl", name: "Chimichurri chicken bowl",
            description: "Grilled chicken over rice with chimichurri, roasted peppers and avocado.",
            photo: .asset("photo-chimichurri-chicken-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 38, kcal: 560,
            ingredients: [
                usAvg("chicken-breast-4", "Chicken breast", 180, "g", US.chickenBreast),
                usAvg("rice-8", "Cooked rice", 150, "g", US.riceUncooked, cookedYield: 2.6),
                ing("chimichurri-2", "Chimichurri", 1, "tbsp", 40),
                ing("roasted-peppers-2", "Roasted peppers", 80, "g", 40),
                ing("onion-6", "Onion", 40, "g", 15),
                ing("lime-4", "Lime wedge", 1, "", 10),
                ing("avocado-3", "Avocado", 0.3, "", 75),
            ],
            note: "Steak-night flavors with chicken.", craving: .steakNight
        ),
    ]
}
