import { describe, expect, it } from "vitest";
import { PLAN_FEATURES } from "./features";

/** Smoke tests لقواعد مصفوفة ميزات الباقات (منطق بحت — بلا شبكة أو متصفح). */

describe("PLAN_FEATURES", () => {
  it("basic is deliberately sparse: no finance, no client portal, no quotes", () => {
    expect(PLAN_FEATURES.basic.finance).toBe(false);
    expect(PLAN_FEATURES.basic.clientPortal).toBe(false);
    expect(PLAN_FEATURES.basic.quotes).toBe(false);
    expect(PLAN_FEATURES.basic.performance).toBe(false);
  });

  it("pro unlocks finance and the client portal, but not boq or performance", () => {
    expect(PLAN_FEATURES.pro.finance).toBe(true);
    expect(PLAN_FEATURES.pro.clientPortal).toBe(true);
    expect(PLAN_FEATURES.pro.quotes).toBe(true);
    expect(PLAN_FEATURES.pro.boq).toBe(false);
    expect(PLAN_FEATURES.pro.performance).toBe(false);
  });

  it("full unlocks everything", () => {
    for (const key of Object.keys(PLAN_FEATURES.full) as Array<
      keyof typeof PLAN_FEATURES.full
    >) {
      expect(PLAN_FEATURES.full[key]).toBe(true);
    }
  });

  it("every plan defines the same feature keys", () => {
    const keys = Object.keys(PLAN_FEATURES.full).sort();
    expect(Object.keys(PLAN_FEATURES.basic).sort()).toEqual(keys);
    expect(Object.keys(PLAN_FEATURES.pro).sort()).toEqual(keys);
  });
});
