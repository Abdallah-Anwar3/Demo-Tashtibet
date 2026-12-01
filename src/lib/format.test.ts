import { describe, expect, it } from "vitest";
import { durationHM, fmtDate, fmtTime, money, num } from "./format";

/** Smoke tests لدوال التنسيق البحتة (منطق بحت — بلا شبكة أو متصفح). */

describe("money / num", () => {
  it("formats with Latin digits and the EGP suffix", () => {
    expect(money(1000)).toBe("1,000 ج");
    expect(money(1234.5)).toBe("1,234.5 ج");
    expect(num(1234.5)).toBe("1,234.5");
  });

  it("treats null/undefined as zero", () => {
    expect(money(null)).toBe("0 ج");
    expect(money(undefined)).toBe("0 ج");
    expect(num(null)).toBe("0");
  });
});

describe("fmtDate / fmtTime", () => {
  it("formats a fixed noon date in Arabic", () => {
    expect(fmtDate("2026-01-15T12:00:00")).toBe("15 يناير 2026");
    expect(fmtTime("2026-01-15T09:30:00")).toBe("09:30 ص");
  });
});

describe("durationHM", () => {
  it("renders hours and minutes", () => {
    expect(durationHM("2026-01-01T10:00:00", "2026-01-01T12:30:00")).toBe(
      "2 س 30 د",
    );
  });

  it("clamps a negative duration to zero", () => {
    expect(durationHM("2026-01-01T12:00:00", "2026-01-01T10:00:00")).toBe(
      "0 س 00 د",
    );
  });
});
