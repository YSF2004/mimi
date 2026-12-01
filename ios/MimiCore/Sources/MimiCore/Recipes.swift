import Foundation

extension Meal {
    /// How to cook it, in order. Steps name ingredients without quantities, so they read the
    /// same at any serving size; the ingredient list carries the amounts.
    public var steps: [String] { RecipeSteps.byMealId[id] ?? [] }
}

/// Short, plain cooking steps for every meal. Doneness cues use the USDA's safe minimum
/// internal temperatures where they apply.
public enum RecipeSteps {
    public static let byMealId: [String: [String]] = [
        // Japanese-style bowls
        "miso-salmon-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Pat the salmon dry and brush the top with the miso glaze.",
            "Sear the salmon skin-side down in a hot oiled pan for 4 minutes, flip and cook 2–3 minutes more, until it flakes easily or reaches 145°F.",
            "Meanwhile, char the broccoli in another pan or steam it until bright green and just tender.",
            "Slice the avocado. Fill each bowl with rice, then the salmon, broccoli and avocado.",
        ],
        "sesame-tofu-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Press the tofu between towels for 10 minutes, then cut it into cubes.",
            "Fry the tofu in a little oil over medium-high heat, turning, until golden on all sides, about 10 minutes.",
            "Warm the edamame in boiling water for 2 minutes and drain.",
            "Toss the tofu with the sesame sauce. Top the rice with tofu, shredded carrot and edamame.",
        ],
        "teriyaki-chicken-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Sear the chicken thighs in a hot oiled pan, 5–6 minutes per side, until they reach 165°F.",
            "Pour in the teriyaki sauce and let it bubble for a minute, turning the chicken to glaze it.",
            "Slice the chicken, cucumber and scallion.",
            "Top the rice with chicken and cucumber, spoon over the pan glaze, and finish with scallion and sesame seeds.",
        ],
        "ahi-poke-bowl": [
            "Use sushi-grade tuna, kept cold until you serve. Cook the rice and let it cool to warm.",
            "Cut the tuna into small cubes and toss it with the soy sauce. Chill while you prep the rest.",
            "Warm the edamame in boiling water for 2 minutes, drain and cool.",
            "Slice the cucumber and avocado.",
            "Fill each bowl with rice, arrange the tuna, cucumber, avocado and edamame on top, and finish with sesame seeds.",
        ],
        "gyudon-beef-bowl": [
            "Cook the rice, or warm leftover rice. Slice the steak as thinly as you can across the grain.",
            "Slice the onion and simmer it in a splash of water with the soy sauce for 5 minutes, until soft.",
            "Add the beef and simmer, stirring, for 2–3 minutes, until just cooked through.",
            "Poach or soft-boil the egg: 6½ minutes in boiling water, then into cold water before peeling.",
            "Spoon the beef and onion with their juices over the rice, top with the egg and sliced scallion.",
        ],

        // Tex-Mex
        "chicken-fajita-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Slice the chicken, bell pepper and onion into strips.",
            "Sear the chicken in a hot oiled pan for 6–8 minutes, until no longer pink inside (165°F). Move it to a plate.",
            "In the same pan, cook the pepper and onion for 4–5 minutes, until charred at the edges.",
            "Top the rice with chicken and vegetables, add the salsa, and squeeze over the lime.",
        ],
        "black-bean-quesadilla": [
            "Rinse and drain the beans. Dice the bell pepper.",
            "Lay out the tortillas and cover half of each with beans, pepper and shredded cheese. Fold them over.",
            "Cook in a dry pan over medium heat, 2–3 minutes per side, until golden and the cheese has melted.",
            "Cut into wedges and serve with the salsa and sour cream.",
        ],
        "black-bean-burrito-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Rinse and drain the beans, then warm them in a small pot with a splash of water.",
            "Dice the bell pepper and soften it in a little oil for 3 minutes.",
            "Fry or scramble the eggs until set.",
            "Top the rice with beans, pepper and eggs, then add the salsa and cheese and squeeze over the lime.",
        ],
        "carne-asada-tacos": [
            "Pat the steak dry and season it with salt and pepper.",
            "Sear it in a very hot pan, 3–4 minutes per side for medium (145°F), then rest it for 5 minutes.",
            "Finely dice the onion. Warm the tortillas in a dry pan for 30 seconds per side.",
            "Slice the steak thinly across the grain.",
            "Fill the tortillas with steak, onion and salsa, and squeeze over the lime.",
        ],
        "chicken-tinga-tacos": [
            "Simmer the chicken thighs in water for 15–18 minutes, until they reach 165°F, then shred them with two forks.",
            "Slice the onion and soften it in a little oil for 4 minutes.",
            "Add the crushed tomatoes and the chopped chipotle in adobo, and simmer for 5 minutes.",
            "Stir in the shredded chicken and simmer 5 minutes more, until saucy.",
            "Warm the tortillas, fill them with the chicken, and serve with lime.",
        ],
        "black-bean-tacos": [
            "Rinse and drain the beans. Warm them in a pan with a pinch of cumin and salt, lightly mashing some.",
            "Thinly shred the cabbage.",
            "Warm the tortillas in a dry pan for 30 seconds per side.",
            "Fill the tortillas with beans, cheese, cabbage and salsa, and squeeze over the lime.",
        ],

        // Chili and stew
        "turkey-chili": [
            "Dice the onion and soften it in a little oil for 4 minutes.",
            "Add the turkey and brown it, breaking it up, until no pink remains (165°F).",
            "Stir in the chili spice blend for 30 seconds, then add the diced tomato and drained kidney beans.",
            "Simmer for 20 minutes, stirring now and then, adding a splash of water if it gets thick.",
            "Season to taste and serve topped with cheddar.",
        ],
        "red-lentil-stew": [
            "Dice the onion and carrot and soften them in a little oil for 5 minutes.",
            "Stir in the warm spice blend for 30 seconds.",
            "Add the rinsed lentils, diced tomato and about three times their volume of water.",
            "Simmer for 20 minutes, until the lentils have broken down.",
            "Stir in the coconut milk, season with salt, and simmer 2 minutes more.",
        ],
        "three-bean-chili": [
            "Dice the onion and soften it in a little oil for 4 minutes.",
            "Stir in the chili spice blend for 30 seconds.",
            "Add the rinsed kidney, black and pinto beans and the diced tomato, with a splash of water.",
            "Simmer for 20 minutes, mashing a few beans to thicken it.",
            "Season to taste and serve topped with cheddar.",
        ],
        "beef-bean-chili": [
            "Dice the onion and soften it in a little oil for 4 minutes.",
            "Add the ground beef and brown it, breaking it up, until no pink remains (160°F). Spoon off extra fat.",
            "Stir in the chili spice blend for 30 seconds, then add the diced tomato and drained kidney beans.",
            "Simmer for 25 minutes, stirring now and then.",
            "Serve topped with cheddar and a spoonful of sour cream.",
        ],

        // Greek salads
        "greek-chicken-salad": [
            "Season the chicken and grill or pan-sear it, 6–7 minutes per side, until it reaches 165°F. Rest it for 5 minutes.",
            "Chop the cucumber and tomato.",
            "Slice the chicken.",
            "Toss the vegetables and olives with the lemon dressing, top with chicken and crumbled feta.",
            "Warm the pita and serve it on the side.",
        ],
        "white-bean-salad": [
            "Rinse and drain the white beans.",
            "Chop the cucumber and tomato.",
            "Toss the beans, vegetables and olives with the lemon dressing.",
            "Crumble the feta over the top and season with pepper.",
        ],
        "chickpea-egg-greek-salad": [
            "Boil the eggs for 9 minutes, then cool them in cold water, peel and quarter them.",
            "Rinse and drain the chickpeas.",
            "Chop the cucumber and tomato.",
            "Toss the chickpeas, vegetables and olives with the lemon dressing.",
            "Top with the eggs and crumbled feta, and serve with warm pita.",
        ],
        "salmon-greek-salad": [
            "Season the salmon and sear it skin-side down for 4 minutes, flip and cook 2–3 minutes more, until it flakes easily or reaches 145°F.",
            "Chop the romaine, cucumber and tomato.",
            "Toss the vegetables and olives with the lemon dressing.",
            "Top with the salmon and crumbled feta.",
        ],
        "tuna-white-bean-salad": [
            "Drain the tuna. Rinse and drain the white beans.",
            "Chop the cucumber and tomato.",
            "Toss the beans, vegetables and olives with the lemon dressing.",
            "Flake the tuna over the top and finish with crumbled feta.",
        ],

        // Stir fry
        "shrimp-stir-fry": [
            "Soak or boil the rice noodles following the packet, then drain.",
            "Cut the broccoli into small florets and slice the bell pepper. Mince the garlic.",
            "Stir-fry the shrimp in a hot oiled pan for 2–3 minutes, until pink and opaque. Move them to a plate.",
            "Stir-fry the broccoli and pepper for 3–4 minutes, adding the garlic for the last 30 seconds.",
            "Add the noodles, shrimp and ginger-soy sauce, and toss for a minute until hot.",
        ],
        "egg-fried-rice": [
            "Use cold, cooked rice: day-old rice fries best.",
            "Scramble the eggs in a hot oiled pan until just set, then move them to a plate.",
            "Stir-fry the peas and carrots and char siu bits for 2 minutes.",
            "Add the rice and stir-fry for 3–4 minutes, pressing it against the pan, until hot and slightly crisp.",
            "Stir in the eggs, soy sauce and sesame oil, and finish with sliced scallion.",
        ],
        "chicken-broccoli-stir-fry": [
            "Soak or boil the rice noodles following the packet, then drain.",
            "Slice the chicken thinly and cut the broccoli into small florets. Mince the garlic.",
            "Stir-fry the chicken in a hot oiled pan for 5–6 minutes, until cooked through (165°F). Move it to a plate.",
            "Stir-fry the broccoli for 3 minutes with a splash of water, adding the garlic for the last 30 seconds.",
            "Add the noodles, chicken, ginger-soy sauce and sesame oil, toss until hot, and finish with scallion.",
        ],
        "beef-and-broccoli": [
            "Cook the rice, or warm leftover rice.",
            "Slice the steak thinly across the grain. Cut the broccoli into florets and mince the garlic.",
            "Stir-fry the beef in a very hot oiled pan for 2–3 minutes, until browned and cooked to at least 145°F. Move it to a plate.",
            "Stir-fry the broccoli for 3 minutes with a splash of water, adding the garlic for the last 30 seconds.",
            "Return the beef, add the ginger-soy sauce, toss for a minute, and serve over the rice.",
        ],
        "tofu-vegetable-stir-fry": [
            "Cook the rice, or warm leftover rice. Press the tofu between towels for 10 minutes, then cube it.",
            "Fry the tofu in a little oil until golden on all sides, about 10 minutes. Move it to a plate.",
            "Stir-fry the sliced bell pepper and broccoli florets for 4 minutes.",
            "Return the tofu, add the ginger-soy sauce and sesame oil, and toss to coat.",
            "Serve over the rice.",
        ],

        // Steak night
        "beef-steak-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Season the steak and sear it in a very hot pan, 3–4 minutes per side for medium (145°F). Rest it for 5 minutes.",
            "Slice the onion and cook it in the same pan for 4 minutes. Warm the roasted peppers alongside.",
            "Slice the steak and the avocado.",
            "Top the rice with steak, onion, peppers and avocado, spoon over the chimichurri, and squeeze over the lime.",
        ],
        "chimichurri-chicken-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Season the chicken and grill or pan-sear it, 6–7 minutes per side, until it reaches 165°F. Rest it for 5 minutes.",
            "Slice the onion and cook it in the same pan for 4 minutes. Warm the roasted peppers alongside.",
            "Slice the chicken and the avocado.",
            "Top the rice with chicken, onion, peppers and avocado, spoon over the chimichurri, and squeeze over the lime.",
        ],
        "steak-and-potatoes": [
            "Cut the potatoes into chunks and boil them for 10 minutes, until just tender. Drain.",
            "Season the steak and sear it in a very hot pan, 4–5 minutes per side for medium (145°F). Rest it for 5 minutes.",
            "In the same pan, melt the butter with the crushed garlic and fry the potatoes until golden, about 6 minutes.",
            "Meanwhile, boil or steam the green beans for 4 minutes.",
            "Slice the steak and serve with the potatoes and green beans.",
        ],
        "pork-chop-dinner": [
            "Cut the potatoes into chunks and boil them for 10 minutes, until just tender. Drain.",
            "Season the pork chops and sear them, 4–5 minutes per side, until they reach 145°F. Rest them for 3 minutes.",
            "In the same pan, melt the butter with the crushed garlic and fry the potatoes until golden, about 6 minutes.",
            "Meanwhile, boil or steam the green beans for 4 minutes.",
            "Serve the chops with the potatoes and green beans, spooning over the garlic butter.",
        ],

        // Burgers
        "classic-cheeseburger": [
            "Shape the ground beef into a patty a little wider than the bun and season both sides.",
            "Cook it in a hot pan, 4 minutes per side, until it reaches 160°F.",
            "Lay the cheddar on top for the last minute and cover the pan to melt it.",
            "Toast the bun, and slice the tomato.",
            "Build the burger with lettuce, tomato, patty and ketchup.",
        ],
        "turkey-burger": [
            "Shape the ground turkey into a patty and season both sides.",
            "Cook it in a lightly oiled pan over medium heat, 5–6 minutes per side, until it reaches 165°F.",
            "Toast the bun, and slice the tomato.",
            "Build the burger with lettuce, tomato, patty and mustard.",
        ],
        "black-bean-burger": [
            "Rinse and drain the beans, pat them dry, and mash them in a bowl, leaving some texture.",
            "Mix in the egg, breadcrumbs, salt and pepper, and shape into a firm patty.",
            "Fry it in a little oil over medium heat, 4–5 minutes per side, until crisp and hot through.",
            "Toast the bun, and slice the tomato.",
            "Build the burger with lettuce, tomato, patty and salsa.",
        ],
        "grilled-chicken-burger": [
            "Pound the chicken breast to an even thickness and season it.",
            "Grill or pan-sear it, 5–6 minutes per side, until it reaches 165°F.",
            "Toast the bun, and slice the tomato.",
            "Spread the bun with mayo and build the burger with lettuce, tomato and chicken.",
        ],

        // Pasta
        "shrimp-scampi-pasta": [
            "Boil the pasta in salted water following the packet. Save a cup of the water before draining.",
            "Mince the garlic.",
            "Melt the butter in a pan and cook the shrimp for 2 minutes per side, until pink and opaque. Add the garlic for the last 30 seconds.",
            "Add the pasta, a splash of pasta water and a squeeze of lemon, and toss until glossy.",
            "Serve with the parmesan grated over.",
        ],
        "chicken-pesto-pasta": [
            "Boil the pasta in salted water following the packet. Save a cup of the water before draining.",
            "Season and sear the chicken, 6–7 minutes per side, until it reaches 165°F. Rest it, then slice it.",
            "Halve or chop the tomatoes.",
            "Toss the pasta with the pesto and a splash of pasta water until creamy.",
            "Top with chicken and tomatoes, and finish with the parmesan.",
        ],
        "spaghetti-bolognese": [
            "Finely dice the onion and soften it in a little oil for 5 minutes.",
            "Add the ground beef and brown it, breaking it up, until no pink remains (160°F).",
            "Pour in the marinara and simmer for 15 minutes.",
            "Meanwhile, boil the pasta in salted water following the packet and drain.",
            "Toss the pasta with the sauce and serve with the parmesan grated over.",
        ],
        "lentil-bolognese": [
            "Rinse the lentils and simmer them in water for 20–25 minutes, until tender. Drain.",
            "Finely dice the onion and carrot and soften them in a little oil for 6 minutes.",
            "Add the lentils and marinara and simmer for 10 minutes.",
            "Meanwhile, boil the pasta in salted water following the packet and drain.",
            "Toss the pasta with the sauce and serve with the parmesan grated over.",
        ],
        "tuna-white-bean-pasta": [
            "Boil the pasta in salted water following the packet. Save a cup of the water before draining.",
            "Mince the garlic and warm it gently in the olive oil for 1 minute.",
            "Add the rinsed white beans and drained tuna, and warm them through.",
            "Add the pasta and a splash of pasta water and toss until glossy.",
            "Finish with a squeeze of lemon and black pepper.",
        ],

        // Curry
        "butter-chicken": [
            "Cook the rice, or warm leftover rice. Cut the chicken into bite-size pieces.",
            "Melt the butter and cook the minced garlic and curry powder for 30 seconds.",
            "Add the chicken and cook for 5 minutes, turning, until browned.",
            "Pour in the crushed tomatoes and simmer for 10–12 minutes, until the chicken reaches 165°F.",
            "Stir in the cream, season with salt, and serve over the rice.",
        ],
        "thai-green-shrimp-curry": [
            "Cook the rice, or warm leftover rice.",
            "Fry the green curry paste in a little oil for 1 minute, until fragrant.",
            "Add the coconut milk and sliced bell pepper and simmer for 4 minutes.",
            "Add the shrimp and simmer for 3 minutes, until pink and opaque.",
            "Serve over the rice.",
        ],
        "chicken-vegetable-curry": [
            "Cook the rice, or warm leftover rice.",
            "Dice the onion and soften it in a little oil for 4 minutes, then stir in the curry powder for 30 seconds.",
            "Add the diced chicken and cook for 5 minutes, until browned.",
            "Pour in the coconut milk with a splash of water and simmer for 10 minutes, until the chicken reaches 165°F.",
            "Stir in the peas for the last 3 minutes, season, and serve over the rice.",
        ],
        "red-lentil-dal": [
            "Cook the rice, or warm leftover rice.",
            "Dice the onion and soften it in a little oil for 4 minutes with the minced garlic and curry powder.",
            "Add the rinsed lentils, diced tomato and about three times their volume of water.",
            "Simmer for 20 minutes, stirring, until thick and creamy.",
            "Stir in the coconut milk, season with salt, and serve over the rice.",
        ],
        "chickpea-curry": [
            "Cook the rice, or warm leftover rice.",
            "Dice the onion and soften it in a little oil for 5 minutes with the minced garlic and curry powder.",
            "Add the crushed tomatoes and the rinsed chickpeas with a splash of water.",
            "Simmer for 15 minutes, until thick.",
            "Season and serve over the rice with a spoonful of yogurt.",
        ],

        // Breakfast for dinner
        "steak-and-eggs": [
            "Dice the potatoes and fry them in half the butter over medium heat for 15 minutes, turning, until crisp.",
            "Season the steak and sear it in a very hot pan, 3–4 minutes per side for medium (145°F). Rest it for 5 minutes.",
            "Fry the eggs in the rest of the butter until the whites are set.",
            "Slice the steak and serve with the eggs and potatoes.",
        ],
        "shakshuka": [
            "Dice the onion and bell pepper and soften them in a little oil for 6 minutes.",
            "Add the crushed tomatoes with a pinch of cumin and paprika, and simmer for 8 minutes.",
            "Make wells in the sauce, crack in the eggs, cover, and cook for 6–8 minutes, until the whites are set.",
            "Crumble the feta over the top.",
            "Toast the bread and serve it alongside for dipping.",
        ],
        "breakfast-burrito": [
            "Rinse and drain the beans and warm them in a small pan.",
            "Scramble the eggs over medium-low heat until just set.",
            "Warm the tortilla in a dry pan for 30 seconds per side.",
            "Fill it with eggs, beans, cheese and salsa, then fold in the sides and roll it up.",
            "Toast the burrito seam-side down for a minute to seal it, then cut it in half.",
        ],
        "spinach-feta-omelette": [
            "Thaw the spinach and squeeze out as much water as you can.",
            "Beat the eggs with a pinch of salt.",
            "Pour them into a lightly oiled pan over medium-low heat and cook, pulling the edges in, until almost set.",
            "Scatter the spinach and crumbled feta over one half and fold the omelette over.",
            "Toast the bread and serve it alongside.",
        ],

        // Soup
        "chicken-tortilla-soup": [
            "Simmer the chicken thighs in the broth for 15–18 minutes, until they reach 165°F. Lift them out and shred them.",
            "Add the crushed tomatoes and rinsed black beans to the broth and simmer for 5 minutes.",
            "Meanwhile, cut the tortillas into strips and bake or dry-fry them until crisp.",
            "Return the chicken to the pot and season.",
            "Serve topped with tortilla strips, sliced avocado and a squeeze of lime.",
        ],
        "chicken-noodle-soup": [
            "Dice the onion and slice the carrot, and soften them in a little oil for 5 minutes.",
            "Add the broth and the whole chicken breast and simmer for 15 minutes, until the chicken reaches 165°F.",
            "Lift out the chicken and shred it.",
            "Add the pasta to the simmering broth and cook following the packet.",
            "Return the chicken, season, and serve.",
        ],
        "minestrone": [
            "Dice the carrot and zucchini and soften them in a little oil for 5 minutes.",
            "Add the diced tomato and the broth and bring it to a simmer.",
            "Add the pasta and cook following the packet.",
            "Stir in the rinsed white beans for the last 3 minutes.",
            "Season and serve with the parmesan grated over.",
        ],
        "black-bean-soup": [
            "Dice the onion and soften it in a little oil for 5 minutes.",
            "Add the rinsed black beans, diced tomato and broth, and simmer for 15 minutes.",
            "Blend half the soup, or mash it with a potato masher, and stir it back in to thicken.",
            "Season to taste.",
            "Serve topped with cheddar and a spoonful of sour cream.",
        ],

        // Grain bowls
        "veggie-power-bowl": [
            "Cook the quinoa following the packet, or warm leftover quinoa.",
            "Toss the vegetables and rinsed chickpeas with a little oil and salt, and roast at 425°F for 20–25 minutes.",
            "Toast the pumpkin seeds in a dry pan for 2 minutes.",
            "Fill each bowl with quinoa, then the roasted vegetables and chickpeas.",
            "Drizzle with the tahini dressing and scatter the seeds on top.",
        ],
        "chicken-quinoa-bowl": [
            "Cook the quinoa following the packet, or warm leftover quinoa.",
            "Roast the vegetables with a little oil and salt at 425°F for 20–25 minutes.",
            "Season the chicken and grill or pan-sear it, 6–7 minutes per side, until it reaches 165°F. Rest it, then slice it.",
            "Slice the avocado.",
            "Fill each bowl with quinoa, vegetables, chicken and avocado, and drizzle with the tahini dressing.",
        ],
        "salmon-grain-bowl": [
            "Cook the quinoa following the packet, or warm leftover quinoa.",
            "Season the salmon and roast it at 425°F for 10–12 minutes, until it flakes easily or reaches 145°F.",
            "Warm the edamame in boiling water for 2 minutes, then drain.",
            "Slice the cucumber.",
            "Fill each bowl with quinoa, salmon, cucumber and edamame, and drizzle with the tahini dressing.",
        ],
        "lentil-egg-grain-bowl": [
            "Rinse the lentils and simmer them for 20–25 minutes, until tender. Cook the quinoa alongside.",
            "Roast the vegetables with a little oil and salt at 425°F for 20–25 minutes.",
            "Boil the eggs for 6½ minutes for soft yolks, then cool them in cold water and peel.",
            "Fill each bowl with lentils, quinoa and vegetables, and top with the halved eggs.",
            "Drizzle with the tahini dressing.",
        ],
    ]
}
