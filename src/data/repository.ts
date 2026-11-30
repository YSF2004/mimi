import type { Goal, Meal } from "./types";
import { meals, featuredMealId } from "./fixtures";
import { rankSwaps } from "../lib/rankSwaps";

/**
 * A source of meal and price data. `LocalMealRepository` below serves the
 * bundled fixtures; a later repository (e.g. backed by a pricing API) can
 * implement this same interface without any screen code changing.
 */
export interface MealRepository {
  getAll(): Promise<Meal[]>;
  getById(id: string): Promise<Meal | null>;
  getFeatured(): Promise<Meal | null>;
  getBestSwap(meal: Meal, goal?: Goal): Promise<Meal | null>;
}

const SIMULATED_LATENCY_MS = 220;

function delay<T>(value: T): Promise<T> {
  return new Promise((resolve) => setTimeout(() => resolve(value), SIMULATED_LATENCY_MS));
}

export class LocalMealRepository implements MealRepository {
  async getAll(): Promise<Meal[]> {
    return delay(meals);
  }

  async getById(id: string): Promise<Meal | null> {
    return delay(meals.find((meal) => meal.id === id) ?? null);
  }

  async getFeatured(): Promise<Meal | null> {
    return delay(meals.find((meal) => meal.id === featuredMealId) ?? null);
  }

  async getBestSwap(meal: Meal, goal: Goal = "protein"): Promise<Meal | null> {
    const candidates = meals.filter((candidate) => candidate.id !== meal.id);
    return delay(rankSwaps(meal, candidates, goal));
  }
}

export const mealRepository: MealRepository = new LocalMealRepository();
