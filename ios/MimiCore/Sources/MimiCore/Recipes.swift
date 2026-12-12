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
            "Grate the carrot. Toss the tofu with the sesame sauce, then top the rice with tofu, carrot and edamame.",
        ],
        "teriyaki-chicken-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Sear the chicken breast in a hot oiled pan, 6–7 minutes per side, until it reaches 165°F.",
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
            "Simmer the chicken breast in water for 15–18 minutes, until it reaches 165°F, then shred it with two forks.",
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
            "Simmer the chicken breast in the broth for 15–18 minutes, until it reaches 165°F. Lift it out and shred it.",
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

        // Added: two more per craving
        "spicy-tuna-poke": [
            "Use sushi-grade tuna, kept cold until you serve. Cook the rice and let it cool to warm.",
            "Cube the tuna and toss it with the mayo, soy sauce and a little sriracha if you like heat.",
            "Slice the cucumber, avocado and scallion.",
            "Fill each bowl with rice and top with the spicy tuna, cucumber and avocado.",
            "Finish with the scallion.",
        ],
        "egg-edamame-rice-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Warm the edamame in boiling water for 2 minutes and drain.",
            "Fry or soft-boil the egg (6½ minutes for a jammy yolk).",
            "Top the rice with the egg and edamame, drizzle with soy sauce.",
            "Finish with sliced scallion and sesame seeds.",
        ],
        "shrimp-tacos": [
            "Thinly shred the cabbage and toss it with the mayo, a squeeze of lime and a pinch of salt.",
            "Season the shrimp and sear them in a hot oiled pan for 1–2 minutes per side, until pink and opaque.",
            "Warm the tortillas in a dry pan for 30 seconds per side.",
            "Fill the tortillas with slaw and shrimp.",
            "Top with salsa and serve with lime.",
        ],
        "chicken-enchiladas": [
            "Heat the oven to 400°F. Simmer the chicken in water for 15 minutes, until it reaches 165°F, then shred it.",
            "Mix the chicken with the diced onion and a third of the enchilada sauce.",
            "Fill and roll the tortillas, and lay them seam-side down in a baking dish.",
            "Pour over the rest of the sauce and scatter the cheese on top.",
            "Bake for 15–20 minutes, until bubbling.",
        ],
        "white-chicken-chili": [
            "Dice the onion and soften it in a little oil for 4 minutes with the chili spice blend.",
            "Add the chicken breast and broth and simmer for 15–18 minutes, until the chicken reaches 165°F.",
            "Lift out the chicken, shred it and return it to the pot.",
            "Stir in the rinsed white beans and simmer 10 minutes more, mashing a few to thicken.",
            "Serve topped with cheddar and a spoonful of sour cream.",
        ],
        "chickpea-tomato-stew": [
            "Dice the onion and carrot and soften them in a little oil for 6 minutes.",
            "Stir in the warm spice blend for 30 seconds.",
            "Add the rinsed chickpeas and diced tomato with a splash of water.",
            "Simmer for 20 minutes, until thick.",
            "Season to taste.",
        ],
        "shrimp-greek-salad": [
            "Season the shrimp and sear them with a little garlic for 1–2 minutes per side, until pink and opaque.",
            "Chop the romaine, cucumber and tomato.",
            "Toss the vegetables and olives with the lemon dressing.",
            "Top with the shrimp and crumbled feta.",
        ],
        "lentil-greek-salad": [
            "Rinse the lentils and simmer them for 20–25 minutes, until tender. Drain and cool.",
            "Chop the cucumber and tomato.",
            "Toss the lentils, vegetables and olives with the lemon dressing.",
            "Crumble the feta over the top.",
        ],
        "kung-pao-chicken": [
            "Cook the rice, or warm leftover rice.",
            "Cut the chicken into bite-size pieces and stir-fry in a hot oiled pan for 5–6 minutes, until it reaches 165°F.",
            "Add the diced bell pepper and minced garlic and stir-fry for 2 minutes.",
            "Add the ginger-soy sauce and peanuts and toss until glossy.",
            "Serve over the rice.",
        ],
        "vegetable-lo-mein": [
            "Soak or boil the rice noodles following the packet, then drain.",
            "Stir-fry the sliced mushrooms, pepper and carrot in a hot oiled pan for 4 minutes.",
            "Push them aside and scramble the egg in the pan until just set.",
            "Add the noodles and ginger-soy sauce and toss until hot.",
        ],
        "salmon-and-potatoes": [
            "Cut the potatoes into chunks and boil them for 10 minutes, until just tender. Drain.",
            "Season the salmon and sear it skin-side down for 4 minutes, flip and cook 2–3 minutes more, until it reaches 145°F.",
            "In the same pan, melt the butter with the crushed garlic and fry the potatoes until golden.",
            "Meanwhile, boil or steam the green beans for 4 minutes.",
            "Serve the salmon with the potatoes and green beans.",
        ],
        "chicken-thigh-potatoes": [
            "Heat the oven to 425°F. Cut the potatoes into chunks and toss them with half the butter, the garlic and salt.",
            "Season the chicken thighs and sear them skin-side down until crisp, about 6 minutes.",
            "Put the chicken on the potatoes and roast for 20–25 minutes, until the chicken reaches 165°F.",
            "Meanwhile, boil or steam the green beans for 4 minutes and toss them with the rest of the butter.",
            "Serve the chicken with the potatoes and green beans.",
        ],
        "salmon-burger": [
            "Finely chop the salmon and mix it with the egg, breadcrumbs, salt and pepper. Shape a patty and chill 10 minutes.",
            "Cook it in a lightly oiled pan over medium heat, 4 minutes per side, until it reaches 145°F.",
            "Toast the bun, and slice the tomato.",
            "Build the burger with lettuce, tomato, the patty and tzatziki.",
        ],
        "chickpea-burger": [
            "Rinse and drain the chickpeas, pat them dry, and mash them, leaving some texture.",
            "Mix in the egg, breadcrumbs, salt and pepper, and shape a firm patty.",
            "Fry it in a little oil over medium heat, 4–5 minutes per side, until crisp and hot through.",
            "Toast the bun, and slice the tomato.",
            "Build the burger with lettuce, tomato, the patty and tzatziki.",
        ],
        "turkey-meatball-spaghetti": [
            "Mix the turkey with the breadcrumbs, salt and pepper and roll into small meatballs.",
            "Brown them in a little oil, then add the marinara and simmer 12 minutes, until they reach 165°F.",
            "Meanwhile, boil the pasta in salted water following the packet and drain.",
            "Toss the pasta with the sauce and meatballs.",
            "Serve with the parmesan grated over.",
        ],
        "broccoli-white-bean-pasta": [
            "Boil the pasta in salted water following the packet. Add the broccoli florets for the last 3 minutes. Save a cup of the water.",
            "Warm the minced garlic in the olive oil for 1 minute.",
            "Add the rinsed white beans and warm them through.",
            "Add the drained pasta and broccoli with a splash of pasta water and toss until glossy.",
            "Serve with the parmesan grated over.",
        ],
        "beef-massaman-curry": [
            "Cook the rice, or warm leftover rice. Cube the potatoes and slice the steak thinly.",
            "Fry the curry powder in a little oil for 30 seconds, then add the coconut milk and potatoes.",
            "Simmer for 15 minutes, until the potatoes are tender.",
            "Add the beef and simmer 3–4 minutes, until cooked to at least 145°F.",
            "Serve over the rice with the peanuts scattered on top.",
        ],
        "tofu-tikka-masala": [
            "Cook the rice, or warm leftover rice. Press the tofu for 10 minutes, then cube it.",
            "Fry the tofu in a little oil until golden on all sides, about 10 minutes. Set aside.",
            "Soften the diced onion with the curry powder for 4 minutes, then add the crushed tomatoes and coconut milk.",
            "Simmer for 10 minutes, then stir in the yogurt off the heat and return the tofu.",
            "Serve over the rice.",
        ],
        "huevos-rancheros": [
            "Rinse and drain the beans and warm them with a pinch of salt, lightly mashing some.",
            "Warm the tortillas in a dry pan for 30 seconds per side.",
            "Fry the eggs until the whites are set.",
            "Top each tortilla with beans, an egg, salsa and cheese.",
        ],
        "salmon-egg-breakfast-bowl": [
            "Dice the potatoes and fry them in the butter for 15 minutes, turning, until crisp.",
            "Season the salmon and sear it for 3–4 minutes per side, until it flakes easily or reaches 145°F.",
            "Wilt the thawed spinach in the pan for a minute.",
            "Poach or fry the egg.",
            "Pile potatoes and spinach in a bowl, flake the salmon over, top with the egg and a squeeze of lemon.",
        ],
        "thai-coconut-chicken-soup": [
            "Fry the curry powder in a little oil for 30 seconds.",
            "Add the broth, coconut milk and sliced mushrooms and bring to a simmer.",
            "Slice the chicken thinly, add it and simmer 6–8 minutes, until it reaches 165°F.",
            "Season and finish with a squeeze of lime.",
        ],
        "green-lentil-soup": [
            "Dice the onion and carrot and soften them in a little oil for 6 minutes.",
            "Add the rinsed lentils, diced tomato and broth.",
            "Simmer for 30 minutes, until the lentils are tender.",
            "Blend a little of the soup and stir it back in to thicken. Season to taste.",
        ],
        "chicken-shawarma-bowl": [
            "Cook the rice, or warm leftover rice.",
            "Rub the chicken breast with the warm spice blend, oil and salt.",
            "Sear or grill it for 6–7 minutes per side, until it reaches 165°F. Rest, then slice.",
            "Chop the cucumber and tomato.",
            "Top the rice with chicken, cucumber and tomato, and spoon over the tzatziki.",
        ],
        "falafel-grain-bowl": [
            "Heat the oven to 425°F. Toss the drained chickpeas with the warm spice blend, oil and salt.",
            "Roast them for 20–25 minutes, until crisp.",
            "Cook the quinoa following the packet, or warm leftover quinoa.",
            "Chop the cucumber and tomato.",
            "Fill each bowl with quinoa, chickpeas and vegetables, and drizzle with the tahini dressing.",
        ],
        "steak-grain-bowl": [
            "Cook the quinoa, and roast the vegetables at 425°F for 20–25 minutes.",
            "Season the steak and sear it in a very hot pan, 3–4 minutes per side for medium (145°F). Rest 5 minutes.",
            "Slice the steak and the avocado.",
            "Fill each bowl with quinoa, vegetables, steak and avocado.",
            "Spoon over the chimichurri.",
        ],
    ]
}

/// Something in a step worth seeing at a glance: how long, or how hot.
public enum StepCue: Hashable, Sendable {
    /// e.g. "2–3 min", "30 sec", "1 hr".
    case time(String)
    /// e.g. "145°F".
    case temperature(String)

    public var text: String {
        switch self {
        case .time(let t), .temperature(let t): return t
        }
    }
}

/// The times and temperatures a step mentions, in order, without repeats.
public func stepCues(_ step: String) -> [StepCue] {
    let words = ["a": "1", "an": "1", "one": "1", "two": "2", "three": "3", "four": "4", "five": "5", "a few": "2–3"]
    let pattern = #"(?i)\b(\d+(?:\s*[–-]\s*\d+)?|a few|an|a|one|two|three|four|five)\s+(minutes?|mins?|seconds?|secs?|hours?|hrs?)\b|(\d{2,3})\s?°\s?F"#
    guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
    var cues: [StepCue] = []
    let ns = step as NSString
    for match in regex.matches(in: step, range: NSRange(location: 0, length: ns.length)) {
        let cue: StepCue
        if match.range(at: 3).location != NSNotFound {
            cue = .temperature("\(ns.substring(with: match.range(at: 3)))°F")
        } else {
            let rawAmount = ns.substring(with: match.range(at: 1)).lowercased()
            let amount = words[rawAmount] ?? rawAmount
                .replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: "-", with: "–")
            let unit = ns.substring(with: match.range(at: 2)).lowercased()
            let short = unit.hasPrefix("s") ? "sec" : unit.hasPrefix("h") ? "hr" : "min"
            cue = .time("\(amount) \(short)")
        }
        if !cues.contains(cue) { cues.append(cue) }
    }
    return cues
}

/// Other words a step uses for an ingredient: a recipe says "beef" for sirloin steak.
private let stepSynonyms: [String: [String]] = [
    "steak": ["beef"], "sirloin": ["beef"], "ground beef": ["beef", "patty", "patties"],
    "chicken breast": ["chicken"], "chicken thigh": ["chicken"], "chicken": ["chicken"],
    "salmon fillet": ["salmon", "fish"], "salmon": ["salmon", "fish"],
    "ahi tuna": ["tuna", "fish"], "canned tuna": ["tuna"],
    "shrimp": ["shrimp"], "pork chop": ["pork", "chop"], "ground turkey": ["turkey", "meatballs"],
    "firm tofu": ["tofu"], "egg": ["egg", "yolk"], "eggs": ["egg", "yolk"],
    "dried pasta": ["pasta", "spaghetti", "noodles"], "rice noodles": ["noodles"],
    "corn tortilla": ["tortilla"], "flour tortilla": ["tortilla"], "burger bun": ["bun"],
    "lime wedge": ["lime"], "lemon wedge": ["lemon"], "bell pepper": ["pepper"],
    "diced tomato": ["tomato"], "crushed tomatoes": ["tomato"], "cherry tomatoes": ["tomato"],
    "green lentils": ["lentil"], "red lentils": ["lentil"], "black beans": ["beans"],
    "white beans": ["beans"], "shredded cheese": ["cheese"], "cooked rice": ["rice"],
]

/// Words worth bolding in a meal's steps: each ingredient's name, its main noun ("Sirloin
/// steak" gives "steak") and what recipes call it ("beef"). Longest first, so "ground beef"
/// wins over "beef".
public func stepHighlightTerms(_ meal: Meal) -> [String] {
    let generic: Set<String> = ["sauce", "mix", "blend", "oil", "broth", "wedge", "slice", "dressing", "seeds", "paste", "bits", "glaze", "cloves"]
    var terms: Set<String> = []
    for ingredient in meal.ingredients {
        let name = ingredient.name.lowercased()
        terms.insert(name)
        let words = name.split(separator: " ").map(String.init)
        if let last = words.last, last.count > 3, !generic.contains(last) { terms.insert(last) }
        for key in [name] + words { terms.formUnion(stepSynonyms[key] ?? []) }
    }
    return terms.sorted { $0.count != $1.count ? $0.count > $1.count : $0 < $1 }
}

/// Where those terms appear in a step, as whole words (plurals included, never inside "price").
public func stepHighlightRanges(_ step: String, terms: [String]) -> [Range<String.Index>] {
    guard !terms.isEmpty else { return [] }
    let alternation = terms
        .map { NSRegularExpression.escapedPattern(for: $0) }
        .joined(separator: "|")
    guard let regex = try? NSRegularExpression(pattern: "(?i)\\b(?:\(alternation))(?:e?s)?\\b") else { return [] }
    let ns = step as NSString
    return regex.matches(in: step, range: NSRange(location: 0, length: ns.length)).compactMap { Range($0.range, in: step) }
}

extension StepCue {
    /// How long a timer for this cue runs, in seconds. A range uses its longer end: easier to
    /// stop early than to undercook. Temperatures have no timer.
    public var seconds: Int? {
        guard case .time(let text) = self else { return nil }
        let parts = text.split(separator: " ")
        guard parts.count == 2 else { return nil }
        let amount = parts[0].split(separator: "–").compactMap { Int($0) }.max()
        guard let amount else { return nil }
        switch parts[1] {
        case "sec": return amount
        case "hr": return amount * 3600
        default: return amount * 60
        }
    }
}

/// The ingredients a step talks about, in the meal's order, so cook mode can show
/// "you'll need" for just that step.
public func ingredientsMentioned(in step: String, meal: Meal) -> [Ingredient] {
    meal.ingredients.filter { ingredient in
        let single = Meal(
            id: meal.id, name: meal.name, description: "", photo: meal.photo, tags: [],
            timeMinutes: 0, proteinG: 0, kcal: 0, ingredients: [ingredient], note: ""
        )
        return !stepHighlightRanges(step, terms: stepHighlightTerms(single)).isEmpty
    }
}
