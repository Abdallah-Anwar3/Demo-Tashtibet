import { describe, expect, it } from "vitest";
import { cn, distanceM, mapsLink } from "./utils";

/** Smoke tests للدوال البحتة (منطق بحت — بلا شبكة أو متصفح). */

describe("distanceM (Haversine)", () => {
  it("returns 0 for the same point", () => {
    expect(distanceM(30, 31, 30, 31)).toBe(0);
  });

  it("Cairo to Alexandria is roughly 180 km", () => {
    const m = distanceM(30.0444, 31.2357, 31.2001, 29.9187);
    expect(m).toBeGreaterThan(170_000);
    expect(m).toBeLessThan(190_000);
  });
});

describe("mapsLink", () => {
  it("builds a Google Maps directions link when both coordinates exist", () => {
    expect(mapsLink(30.0, 31.0)).toBe(
      "https://www.google.com/maps/dir/?api=1&destination=30,31",
    );
  });

  it("returns undefined when a coordinate is missing", () => {
    expect(mapsLink()).toBeUndefined();
    expect(mapsLink(null, 31)).toBeUndefined();
    expect(mapsLink(30, null)).toBeUndefined();
  });
});

describe("cn", () => {
  it("merges classes and lets the later Tailwind class win", () => {
    expect(cn("px-2", "px-4")).toBe("px-4");
    expect(cn("a", false && "b")).toBe("a");
  });
});
