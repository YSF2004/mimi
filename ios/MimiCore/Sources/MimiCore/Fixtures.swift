import Foundation

/// When the sample prices were set. Shown next to every sample price, never as live.
public let samplePriceMonth = "Nov 2026"
public let samplePriceSource = "Sample prices · \(samplePriceMonth)"

/// An ingredient with an illustrative sample price.
/// An ingredient with its sample price, swapped for the median real US store price whenever
/// Open Prices has enough of them for this ingredient (see StorePrices.swift).
private func ing(_ id: String, _ name: String, _ qty: Double, _ unit: String, _ cents: Int) -> Ingredient {
    if let store = StorePrices.byName[name], let storeCents = store.cents(for: qty, unit: unit) {
        return Ingredient(
            id: id, name: name, quantityPerServing: qty, unit: unit,
            priceCentsPerServing: storeCents, priceSource: .store(name: name)
        )
    }
    return Ingredient(id: id, name: name, quantityPerServing: qty, unit: unit, priceCentsPerServing: cents)
}

/// An ingredient priced from a published U.S. average. `cookedYield` converts a cooked weight
/// back to the dry weight the price is for: rice roughly 2.6x its dry weight, dried beans 2.4x.
/// `gramsPerUnit` converts a recipe measure to the grams the price is for (butter: 14.2 g a tbsp).
private func usAvg(
    _ id: String, _ name: String, _ qty: Double, _ unit: String,
    _ price: USAveragePrice, cookedYield: Double = 1, gramsPerUnit: Double = 1
) -> Ingredient {
    Ingredient(
        id: id, name: name, quantityPerServing: qty, unit: unit,
        priceCentsPerServing: max(1, price.cents(for: qty * gramsPerUnit / cookedYield)),
        priceSource: .usAverage(seriesId: price.seriesId), purchaseYield: cookedYield
    )
}

private typealias US = USAveragePrices.Series

public enum Fixtures {
    public static let featuredMealId = "miso-salmon-bowl"
    /// The meal everyone's first day opens on.
    public static let featuredPickId = "sesame-tofu-bowl"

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
            note: "Salmon and broccoli over rice with a miso glaze.", craving: .japaneseBowl
        ),
        Meal(
            id: "sesame-tofu-bowl", name: "Sesame tofu bowl",
            description: "Crisped sesame tofu over rice with carrot, edamame and a sesame sauce.",
            photo: .asset("photo-tofu"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 24, kcal: 480,
            ingredients: [
                ing("tofu-firm", "Firm tofu", 200, "g", 120),
                usAvg("rice-2", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("carrot-1", "Carrot", 50, "g", 20),
                ing("edamame-1", "Edamame", 60, "g", 70),
                ing("sesame-sauce", "Sesame sauce", 1, "tbsp", 22),
            ],
            note: "Crisped tofu and edamame do the work salmon did.", craving: .japaneseBowl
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
            note: "Chicken breast, peppers and onion over rice. Ready in 20 minutes.", craving: .texMex
        ),
        Meal(
            id: "black-bean-quesadilla", name: "Black bean quesadilla",
            description: "Melted cheese and black beans folded into a griddled tortilla, with salsa.",
            photo: .asset("photo-black-bean-quesadilla"), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 22, kcal: 540,
            ingredients: [
                ing("tortilla-1", "Flour tortilla", 2, "", 60),
                usAvg("black-beans-1", "Black beans", 150, "g", US.beansDried, cookedYield: 2.4),
                usAvg("cheese-1", "Shredded cheese", 40, "g", US.cheddar),
                ing("salsa-2", "Salsa", 2, "tbsp", 40),
                ing("sour-cream-1", "Sour cream", 1, "tbsp", 8),
                ing("bell-pepper-2", "Bell pepper", 40, "g", 25),
            ],
            note: "Black beans and cheese in a flour tortilla, with peppers and salsa.", craving: .texMex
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
            note: "Turkey and kidney beans. Keeps for days, so make a double batch.", craving: .chiliStew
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
            note: "Red lentils cook down in 25 minutes, no soaking.", craving: .chiliStew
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
                ing("lemon-dressing-1", "Lemon dressing", 1, "tbsp", 13),
                ing("pita-1", "Pita", 1, "", 30),
            ],
            note: "Chicken breast with feta, olives and a lemon dressing, plus pita.", craving: .greekSalad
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
                ing("lemon-dressing-2", "Lemon dressing", 1, "tbsp", 13),
            ],
            note: "No stove needed. Ready in ten minutes.", craving: .greekSalad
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
            note: "Sliced sirloin over rice with chimichurri and roasted peppers.", craving: .steakNight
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
                ing("ginger-soy-1", "Ginger-soy sauce", 1, "tbsp", 20),
                ing("garlic-1", "Garlic", 2, "cloves", 15),
            ],
            note: "Shrimp and broccoli with rice noodles in ginger-soy sauce.", craving: .wok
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
            note: "Day-old rice fries best, so use whatever you have.", craving: .wok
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
                ing("tahini-1", "Tahini dressing", 1, "tbsp", 25),
                ing("pumpkin-seeds-1", "Pumpkin seeds", 15, "g", 30),
            ],
            note: "Quinoa, chickpeas and roasted vegetables, with pumpkin seeds.", craving: .grainBowl
        ),
        Meal(
            id: "teriyaki-chicken-bowl", name: "Teriyaki chicken bowl",
            description: "Glazed chicken breast over rice with cucumber, scallion and sesame.",
            photo: .asset("photo-teriyaki-chicken-bowl"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 39, kcal: 590,
            ingredients: [
                usAvg("chicken-breast-teriyaki-chicken-bowl", "Chicken breast", 160, "g", US.chickenBreast),
                usAvg("rice-6", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("cucumber-3", "Cucumber", 60, "g", 25),
                ing("scallion-2", "Scallion", 1, "", 10),
                ing("teriyaki-1", "Teriyaki sauce", 2, "tbsp", 60),
                ing("sesame-seeds-1", "Sesame seeds", 1, "tsp", 18),
            ],
            note: "Chicken breast instead of salmon, with the same rice and cucumber.", craving: .japaneseBowl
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
                usAvg("cheese-2", "Shredded cheese", 30, "g", US.cheddar),
                ing("lime-3", "Lime wedge", 1, "", 10),
                ing("bell-pepper-4", "Bell pepper", 40, "g", 15),
            ],
            note: "Black beans and eggs replace the chicken.", craving: .texMex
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
            note: "Three kinds of beans instead of meat.", craving: .chiliStew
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
                ing("lemon-dressing-3", "Lemon dressing", 1, "tbsp", 13),
                ing("pita-2", "Pita", 1, "", 30),
            ],
            note: "Chickpeas and eggs replace the chicken.", craving: .greekSalad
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
                ing("ginger-soy-2", "Ginger-soy sauce", 1, "tbsp", 20),
                ing("garlic-2", "Garlic", 2, "cloves", 15),
                ing("scallion-3", "Scallion", 1, "", 10),
                ing("sesame-oil-2", "Sesame oil", 1, "tsp", 15),
            ],
            note: "Chicken instead of shrimp, with the same noodles and sauce.", craving: .wok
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
            note: "Chicken breast instead of steak, with the same chimichurri.", craving: .steakNight
        ),
        Meal(
            id: "ahi-poke-bowl", name: "Ahi poke bowl",
            description: "Cubed ahi tuna over rice with cucumber, avocado, edamame and soy.",
            photo: .asset("photo-ahi-poke-bowl"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 48, kcal: 600,
            ingredients: [
                ing("ahi-tuna-ahi-poke-bowl", "Ahi tuna", 140, "g", 560),
                usAvg("cooked-rice-ahi-poke-bowl", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("cucumber-ahi-poke-bowl", "Cucumber", 60, "g", 25),
                ing("avocado-ahi-poke-bowl", "Avocado", 0.5, "", 55),
                ing("edamame-ahi-poke-bowl", "Edamame", 50, "g", 36),
                ing("soy-sauce-ahi-poke-bowl", "Soy sauce", 1, "tbsp", 15),
                ing("sesame-seeds-ahi-poke-bowl", "Sesame seeds", 1, "tsp", 18),
            ],
            note: "Raw ahi tuna over rice. Buy sushi-grade fish.", craving: .japaneseBowl
        ),
        Meal(
            id: "gyudon-beef-bowl", name: "Gyudon beef bowl",
            description: "Thin-sliced beef simmered with onion and soy over rice, with a soft egg.",
            photo: .asset("photo-gyudon-beef-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 44, kcal: 560,
            ingredients: [
                usAvg("sirloin-steak-gyudon-beef-bowl", "Sirloin steak", 150, "g", US.sirloinSteak),
                usAvg("cooked-rice-gyudon-beef-bowl", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("onion-gyudon-beef-bowl", "Onion", 40, "g", 13),
                ing("soy-sauce-gyudon-beef-bowl", "Soy sauce", 1, "tbsp", 15),
                ing("scallion-gyudon-beef-bowl", "Scallion", 1, "", 10),
                usAvg("eggs-gyudon-beef-bowl", "Eggs", 1, "", US.eggs),
            ],
            note: "Thin-sliced beef simmered with onion and soy, topped with an egg.", craving: .japaneseBowl
        ),
        Meal(
            id: "carne-asada-tacos", name: "Carne asada tacos",
            description: "Seared sirloin in corn tortillas with onion, salsa and lime.",
            photo: .asset("photo-carne-asada-tacos"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 36, kcal: 400,
            ingredients: [
                usAvg("sirloin-steak-carne-asada-tacos", "Sirloin steak", 150, "g", US.sirloinSteak),
                ing("corn-tortilla-carne-asada-tacos", "Corn tortilla", 3, "", 30),
                ing("onion-carne-asada-tacos", "Onion", 30, "g", 10),
                ing("salsa-carne-asada-tacos", "Salsa", 2, "tbsp", 40),
                ing("lime-wedge-carne-asada-tacos", "Lime wedge", 1, "", 10),
            ],
            note: "Seared sirloin in corn tortillas with onion and salsa.", craving: .texMex
        ),
        Meal(
            id: "chicken-tinga-tacos", name: "Chicken tinga tacos",
            description: "Chicken breast simmered in chipotle tomato sauce, in corn tortillas.",
            photo: .asset("photo-chicken-tinga-tacos"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 39, kcal: 420,
            ingredients: [
                usAvg("chicken-breast-chicken-tinga-tacos", "Chicken breast", 150, "g", US.chickenBreast),
                ing("corn-tortilla-chicken-tinga-tacos", "Corn tortilla", 3, "", 30),
                ing("crushed-tomatoes-chicken-tinga-tacos", "Crushed tomatoes", 100, "g", 23),
                ing("onion-chicken-tinga-tacos", "Onion", 30, "g", 10),
                ing("chipotle-in-adobo-chicken-tinga-tacos", "Chipotle in adobo", 1, "tbsp", 25),
                ing("lime-wedge-chicken-tinga-tacos", "Lime wedge", 1, "", 10),
            ],
            note: "Chicken breast in a chipotle tomato sauce.", craving: .texMex
        ),
        Meal(
            id: "black-bean-tacos", name: "Black bean tacos",
            description: "Spiced black beans in corn tortillas with cheese, cabbage and salsa.",
            photo: .asset("photo-black-bean-tacos"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 26, kcal: 500,
            ingredients: [
                usAvg("black-beans-black-bean-tacos", "Black beans", 150, "g", US.beansDried, cookedYield: 2.4),
                ing("corn-tortilla-black-bean-tacos", "Corn tortilla", 3, "", 30),
                usAvg("shredded-cheese-black-bean-tacos", "Shredded cheese", 30, "g", US.cheddar),
                ing("salsa-black-bean-tacos", "Salsa", 2, "tbsp", 40),
                ing("cabbage-black-bean-tacos", "Cabbage", 50, "g", 10),
                ing("lime-wedge-black-bean-tacos", "Lime wedge", 1, "", 10),
            ],
            note: "Black beans and cheese in corn tortillas. Done in 15 minutes.", craving: .texMex
        ),
        Meal(
            id: "beef-bean-chili", name: "Beef & bean chili",
            description: "Ground beef and kidney beans simmered with tomato and chili spice.",
            photo: .asset("photo-beef-bean-chili"), tags: [.highProtein, .under8],
            timeMinutes: 40, proteinG: 44, kcal: 600,
            ingredients: [
                usAvg("ground-beef-beef-bean-chili", "Ground beef", 150, "g", US.groundBeef),
                usAvg("kidney-beans-beef-bean-chili", "Kidney beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("diced-tomato-beef-bean-chili", "Diced tomato", 100, "g", 30),
                ing("onion-beef-bean-chili", "Onion", 40, "g", 13),
                ing("chili-spice-blend-beef-bean-chili", "Chili spice blend", 1, "tsp", 10),
                usAvg("cheddar-beef-bean-chili", "Cheddar", 20, "g", US.cheddar),
                ing("sour-cream-beef-bean-chili", "Sour cream", 1, "tbsp", 8),
            ],
            note: "Ground beef and kidney beans, topped with cheddar and sour cream.", craving: .chiliStew
        ),
        Meal(
            id: "salmon-greek-salad", name: "Salmon Greek salad",
            description: "Seared salmon on romaine with cucumber, tomato, feta, olives and lemon.",
            photo: .asset("photo-salmon-greek-salad"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 34, kcal: 490,
            ingredients: [
                ing("salmon-fillet-salmon-greek-salad", "Salmon fillet", 140, "g", 336),
                usAvg("romaine-salmon-greek-salad", "Romaine", 80, "g", US.romaine),
                ing("cucumber-salmon-greek-salad", "Cucumber", 60, "g", 25),
                usAvg("tomato-salmon-greek-salad", "Tomato", 60, "g", US.tomatoes),
                ing("feta-salmon-greek-salad", "Feta", 30, "g", 80),
                ing("olives-salmon-greek-salad", "Olives", 20, "g", 35),
                ing("lemon-dressing-salmon-greek-salad", "Lemon dressing", 1, "tbsp", 13),
            ],
            note: "Salmon on romaine with feta and olives.", craving: .greekSalad
        ),
        Meal(
            id: "tuna-white-bean-salad", name: "Tuna & white bean salad",
            description: "Tuna and white beans with cucumber, tomato, feta, olives and lemon.",
            photo: .asset("photo-tuna-white-bean-salad"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 10, proteinG: 46, kcal: 460,
            ingredients: [
                ing("canned-tuna-tuna-white-bean-salad", "Canned tuna", 120, "g", 144),
                usAvg("white-beans-tuna-white-bean-salad", "White beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("cucumber-tuna-white-bean-salad", "Cucumber", 60, "g", 25),
                usAvg("tomato-tuna-white-bean-salad", "Tomato", 60, "g", US.tomatoes),
                ing("feta-tuna-white-bean-salad", "Feta", 30, "g", 80),
                ing("olives-tuna-white-bean-salad", "Olives", 20, "g", 35),
                ing("lemon-dressing-tuna-white-bean-salad", "Lemon dressing", 1, "tbsp", 13),
            ],
            note: "Canned tuna and white beans. No cooking.", craving: .greekSalad
        ),
        Meal(
            id: "beef-and-broccoli", name: "Beef & broccoli",
            description: "Sliced sirloin and broccoli in a garlicky ginger-soy sauce over rice.",
            photo: .asset("photo-beef-and-broccoli"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 41, kcal: 530,
            ingredients: [
                usAvg("sirloin-steak-beef-and-broccoli", "Sirloin steak", 150, "g", US.sirloinSteak),
                ing("broccoli-beef-and-broccoli", "Broccoli", 120, "g", 37),
                usAvg("cooked-rice-beef-and-broccoli", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("ginger-soy-sauce-beef-and-broccoli", "Ginger-soy sauce", 1, "tbsp", 20),
                ing("garlic-beef-and-broccoli", "Garlic", 2, "cloves", 15),
            ],
            note: "Sirloin and broccoli in ginger-soy sauce over rice.", craving: .wok
        ),
        Meal(
            id: "tofu-vegetable-stir-fry", name: "Tofu & vegetable stir fry",
            description: "Crisped tofu with peppers and broccoli in ginger-soy over rice.",
            photo: .asset("photo-tofu-vegetable-stir-fry"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 39, kcal: 630,
            ingredients: [
                ing("firm-tofu-tofu-vegetable-stir-fry", "Firm tofu", 200, "g", 120),
                ing("bell-pepper-tofu-vegetable-stir-fry", "Bell pepper", 60, "g", 34),
                ing("broccoli-tofu-vegetable-stir-fry", "Broccoli", 80, "g", 25),
                usAvg("cooked-rice-tofu-vegetable-stir-fry", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("ginger-soy-sauce-tofu-vegetable-stir-fry", "Ginger-soy sauce", 1, "tbsp", 20),
                ing("sesame-oil-tofu-vegetable-stir-fry", "Sesame oil", 1, "tsp", 15),
            ],
            note: "Firm tofu, crisped, with peppers and broccoli.", craving: .wok
        ),
        Meal(
            id: "steak-and-potatoes", name: "Steak & potatoes",
            description: "Pan-seared sirloin with garlic-butter potatoes and green beans.",
            photo: .asset("photo-steak-and-potatoes"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 48, kcal: 630,
            ingredients: [
                usAvg("sirloin-steak-steak-and-potatoes", "Sirloin steak", 200, "g", US.sirloinSteak),
                usAvg("potatoes-steak-and-potatoes", "Potatoes", 250, "g", US.potatoes),
                ing("green-beans-steak-and-potatoes", "Green beans", 100, "g", 44),
                usAvg("butter-steak-and-potatoes", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("garlic-steak-and-potatoes", "Garlic", 2, "cloves", 15),
            ],
            note: "Sirloin with garlic-butter potatoes and green beans.", craving: .steakNight
        ),
        Meal(
            id: "pork-chop-dinner", name: "Pork chops & potatoes",
            description: "Seared pork chops with garlic-butter potatoes and green beans.",
            photo: .asset("photo-pork-chop-dinner"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 45, kcal: 590,
            ingredients: [
                usAvg("pork-chop-pork-chop-dinner", "Pork chop", 180, "g", US.porkChops),
                usAvg("potatoes-pork-chop-dinner", "Potatoes", 250, "g", US.potatoes),
                ing("green-beans-pork-chop-dinner", "Green beans", 100, "g", 44),
                usAvg("butter-pork-chop-dinner", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("garlic-pork-chop-dinner", "Garlic", 2, "cloves", 15),
            ],
            note: "A pork chop instead of steak, with the same potatoes and beans.", craving: .steakNight
        ),
        Meal(
            id: "classic-cheeseburger", name: "Classic cheeseburger",
            description: "Beef patty with cheddar, lettuce and tomato on a toasted bun.",
            photo: .asset("photo-classic-cheeseburger"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 38, kcal: 570,
            ingredients: [
                usAvg("ground-beef-classic-cheeseburger", "Ground beef", 150, "g", US.groundBeef),
                ing("burger-bun-classic-cheeseburger", "Burger bun", 1, "", 37),
                usAvg("cheddar-classic-cheeseburger", "Cheddar", 20, "g", US.cheddar),
                usAvg("romaine-classic-cheeseburger", "Romaine", 20, "g", US.romaine),
                usAvg("tomato-classic-cheeseburger", "Tomato", 40, "g", US.tomatoes),
                ing("ketchup-classic-cheeseburger", "Ketchup", 1, "tbsp", 4),
            ],
            note: "Beef patty, cheddar, lettuce and tomato.", craving: .burger
        ),
        Meal(
            id: "turkey-burger", name: "Turkey burger",
            description: "Seasoned turkey patty with lettuce, tomato and mustard on a bun.",
            photo: .asset("photo-turkey-burger"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 34, kcal: 380,
            ingredients: [
                ing("ground-turkey-turkey-burger", "Ground turkey", 150, "g", 220),
                ing("burger-bun-turkey-burger", "Burger bun", 1, "", 37),
                usAvg("romaine-turkey-burger", "Romaine", 20, "g", US.romaine),
                usAvg("tomato-turkey-burger", "Tomato", 40, "g", US.tomatoes),
                ing("mustard-turkey-burger", "Mustard", 1, "tbsp", 4),
            ],
            note: "A turkey patty instead of beef.", craving: .burger
        ),
        Meal(
            id: "black-bean-burger", name: "Black bean burger",
            description: "Crispy black bean patty with lettuce, tomato and salsa on a bun.",
            photo: .asset("photo-black-bean-burger"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 28, kcal: 500,
            ingredients: [
                usAvg("black-beans-black-bean-burger", "Black beans", 150, "g", US.beansDried, cookedYield: 2.4),
                usAvg("eggs-black-bean-burger", "Eggs", 1, "", US.eggs),
                ing("breadcrumbs-black-bean-burger", "Breadcrumbs", 20, "g", 8),
                ing("burger-bun-black-bean-burger", "Burger bun", 1, "", 37),
                usAvg("romaine-black-bean-burger", "Romaine", 20, "g", US.romaine),
                usAvg("tomato-black-bean-burger", "Tomato", 40, "g", US.tomatoes),
                ing("salsa-black-bean-burger", "Salsa", 1, "tbsp", 20),
            ],
            note: "Black beans, egg and breadcrumbs make the patty.", craving: .burger
        ),
        Meal(
            id: "grilled-chicken-burger", name: "Grilled chicken burger",
            description: "Grilled chicken breast with lettuce, tomato and mayo on a bun.",
            photo: .asset("photo-grilled-chicken-burger"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 39, kcal: 420,
            ingredients: [
                usAvg("chicken-breast-grilled-chicken-burger", "Chicken breast", 150, "g", US.chickenBreast),
                ing("burger-bun-grilled-chicken-burger", "Burger bun", 1, "", 37),
                usAvg("romaine-grilled-chicken-burger", "Romaine", 20, "g", US.romaine),
                usAvg("tomato-grilled-chicken-burger", "Tomato", 40, "g", US.tomatoes),
                ing("mayo-grilled-chicken-burger", "Mayo", 1, "tbsp", 8),
            ],
            note: "A grilled chicken breast instead of a beef patty.", craving: .burger
        ),
        Meal(
            id: "shrimp-scampi-pasta", name: "Shrimp scampi pasta",
            description: "Shrimp in garlic butter and lemon tossed with pasta and parmesan.",
            photo: .asset("photo-shrimp-scampi-pasta"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 47, kcal: 650,
            ingredients: [
                ing("shrimp-shrimp-scampi-pasta", "Shrimp", 150, "g", 300),
                usAvg("dried-pasta-shrimp-scampi-pasta", "Dried pasta", 100, "g", US.pasta),
                usAvg("butter-shrimp-scampi-pasta", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("garlic-shrimp-scampi-pasta", "Garlic", 2, "cloves", 15),
                ing("lemon-wedge-shrimp-scampi-pasta", "Lemon wedge", 1, "", 15),
                ing("parmesan-shrimp-scampi-pasta", "Parmesan", 10, "g", 35),
            ],
            note: "Shrimp in garlic butter with lemon. Ready in 20 minutes.", craving: .pasta
        ),
        Meal(
            id: "chicken-pesto-pasta", name: "Chicken pesto pasta",
            description: "Seared chicken breast and tomatoes tossed with pesto pasta and parmesan.",
            photo: .asset("photo-chicken-pesto-pasta"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 53, kcal: 740,
            ingredients: [
                usAvg("chicken-breast-chicken-pesto-pasta", "Chicken breast", 150, "g", US.chickenBreast),
                usAvg("dried-pasta-chicken-pesto-pasta", "Dried pasta", 100, "g", US.pasta),
                ing("pesto-chicken-pesto-pasta", "Pesto", 2, "tbsp", 72),
                usAvg("tomato-chicken-pesto-pasta", "Tomato", 60, "g", US.tomatoes),
                ing("parmesan-chicken-pesto-pasta", "Parmesan", 10, "g", 35),
            ],
            note: "Chicken breast and tomato tossed with pesto.", craving: .pasta
        ),
        Meal(
            id: "spaghetti-bolognese", name: "Spaghetti bolognese",
            description: "Beef ragù simmered in marinara over spaghetti, with parmesan.",
            photo: .asset("photo-spaghetti-bolognese"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 41, kcal: 740,
            ingredients: [
                usAvg("ground-beef-spaghetti-bolognese", "Ground beef", 120, "g", US.groundBeef),
                usAvg("dried-pasta-spaghetti-bolognese", "Dried pasta", 100, "g", US.pasta),
                ing("marinara-spaghetti-bolognese", "Marinara", 120, "g", 53),
                ing("onion-spaghetti-bolognese", "Onion", 30, "g", 10),
                ing("parmesan-spaghetti-bolognese", "Parmesan", 10, "g", 35),
            ],
            note: "Ground beef in marinara over pasta.", craving: .pasta
        ),
        Meal(
            id: "lentil-bolognese", name: "Lentil bolognese",
            description: "Lentils and carrot simmered in marinara over spaghetti, with parmesan.",
            photo: .asset("photo-lentil-bolognese"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 31, kcal: 680,
            ingredients: [
                ing("green-lentils-lentil-bolognese", "Green lentils", 50, "g", 22),
                usAvg("dried-pasta-lentil-bolognese", "Dried pasta", 100, "g", US.pasta),
                ing("marinara-lentil-bolognese", "Marinara", 120, "g", 53),
                ing("onion-lentil-bolognese", "Onion", 30, "g", 10),
                ing("carrot-lentil-bolognese", "Carrot", 50, "g", 15),
                ing("parmesan-lentil-bolognese", "Parmesan", 10, "g", 35),
            ],
            note: "Green lentils take the place of the beef.", craving: .pasta
        ),
        Meal(
            id: "tuna-white-bean-pasta", name: "Tuna & white bean pasta",
            description: "Pasta with tuna, white beans, garlic, olive oil and lemon.",
            photo: .asset("photo-tuna-white-bean-pasta"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 54, kcal: 780,
            ingredients: [
                ing("canned-tuna-tuna-white-bean-pasta", "Canned tuna", 120, "g", 144),
                usAvg("dried-pasta-tuna-white-bean-pasta", "Dried pasta", 100, "g", US.pasta),
                usAvg("white-beans-tuna-white-bean-pasta", "White beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("olive-oil-tuna-white-bean-pasta", "Olive oil", 1, "tbsp", 10),
                ing("lemon-wedge-tuna-white-bean-pasta", "Lemon wedge", 1, "", 15),
                ing("garlic-tuna-white-bean-pasta", "Garlic", 2, "cloves", 15),
            ],
            note: "Canned tuna and white beans, from the cupboard.", craving: .pasta
        ),
        Meal(
            id: "butter-chicken", name: "Butter chicken",
            description: "Chicken breast in a spiced tomato-butter sauce with cream, over rice.",
            photo: .asset("photo-butter-chicken"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 44, kcal: 700,
            ingredients: [
                usAvg("chicken-breast-butter-chicken", "Chicken breast", 160, "g", US.chickenBreast),
                usAvg("cooked-rice-butter-chicken", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("crushed-tomatoes-butter-chicken", "Crushed tomatoes", 100, "g", 23),
                usAvg("butter-butter-chicken", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("heavy-cream-butter-chicken", "Heavy cream", 2, "tbsp", 28),
                ing("curry-powder-butter-chicken", "Curry powder", 1, "tsp", 10),
                ing("garlic-butter-chicken", "Garlic", 2, "cloves", 15),
            ],
            note: "Chicken breast in a tomato, butter and cream sauce.", craving: .curry
        ),
        Meal(
            id: "thai-green-shrimp-curry", name: "Thai green shrimp curry",
            description: "Shrimp and peppers in green curry coconut sauce over rice.",
            photo: .asset("photo-thai-green-shrimp-curry"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 38, kcal: 630,
            ingredients: [
                ing("shrimp-thai-green-shrimp-curry", "Shrimp", 150, "g", 300),
                ing("coconut-milk-thai-green-shrimp-curry", "Coconut milk", 120, "ml", 140),
                ing("bell-pepper-thai-green-shrimp-curry", "Bell pepper", 60, "g", 34),
                usAvg("cooked-rice-thai-green-shrimp-curry", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("green-curry-paste-thai-green-shrimp-curry", "Green curry paste", 1, "tbsp", 30),
            ],
            note: "Shrimp in coconut milk with green curry paste.", craving: .curry
        ),
        Meal(
            id: "chicken-vegetable-curry", name: "Chicken & pea curry",
            description: "Chicken breast and peas in a light coconut curry over rice.",
            photo: .asset("photo-chicken-vegetable-curry"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 44, kcal: 600,
            ingredients: [
                usAvg("chicken-breast-chicken-vegetable-curry", "Chicken breast", 150, "g", US.chickenBreast),
                ing("coconut-milk-chicken-vegetable-curry", "Coconut milk", 60, "ml", 70),
                ing("frozen-peas-chicken-vegetable-curry", "Frozen peas", 60, "g", 26),
                usAvg("cooked-rice-chicken-vegetable-curry", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("curry-powder-chicken-vegetable-curry", "Curry powder", 1, "tsp", 10),
                ing("onion-chicken-vegetable-curry", "Onion", 40, "g", 13),
            ],
            note: "Chicken breast and peas in a coconut curry.", craving: .curry
        ),
        Meal(
            id: "red-lentil-dal", name: "Red lentil dal",
            description: "Red lentils simmered with tomato, coconut milk and spice, over rice.",
            photo: .asset("photo-red-lentil-dal"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 32, kcal: 760,
            ingredients: [
                ing("red-lentils-red-lentil-dal", "Red lentils", 100, "g", 55),
                usAvg("cooked-rice-red-lentil-dal", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("coconut-milk-red-lentil-dal", "Coconut milk", 60, "ml", 70),
                ing("diced-tomato-red-lentil-dal", "Diced tomato", 100, "g", 30),
                ing("onion-red-lentil-dal", "Onion", 40, "g", 13),
                ing("curry-powder-red-lentil-dal", "Curry powder", 1, "tsp", 10),
                ing("garlic-red-lentil-dal", "Garlic", 2, "cloves", 15),
            ],
            note: "Red lentils, tomato and coconut milk, over rice.", craving: .curry
        ),
        Meal(
            id: "chickpea-curry", name: "Chickpea curry",
            description: "Chickpeas in a spiced tomato-onion sauce over rice, with yogurt.",
            photo: .asset("photo-chickpea-curry"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 25, kcal: 560,
            ingredients: [
                ing("chickpeas-chickpea-curry", "Chickpeas", 150, "g", 60),
                usAvg("cooked-rice-chickpea-curry", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("crushed-tomatoes-chickpea-curry", "Crushed tomatoes", 100, "g", 23),
                ing("onion-chickpea-curry", "Onion", 40, "g", 13),
                ing("curry-powder-chickpea-curry", "Curry powder", 1, "tsp", 10),
                ing("garlic-chickpea-curry", "Garlic", 2, "cloves", 15),
                ing("greek-yogurt-chickpea-curry", "Greek yogurt", 50, "g", 30),
            ],
            note: "Chickpeas in a tomato curry, finished with yogurt.", craving: .curry
        ),
        Meal(
            id: "steak-and-eggs", name: "Steak & eggs",
            description: "Seared sirloin with two fried eggs and crispy potatoes.",
            photo: .asset("photo-steak-and-eggs"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 48, kcal: 620,
            ingredients: [
                usAvg("sirloin-steak-steak-and-eggs", "Sirloin steak", 150, "g", US.sirloinSteak),
                usAvg("eggs-steak-and-eggs", "Eggs", 2, "", US.eggs),
                usAvg("potatoes-steak-and-eggs", "Potatoes", 200, "g", US.potatoes),
                usAvg("butter-steak-and-eggs", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
            ],
            note: "Sirloin, eggs and potatoes.", craving: .breakfast
        ),
        Meal(
            id: "shakshuka", name: "Shakshuka",
            description: "Eggs poached in spiced tomato and pepper sauce with feta, and toast.",
            photo: .asset("photo-shakshuka"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 34, kcal: 530,
            ingredients: [
                usAvg("eggs-shakshuka", "Eggs", 3, "", US.eggs),
                ing("crushed-tomatoes-shakshuka", "Crushed tomatoes", 200, "g", 46),
                ing("bell-pepper-shakshuka", "Bell pepper", 60, "g", 34),
                ing("onion-shakshuka", "Onion", 40, "g", 13),
                ing("feta-shakshuka", "Feta", 30, "g", 80),
                usAvg("bread-slice-shakshuka", "Bread slice", 2, "", US.whiteBread, gramsPerUnit: 28),
            ],
            note: "Eggs poached in a pepper and tomato sauce, in one pan.", craving: .breakfast
        ),
        Meal(
            id: "breakfast-burrito", name: "Breakfast burrito",
            description: "Scrambled eggs, black beans, cheese and salsa in a flour tortilla.",
            photo: .asset("photo-breakfast-burrito"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 40, kcal: 620,
            ingredients: [
                usAvg("eggs-breakfast-burrito", "Eggs", 3, "", US.eggs),
                ing("flour-tortilla-breakfast-burrito", "Flour tortilla", 1, "", 30),
                usAvg("black-beans-breakfast-burrito", "Black beans", 100, "g", US.beansDried, cookedYield: 2.4),
                usAvg("shredded-cheese-breakfast-burrito", "Shredded cheese", 30, "g", US.cheddar),
                ing("salsa-breakfast-burrito", "Salsa", 2, "tbsp", 40),
            ],
            note: "Eggs, black beans and cheese in a tortilla. Done in 15 minutes.", craving: .breakfast
        ),
        Meal(
            id: "spinach-feta-omelette", name: "Spinach & feta omelette",
            description: "Three-egg omelette with spinach and feta, with toast.",
            photo: .asset("photo-spinach-feta-omelette"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 33, kcal: 470,
            ingredients: [
                usAvg("eggs-spinach-feta-omelette", "Eggs", 3, "", US.eggs),
                ing("frozen-spinach-spinach-feta-omelette", "Frozen spinach", 60, "g", 26),
                ing("feta-spinach-feta-omelette", "Feta", 30, "g", 80),
                usAvg("bread-slice-spinach-feta-omelette", "Bread slice", 2, "", US.whiteBread, gramsPerUnit: 28),
            ],
            note: "Eggs, frozen spinach and feta, with toast.", craving: .breakfast
        ),
        Meal(
            id: "chicken-tortilla-soup", name: "Chicken tortilla soup",
            description: "Chicken breast, black beans and tomato in broth with tortilla strips and avocado.",
            photo: .asset("photo-chicken-tortilla-soup"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 49, kcal: 610,
            ingredients: [
                usAvg("chicken-breast-chicken-tortilla-soup", "Chicken breast", 150, "g", US.chickenBreast),
                usAvg("black-beans-chicken-tortilla-soup", "Black beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("crushed-tomatoes-chicken-tortilla-soup", "Crushed tomatoes", 100, "g", 23),
                ing("chicken-broth-chicken-tortilla-soup", "Chicken broth", 300, "ml", 78),
                ing("corn-tortilla-chicken-tortilla-soup", "Corn tortilla", 2, "", 20),
                ing("avocado-chicken-tortilla-soup", "Avocado", 0.5, "", 55),
                ing("lime-wedge-chicken-tortilla-soup", "Lime wedge", 1, "", 10),
            ],
            note: "Chicken breast and black beans in a tomato broth.", craving: .soup
        ),
        Meal(
            id: "chicken-noodle-soup", name: "Chicken noodle soup",
            description: "Chicken breast, pasta, carrot and onion in a simple chicken broth.",
            photo: .asset("photo-chicken-noodle-soup"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 44, kcal: 460,
            ingredients: [
                usAvg("chicken-breast-chicken-noodle-soup", "Chicken breast", 150, "g", US.chickenBreast),
                usAvg("dried-pasta-chicken-noodle-soup", "Dried pasta", 60, "g", US.pasta),
                ing("carrot-chicken-noodle-soup", "Carrot", 50, "g", 15),
                ing("onion-chicken-noodle-soup", "Onion", 40, "g", 13),
                ing("chicken-broth-chicken-noodle-soup", "Chicken broth", 400, "ml", 104),
            ],
            note: "Chicken breast, pasta, carrot and onion in broth.", craving: .soup
        ),
        Meal(
            id: "minestrone", name: "White bean minestrone",
            description: "White beans, pasta, zucchini and carrot in a tomato broth with parmesan.",
            photo: .asset("photo-minestrone"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 26, kcal: 470,
            ingredients: [
                usAvg("white-beans-minestrone", "White beans", 150, "g", US.beansDried, cookedYield: 2.4),
                usAvg("dried-pasta-minestrone", "Dried pasta", 40, "g", US.pasta),
                ing("zucchini-minestrone", "Zucchini", 80, "g", 35),
                ing("carrot-minestrone", "Carrot", 50, "g", 15),
                ing("diced-tomato-minestrone", "Diced tomato", 100, "g", 30),
                ing("vegetable-broth-minestrone", "Vegetable broth", 300, "ml", 78),
                ing("parmesan-minestrone", "Parmesan", 10, "g", 35),
            ],
            note: "White beans, pasta and vegetables in tomato broth.", craving: .soup
        ),
        Meal(
            id: "black-bean-soup", name: "Black bean soup",
            description: "Black beans simmered with tomato and onion, topped with cheddar and sour cream.",
            photo: .asset("photo-black-bean-soup"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 25, kcal: 420,
            ingredients: [
                usAvg("black-beans-black-bean-soup", "Black beans", 200, "g", US.beansDried, cookedYield: 2.4),
                ing("vegetable-broth-black-bean-soup", "Vegetable broth", 300, "ml", 78),
                ing("onion-black-bean-soup", "Onion", 40, "g", 13),
                ing("diced-tomato-black-bean-soup", "Diced tomato", 100, "g", 30),
                ing("sour-cream-black-bean-soup", "Sour cream", 1, "tbsp", 8),
                usAvg("cheddar-black-bean-soup", "Cheddar", 20, "g", US.cheddar),
            ],
            note: "Black beans blended with broth, topped with cheddar.", craving: .soup
        ),
        Meal(
            id: "chicken-quinoa-bowl", name: "Chicken quinoa bowl",
            description: "Grilled chicken over quinoa with roasted vegetables, avocado and tahini.",
            photo: .asset("photo-chicken-quinoa-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 46, kcal: 630,
            ingredients: [
                usAvg("chicken-breast-chicken-quinoa-bowl", "Chicken breast", 150, "g", US.chickenBreast),
                ing("quinoa-chicken-quinoa-bowl", "Quinoa", 150, "g", 56),
                ing("roasted-vegetable-mix-chicken-quinoa-bowl", "Roasted vegetable mix", 120, "g", 55),
                ing("tahini-dressing-chicken-quinoa-bowl", "Tahini dressing", 1, "tbsp", 25),
                ing("avocado-chicken-quinoa-bowl", "Avocado", 0.5, "", 55),
            ],
            note: "Chicken breast and quinoa with roasted vegetables. Holds well in the fridge.", craving: .grainBowl
        ),
        Meal(
            id: "salmon-grain-bowl", name: "Salmon grain bowl",
            description: "Roasted salmon over quinoa with cucumber, edamame and tahini.",
            photo: .asset("photo-salmon-grain-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 43, kcal: 630,
            ingredients: [
                ing("salmon-fillet-salmon-grain-bowl", "Salmon fillet", 140, "g", 336),
                ing("quinoa-salmon-grain-bowl", "Quinoa", 150, "g", 56),
                ing("cucumber-salmon-grain-bowl", "Cucumber", 60, "g", 25),
                ing("edamame-salmon-grain-bowl", "Edamame", 50, "g", 36),
                ing("tahini-dressing-salmon-grain-bowl", "Tahini dressing", 1, "tbsp", 25),
            ],
            note: "Salmon over quinoa with cucumber and edamame.", craving: .grainBowl
        ),
        Meal(
            id: "lentil-egg-grain-bowl", name: "Lentil & egg grain bowl",
            description: "Lentils and quinoa with roasted vegetables, two soft eggs and tahini.",
            photo: .asset("photo-lentil-egg-grain-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 36, kcal: 620,
            ingredients: [
                ing("green-lentils-lentil-egg-grain-bowl", "Green lentils", 60, "g", 27),
                ing("quinoa-lentil-egg-grain-bowl", "Quinoa", 100, "g", 37),
                usAvg("eggs-lentil-egg-grain-bowl", "Eggs", 2, "", US.eggs),
                ing("roasted-vegetable-mix-lentil-egg-grain-bowl", "Roasted vegetable mix", 120, "g", 55),
                ing("tahini-dressing-lentil-egg-grain-bowl", "Tahini dressing", 1, "tbsp", 25),
            ],
            note: "Lentils and eggs replace the meat.", craving: .grainBowl
        ),
        Meal(
            id: "spicy-tuna-poke", name: "Spicy tuna poke bowl",
            description: "Ahi tuna in spicy mayo over rice with cucumber, avocado and scallion.",
            photo: .asset("photo-spicy-tuna-poke"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 40, kcal: 610,
            ingredients: [
                ing("ahi-tuna-spicy-tuna-poke", "Ahi tuna", 130, "g", 520),
                usAvg("cooked-rice-spicy-tuna-poke", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("mayo-spicy-tuna-poke", "Mayo", 1, "tbsp", 8),
                ing("cucumber-spicy-tuna-poke", "Cucumber", 60, "g", 25),
                ing("avocado-spicy-tuna-poke", "Avocado", 0.5, "", 55),
                ing("scallion-spicy-tuna-poke", "Scallion", 1, "", 10),
                ing("soy-sauce-spicy-tuna-poke", "Soy sauce", 1, "tbsp", 15),
            ],
            note: "Raw tuna in spicy mayo over rice. Buy sushi-grade fish.", craving: .japaneseBowl
        ),
        Meal(
            id: "egg-edamame-rice-bowl", name: "Egg & edamame rice bowl",
            description: "A soft egg over rice with edamame, scallion, soy and sesame.",
            photo: .asset("photo-egg-edamame-rice-bowl"), tags: [.quick, .under8],
            timeMinutes: 15, proteinG: 18, kcal: 390,
            ingredients: [
                usAvg("eggs-egg-edamame-rice-bowl", "Eggs", 1, "", US.eggs),
                ing("edamame-egg-edamame-rice-bowl", "Edamame", 40, "g", 29),
                usAvg("cooked-rice-egg-edamame-rice-bowl", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("scallion-egg-edamame-rice-bowl", "Scallion", 1, "", 10),
                ing("soy-sauce-egg-edamame-rice-bowl", "Soy sauce", 1, "tbsp", 15),
                ing("sesame-seeds-egg-edamame-rice-bowl", "Sesame seeds", 1, "tsp", 18),
            ],
            note: "A soft egg and edamame over rice. Done in 15 minutes.", craving: .japaneseBowl
        ),
        Meal(
            id: "shrimp-tacos", name: "Shrimp tacos",
            description: "Seared shrimp in corn tortillas with cabbage slaw, lime and a creamy sauce.",
            photo: .asset("photo-shrimp-tacos"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 35, kcal: 400,
            ingredients: [
                ing("shrimp-shrimp-tacos", "Shrimp", 150, "g", 300),
                ing("corn-tortilla-shrimp-tacos", "Corn tortilla", 3, "", 30),
                ing("cabbage-shrimp-tacos", "Cabbage", 50, "g", 10),
                ing("mayo-shrimp-tacos", "Mayo", 1, "tbsp", 8),
                ing("lime-wedge-shrimp-tacos", "Lime wedge", 1, "", 10),
                ing("salsa-shrimp-tacos", "Salsa", 1, "tbsp", 20),
            ],
            note: "Seared shrimp with cabbage slaw in corn tortillas.", craving: .texMex
        ),
        Meal(
            id: "chicken-enchiladas", name: "Chicken enchiladas",
            description: "Chicken rolled in flour tortillas, baked in red enchilada sauce with cheese.",
            photo: .asset("photo-chicken-enchiladas"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 51, kcal: 640,
            ingredients: [
                usAvg("chicken-breast-chicken-enchiladas", "Chicken breast", 150, "g", US.chickenBreast),
                ing("flour-tortilla-chicken-enchiladas", "Flour tortilla", 2, "", 60),
                ing("enchilada-sauce-chicken-enchiladas", "Enchilada sauce", 120, "g", 48),
                usAvg("shredded-cheese-chicken-enchiladas", "Shredded cheese", 30, "g", US.cheddar),
                ing("onion-chicken-enchiladas", "Onion", 30, "g", 10),
            ],
            note: "Chicken breast rolled in tortillas and baked in sauce.", craving: .texMex
        ),
        Meal(
            id: "white-chicken-chili", name: "White chicken chili",
            description: "Chicken breast and white beans simmered in broth with cumin, cheddar and sour cream.",
            photo: .asset("photo-white-chicken-chili"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 55, kcal: 560,
            ingredients: [
                usAvg("chicken-breast-white-chicken-chili", "Chicken breast", 150, "g", US.chickenBreast),
                usAvg("white-beans-white-chicken-chili", "White beans", 150, "g", US.beansDried, cookedYield: 2.4),
                ing("onion-white-chicken-chili", "Onion", 40, "g", 13),
                ing("chicken-broth-white-chicken-chili", "Chicken broth", 200, "ml", 52),
                ing("chili-spice-blend-white-chicken-chili", "Chili spice blend", 1, "tsp", 10),
                usAvg("cheddar-white-chicken-chili", "Cheddar", 20, "g", US.cheddar),
                ing("sour-cream-white-chicken-chili", "Sour cream", 1, "tbsp", 8),
            ],
            note: "Chicken breast and white beans in broth, no tomato.", craving: .chiliStew
        ),
        Meal(
            id: "chickpea-tomato-stew", name: "Chickpea & tomato stew",
            description: "Chickpeas and carrot simmered with tomato, onion and warm spice.",
            photo: .asset("photo-chickpea-tomato-stew"), tags: [.under8],
            timeMinutes: 30, proteinG: 16, kcal: 320,
            ingredients: [
                ing("chickpeas-chickpea-tomato-stew", "Chickpeas", 150, "g", 60),
                ing("diced-tomato-chickpea-tomato-stew", "Diced tomato", 150, "g", 45),
                ing("onion-chickpea-tomato-stew", "Onion", 40, "g", 13),
                ing("carrot-chickpea-tomato-stew", "Carrot", 50, "g", 15),
                ing("warm-spice-blend-chickpea-tomato-stew", "Warm spice blend", 1, "tsp", 10),
            ],
            note: "Chickpeas and carrot in tomato. Freezes well.", craving: .chiliStew
        ),
        Meal(
            id: "shrimp-greek-salad", name: "Shrimp Greek salad",
            description: "Garlicky shrimp on romaine with cucumber, tomato, feta, olives and lemon.",
            photo: .asset("photo-shrimp-greek-salad"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 15, proteinG: 36, kcal: 320,
            ingredients: [
                ing("shrimp-shrimp-greek-salad", "Shrimp", 150, "g", 300),
                usAvg("romaine-shrimp-greek-salad", "Romaine", 80, "g", US.romaine),
                ing("cucumber-shrimp-greek-salad", "Cucumber", 60, "g", 25),
                usAvg("tomato-shrimp-greek-salad", "Tomato", 60, "g", US.tomatoes),
                ing("feta-shrimp-greek-salad", "Feta", 30, "g", 80),
                ing("olives-shrimp-greek-salad", "Olives", 20, "g", 35),
                ing("lemon-dressing-shrimp-greek-salad", "Lemon dressing", 1, "tbsp", 13),
            ],
            note: "Shrimp instead of chicken, with the same salad.", craving: .greekSalad
        ),
        Meal(
            id: "lentil-greek-salad", name: "Lentil Greek salad",
            description: "Green lentils with cucumber, tomato, feta, olives and a lemon dressing.",
            photo: .asset("photo-lentil-greek-salad"), tags: [.under8],
            timeMinutes: 30, proteinG: 20, kcal: 390,
            ingredients: [
                ing("green-lentils-lentil-greek-salad", "Green lentils", 60, "g", 27),
                ing("cucumber-lentil-greek-salad", "Cucumber", 60, "g", 25),
                usAvg("tomato-lentil-greek-salad", "Tomato", 60, "g", US.tomatoes),
                ing("feta-lentil-greek-salad", "Feta", 30, "g", 80),
                ing("olives-lentil-greek-salad", "Olives", 20, "g", 35),
                ing("lemon-dressing-lentil-greek-salad", "Lemon dressing", 1, "tbsp", 13),
            ],
            note: "Lentils instead of meat. Keeps a day or two in the fridge.", craving: .greekSalad
        ),
        Meal(
            id: "kung-pao-chicken", name: "Kung pao chicken",
            description: "Chicken breast with peanuts and peppers in a glossy, spicy sauce over rice.",
            photo: .asset("photo-kung-pao-chicken"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 46, kcal: 610,
            ingredients: [
                usAvg("chicken-breast-kung-pao-chicken", "Chicken breast", 150, "g", US.chickenBreast),
                ing("peanuts-kung-pao-chicken", "Peanuts", 20, "g", 20),
                ing("bell-pepper-kung-pao-chicken", "Bell pepper", 60, "g", 34),
                usAvg("cooked-rice-kung-pao-chicken", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("ginger-soy-sauce-kung-pao-chicken", "Ginger-soy sauce", 1, "tbsp", 20),
                ing("garlic-kung-pao-chicken", "Garlic", 2, "cloves", 15),
            ],
            note: "Chicken breast with peanuts and peppers.", craving: .wok
        ),
        Meal(
            id: "vegetable-lo-mein", name: "Vegetable lo mein",
            description: "Noodles tossed with mushrooms, pepper, carrot and an egg in ginger-soy.",
            photo: .asset("photo-vegetable-lo-mein"), tags: [.quick, .under8],
            timeMinutes: 20, proteinG: 14, kcal: 510,
            ingredients: [
                ing("rice-noodles-vegetable-lo-mein", "Rice noodles", 100, "g", 40),
                ing("mushrooms-vegetable-lo-mein", "Mushrooms", 80, "g", 88),
                ing("bell-pepper-vegetable-lo-mein", "Bell pepper", 60, "g", 34),
                ing("carrot-vegetable-lo-mein", "Carrot", 50, "g", 15),
                usAvg("eggs-vegetable-lo-mein", "Eggs", 1, "", US.eggs),
                ing("ginger-soy-sauce-vegetable-lo-mein", "Ginger-soy sauce", 1, "tbsp", 20),
            ],
            note: "Noodles with mushrooms, peppers, carrot and egg.", craving: .wok
        ),
        Meal(
            id: "salmon-and-potatoes", name: "Salmon & potatoes",
            description: "Pan-seared salmon with garlic-butter potatoes and green beans.",
            photo: .asset("photo-salmon-and-potatoes"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 39, kcal: 670,
            ingredients: [
                ing("salmon-fillet-salmon-and-potatoes", "Salmon fillet", 160, "g", 384),
                usAvg("potatoes-salmon-and-potatoes", "Potatoes", 250, "g", US.potatoes),
                ing("green-beans-salmon-and-potatoes", "Green beans", 100, "g", 44),
                usAvg("butter-salmon-and-potatoes", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("garlic-salmon-and-potatoes", "Garlic", 2, "cloves", 15),
            ],
            note: "Salmon with garlic-butter potatoes and green beans.", craving: .steakNight
        ),
        Meal(
            id: "chicken-thigh-potatoes", name: "Chicken thighs & potatoes",
            description: "Crispy-skinned chicken thighs with garlic-butter potatoes and green beans.",
            photo: .asset("photo-chicken-thigh-potatoes"), tags: [.highProtein, .under8],
            timeMinutes: 40, proteinG: 43, kcal: 590,
            ingredients: [
                ing("chicken-thigh-chicken-thigh-potatoes", "Chicken thigh", 180, "g", 259),
                usAvg("potatoes-chicken-thigh-potatoes", "Potatoes", 250, "g", US.potatoes),
                ing("green-beans-chicken-thigh-potatoes", "Green beans", 100, "g", 44),
                usAvg("butter-chicken-thigh-potatoes", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("garlic-chicken-thigh-potatoes", "Garlic", 2, "cloves", 15),
            ],
            note: "Chicken thighs instead of steak, with the same potatoes and beans.", craving: .steakNight
        ),
        Meal(
            id: "salmon-burger", name: "Salmon burger",
            description: "A seared salmon patty with lettuce, tomato and tzatziki on a toasted bun.",
            photo: .asset("photo-salmon-burger"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 42, kcal: 590,
            ingredients: [
                ing("salmon-fillet-salmon-burger", "Salmon fillet", 140, "g", 336),
                ing("breadcrumbs-salmon-burger", "Breadcrumbs", 15, "g", 6),
                usAvg("eggs-salmon-burger", "Eggs", 1, "", US.eggs),
                ing("burger-bun-salmon-burger", "Burger bun", 1, "", 37),
                usAvg("romaine-salmon-burger", "Romaine", 20, "g", US.romaine),
                usAvg("tomato-salmon-burger", "Tomato", 40, "g", US.tomatoes),
                ing("tzatziki-salmon-burger", "Tzatziki", 1, "tbsp", 20),
            ],
            note: "A salmon patty with tzatziki.", craving: .burger
        ),
        Meal(
            id: "chickpea-burger", name: "Chickpea burger",
            description: "A crisp chickpea patty with lettuce, tomato and tzatziki on a bun.",
            photo: .asset("photo-chickpea-burger"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 28, kcal: 570,
            ingredients: [
                ing("chickpeas-chickpea-burger", "Chickpeas", 150, "g", 60),
                usAvg("eggs-chickpea-burger", "Eggs", 1, "", US.eggs),
                ing("breadcrumbs-chickpea-burger", "Breadcrumbs", 20, "g", 8),
                ing("burger-bun-chickpea-burger", "Burger bun", 1, "", 37),
                usAvg("romaine-chickpea-burger", "Romaine", 20, "g", US.romaine),
                usAvg("tomato-chickpea-burger", "Tomato", 40, "g", US.tomatoes),
                ing("tzatziki-chickpea-burger", "Tzatziki", 1, "tbsp", 20),
            ],
            note: "Chickpeas, egg and breadcrumbs make the patty.", craving: .burger
        ),
        Meal(
            id: "turkey-meatball-spaghetti", name: "Turkey meatball spaghetti",
            description: "Turkey meatballs simmered in marinara over spaghetti, with parmesan.",
            photo: .asset("photo-turkey-meatball-spaghetti"), tags: [.highProtein, .under8],
            timeMinutes: 35, proteinG: 42, kcal: 690,
            ingredients: [
                ing("ground-turkey-turkey-meatball-spaghetti", "Ground turkey", 120, "g", 176),
                ing("breadcrumbs-turkey-meatball-spaghetti", "Breadcrumbs", 10, "g", 4),
                usAvg("dried-pasta-turkey-meatball-spaghetti", "Dried pasta", 100, "g", US.pasta),
                ing("marinara-turkey-meatball-spaghetti", "Marinara", 120, "g", 53),
                ing("parmesan-turkey-meatball-spaghetti", "Parmesan", 10, "g", 35),
            ],
            note: "Turkey meatballs instead of ground beef.", craving: .pasta
        ),
        Meal(
            id: "broccoli-white-bean-pasta", name: "Broccoli & white bean pasta",
            description: "Pasta with broccoli, white beans, garlic, olive oil and parmesan.",
            photo: .asset("photo-broccoli-white-bean-pasta"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 30, kcal: 720,
            ingredients: [
                usAvg("dried-pasta-broccoli-white-bean-pasta", "Dried pasta", 100, "g", US.pasta),
                ing("broccoli-broccoli-white-bean-pasta", "Broccoli", 120, "g", 37),
                usAvg("white-beans-broccoli-white-bean-pasta", "White beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("garlic-broccoli-white-bean-pasta", "Garlic", 2, "cloves", 15),
                ing("olive-oil-broccoli-white-bean-pasta", "Olive oil", 1, "tbsp", 10),
                ing("parmesan-broccoli-white-bean-pasta", "Parmesan", 10, "g", 35),
            ],
            note: "Broccoli and white beans instead of meat sauce.", craving: .pasta
        ),
        Meal(
            id: "beef-massaman-curry", name: "Beef massaman curry",
            description: "Sirloin and potatoes in a rich coconut curry with peanuts, over rice.",
            photo: .asset("photo-beef-massaman-curry"), tags: [.highProtein, .under8],
            timeMinutes: 40, proteinG: 45, kcal: 860,
            ingredients: [
                usAvg("sirloin-steak-beef-massaman-curry", "Sirloin steak", 150, "g", US.sirloinSteak),
                usAvg("potatoes-beef-massaman-curry", "Potatoes", 150, "g", US.potatoes),
                ing("coconut-milk-beef-massaman-curry", "Coconut milk", 120, "ml", 140),
                ing("peanuts-beef-massaman-curry", "Peanuts", 15, "g", 15),
                ing("curry-powder-beef-massaman-curry", "Curry powder", 1, "tsp", 10),
                usAvg("cooked-rice-beef-massaman-curry", "Cooked rice", 150, "g", US.riceUncooked, cookedYield: 2.6),
            ],
            note: "Beef and potatoes in a coconut and peanut curry.", craving: .curry
        ),
        Meal(
            id: "tofu-tikka-masala", name: "Tofu tikka masala",
            description: "Crisped tofu in a creamy spiced tomato sauce with yogurt, over rice.",
            photo: .asset("photo-tofu-tikka-masala"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 43, kcal: 710,
            ingredients: [
                ing("firm-tofu-tofu-tikka-masala", "Firm tofu", 200, "g", 120),
                ing("crushed-tomatoes-tofu-tikka-masala", "Crushed tomatoes", 100, "g", 23),
                ing("coconut-milk-tofu-tikka-masala", "Coconut milk", 60, "ml", 70),
                ing("greek-yogurt-tofu-tikka-masala", "Greek yogurt", 50, "g", 30),
                ing("curry-powder-tofu-tikka-masala", "Curry powder", 1, "tsp", 10),
                ing("onion-tofu-tikka-masala", "Onion", 40, "g", 13),
                usAvg("cooked-rice-tofu-tikka-masala", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
            ],
            note: "Tofu instead of chicken, in a tomato and yogurt sauce.", craving: .curry
        ),
        Meal(
            id: "huevos-rancheros", name: "Huevos rancheros",
            description: "Fried eggs on warm corn tortillas with black beans, salsa and cheese.",
            photo: .asset("photo-huevos-rancheros"), tags: [.highProtein, .quick, .under8],
            timeMinutes: 20, proteinG: 30, kcal: 470,
            ingredients: [
                usAvg("eggs-huevos-rancheros", "Eggs", 2, "", US.eggs),
                ing("corn-tortilla-huevos-rancheros", "Corn tortilla", 2, "", 20),
                usAvg("black-beans-huevos-rancheros", "Black beans", 100, "g", US.beansDried, cookedYield: 2.4),
                ing("salsa-huevos-rancheros", "Salsa", 2, "tbsp", 40),
                usAvg("shredded-cheese-huevos-rancheros", "Shredded cheese", 20, "g", US.cheddar),
            ],
            note: "Fried eggs on corn tortillas with black beans and salsa.", craving: .breakfast
        ),
        Meal(
            id: "salmon-egg-breakfast-bowl", name: "Salmon & egg breakfast bowl",
            description: "Flaked salmon over potatoes with a soft egg, spinach and lemon.",
            photo: .asset("photo-salmon-egg-breakfast-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 36, kcal: 590,
            ingredients: [
                ing("salmon-fillet-salmon-egg-breakfast-bowl", "Salmon fillet", 120, "g", 288),
                usAvg("eggs-salmon-egg-breakfast-bowl", "Eggs", 1, "", US.eggs),
                usAvg("potatoes-salmon-egg-breakfast-bowl", "Potatoes", 200, "g", US.potatoes),
                ing("frozen-spinach-salmon-egg-breakfast-bowl", "Frozen spinach", 60, "g", 26),
                usAvg("butter-salmon-egg-breakfast-bowl", "Butter", 1, "tbsp", US.butter, gramsPerUnit: 14.2),
                ing("lemon-wedge-salmon-egg-breakfast-bowl", "Lemon wedge", 1, "", 15),
            ],
            note: "Salmon, eggs, potatoes and spinach.", craving: .breakfast
        ),
        Meal(
            id: "thai-coconut-chicken-soup", name: "Thai coconut chicken soup",
            description: "Chicken and mushrooms in a lime-bright coconut broth.",
            photo: .asset("photo-thai-coconut-chicken-soup"), tags: [.highProtein, .under8],
            timeMinutes: 25, proteinG: 40, kcal: 460,
            ingredients: [
                usAvg("chicken-breast-thai-coconut-chicken-soup", "Chicken breast", 150, "g", US.chickenBreast),
                ing("coconut-milk-thai-coconut-chicken-soup", "Coconut milk", 120, "ml", 140),
                ing("chicken-broth-thai-coconut-chicken-soup", "Chicken broth", 300, "ml", 78),
                ing("mushrooms-thai-coconut-chicken-soup", "Mushrooms", 80, "g", 88),
                ing("lime-wedge-thai-coconut-chicken-soup", "Lime wedge", 1, "", 10),
                ing("curry-powder-thai-coconut-chicken-soup", "Curry powder", 1, "tsp", 10),
            ],
            note: "Chicken and mushrooms in coconut broth with lime.", craving: .soup
        ),
        Meal(
            id: "green-lentil-soup", name: "Green lentil soup",
            description: "Lentils, carrot and onion simmered in a tomato broth.",
            photo: .asset("photo-green-lentil-soup"), tags: [.under8],
            timeMinutes: 40, proteinG: 22, kcal: 350,
            ingredients: [
                ing("green-lentils-green-lentil-soup", "Green lentils", 80, "g", 36),
                ing("carrot-green-lentil-soup", "Carrot", 50, "g", 15),
                ing("onion-green-lentil-soup", "Onion", 40, "g", 13),
                ing("diced-tomato-green-lentil-soup", "Diced tomato", 100, "g", 30),
                ing("vegetable-broth-green-lentil-soup", "Vegetable broth", 300, "ml", 78),
            ],
            note: "Green lentils, carrot and onion in tomato broth.", craving: .soup
        ),
        Meal(
            id: "chicken-shawarma-bowl", name: "Chicken shawarma bowl",
            description: "Spiced chicken breast over rice with cucumber, tomato and tzatziki.",
            photo: .asset("photo-chicken-shawarma-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 44, kcal: 530,
            ingredients: [
                usAvg("chicken-breast-chicken-shawarma-bowl", "Chicken breast", 160, "g", US.chickenBreast),
                usAvg("cooked-rice-chicken-shawarma-bowl", "Cooked rice", 180, "g", US.riceUncooked, cookedYield: 2.6),
                ing("cucumber-chicken-shawarma-bowl", "Cucumber", 60, "g", 25),
                usAvg("tomato-chicken-shawarma-bowl", "Tomato", 60, "g", US.tomatoes),
                ing("tzatziki-chicken-shawarma-bowl", "Tzatziki", 2, "tbsp", 40),
                ing("warm-spice-blend-chicken-shawarma-bowl", "Warm spice blend", 1, "tsp", 10),
            ],
            note: "Spiced chicken breast over rice with tzatziki.", craving: .grainBowl
        ),
        Meal(
            id: "falafel-grain-bowl", name: "Chickpea falafel bowl",
            description: "Crisp spiced chickpeas over quinoa with cucumber, tomato and tahini.",
            photo: .asset("photo-falafel-grain-bowl"), tags: [.under8],
            timeMinutes: 25, proteinG: 22, kcal: 500,
            ingredients: [
                ing("chickpeas-falafel-grain-bowl", "Chickpeas", 150, "g", 60),
                ing("quinoa-falafel-grain-bowl", "Quinoa", 120, "g", 44),
                ing("cucumber-falafel-grain-bowl", "Cucumber", 60, "g", 25),
                usAvg("tomato-falafel-grain-bowl", "Tomato", 60, "g", US.tomatoes),
                ing("tahini-dressing-falafel-grain-bowl", "Tahini dressing", 1, "tbsp", 25),
                ing("warm-spice-blend-falafel-grain-bowl", "Warm spice blend", 1, "tsp", 10),
            ],
            note: "Spiced chickpeas, baked instead of fried.", craving: .grainBowl
        ),
        Meal(
            id: "steak-grain-bowl", name: "Steak grain bowl",
            description: "Sliced sirloin over quinoa with roasted vegetables, avocado and chimichurri.",
            photo: .asset("photo-steak-grain-bowl"), tags: [.highProtein, .under8],
            timeMinutes: 30, proteinG: 41, kcal: 640,
            ingredients: [
                usAvg("sirloin-steak-steak-grain-bowl", "Sirloin steak", 150, "g", US.sirloinSteak),
                ing("quinoa-steak-grain-bowl", "Quinoa", 150, "g", 56),
                ing("roasted-vegetable-mix-steak-grain-bowl", "Roasted vegetable mix", 120, "g", 55),
                ing("avocado-steak-grain-bowl", "Avocado", 0.5, "", 55),
                ing("chimichurri-steak-grain-bowl", "Chimichurri", 1, "tbsp", 40),
            ],
            note: "Sirloin over quinoa with roasted vegetables and chimichurri.", craving: .grainBowl
        ),
    ]
}
