"""Tests for the contrast / hue rules in scripts/dominance-engine.py.

Run:  python3 -m unittest discover -s quickshell/tests -v

Pure functions only: no ImageMagick, no wallpaper, no files. Palettes are
fed straight to derive_scheme(), then checked on the same 8-bit hex values
the UI receives (rounding to hex can push a ratio just under its target).
"""
import colorsys
import importlib.util
import random
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location(
    "dominance_engine", HERE.parent / "scripts" / "dominance-engine.py")
E = importlib.util.module_from_spec(spec)
spec.loader.exec_module(E)

BLACK, WHITE = (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)

# The engine meets its targets on exact floats; rounding each token to 8-bit
# hex can shave a few thousandths off a ratio (4.4996 vs 4.5). Anything
# further off than this is a real miss.
HEX_ROUNDING = 0.02

TEXT_PAIRS = (
    ("on_surface", "surface"),
    ("on_surface_variant", "surface"),
    ("on_primary", "primary"),
    ("on_primary_container", "primary_container"),
    ("on_error", "error"),
    ("on_error_container", "error_container"),
    ("inverse_on_surface", "inverse_surface"),
)
ACCENTS = ("primary", "secondary", "tertiary")


def hexed(block):
    """What the UI sees: every token rounded to #rrggbb and back."""
    return {k: E.hex_to_rgb(E.rgb_to_hex(v)) for k, v in block.items()}


def scheme(palette):
    dark, light, fallback = E.derive_scheme(palette)
    return hexed(dark), hexed(light), fallback


def hsl(h, s, l):
    return colorsys.hls_to_rgb(h, l, s)


def random_palette(rng):
    return [tuple(rng.random() for _ in range(3)) for _ in range(8)]


# Hand-picked palettes that exercise the corners of the rules.
EDGE_PALETTES = {
    "grayscale": [(v, v, v) for v in (0.5, 0.3, 0.7, 0.2, 0.8, 0.4, 0.6, 0.1)],
    "all black": [BLACK] * 8,
    "all white": [WHITE] * 8,
    "saturated, d8 neutral": [hsl(i / 8, 1.0, 0.5) for i in range(7)] + [(0.5, 0.5, 0.5)],
    "pastel": [hsl(i / 8, 0.5, 0.9) for i in range(8)],
    "very dark colourful": [hsl(i / 8, 0.9, 0.08) for i in range(8)],
    "very bright colourful": [hsl(i / 8, 0.9, 0.92) for i in range(8)],
    "one hue": [hsl(0.6, 0.8, 0.2 + i * 0.08) for i in range(8)],
    "red wallpaper": [hsl(0.0, 0.8, 0.1 + i * 0.1) for i in range(8)],
}


class ColorMath(unittest.TestCase):
    def test_contrast_black_white_is_21(self):
        self.assertAlmostEqual(E.contrast_ratio(BLACK, WHITE), 21.0, places=6)

    def test_contrast_same_colour_is_1(self):
        self.assertAlmostEqual(E.contrast_ratio((0.3, 0.6, 0.2), (0.3, 0.6, 0.2)), 1.0)

    def test_contrast_is_symmetric(self):
        a, b = (0.9, 0.2, 0.1), (0.1, 0.2, 0.7)
        self.assertEqual(E.contrast_ratio(a, b), E.contrast_ratio(b, a))

    def test_known_wcag_value(self):
        # #767676 on white is the textbook 4.54:1 AA pass.
        self.assertAlmostEqual(
            E.contrast_ratio(E.hex_to_rgb("#767676"), WHITE), 4.54, places=2)

    def test_luminance_bounds(self):
        self.assertEqual(E.relative_luminance(BLACK), 0.0)
        self.assertAlmostEqual(E.relative_luminance(WHITE), 1.0, places=9)

    def test_hex_round_trip(self):
        for h in ("#000000", "#ffffff", "#76c6bc", "#2f261a"):
            self.assertEqual(E.rgb_to_hex(E.hex_to_rgb(h)), h)

    def test_rgb_to_hex_clamps(self):
        self.assertEqual(E.rgb_to_hex((1.2, -0.3, 0.5)), "#ff0080")

    def test_hue_delta_wraps_around(self):
        self.assertAlmostEqual(E.hue_delta_deg(0.99, 0.01), 7.2, places=6)
        self.assertAlmostEqual(E.hue_delta_deg(0.0, 0.5), 180.0, places=6)
        self.assertEqual(E.hue_delta_deg(0.3, 0.3), 0.0)


class EnsureContrast(unittest.TestCase):
    def test_already_passing_is_returned_unchanged(self):
        fg = (0.95, 0.95, 0.95)
        self.assertEqual(E.ensure_contrast(fg, (0.05, 0.05, 0.05), 4.5), fg)

    def test_lightens_on_dark_surface(self):
        bg = (0.05, 0.05, 0.08)
        out = E.ensure_contrast((0.2, 0.25, 0.4), bg, 4.5)
        self.assertGreaterEqual(E.contrast_ratio(out, bg), 4.5)
        self.assertGreater(E.relative_luminance(out), E.relative_luminance((0.2, 0.25, 0.4)))

    def test_darkens_on_light_surface(self):
        bg = (0.95, 0.95, 0.9)
        out = E.ensure_contrast((0.8, 0.7, 0.5), bg, 4.5)
        self.assertGreaterEqual(E.contrast_ratio(out, bg), 4.5)

    def test_holds_hue_and_saturation(self):
        fg = E.hls_to_rgb(0.55, 0.3, 0.7)
        out = E.ensure_contrast(fg, (0.04, 0.04, 0.06), 4.5)
        h0, _, s0 = E.rgb_to_hls(fg)
        h1, _, s1 = E.rgb_to_hls(out)
        self.assertLess(E.hue_delta_deg(h0, h1), 1.0)
        self.assertAlmostEqual(s0, s1, places=2)

    def test_unreachable_target_stops_at_the_boundary(self):
        # Nothing reaches 21:1 against mid grey; must terminate, not loop.
        out = E.ensure_contrast((0.5, 0.5, 0.5), (0.5, 0.5, 0.5), 21.0)
        self.assertIn(E.rgb_to_hex(out), ("#ffffff", "#000000"))


class TextOn(unittest.TestCase):
    def test_passes_on_every_surface_lightness(self):
        for i in range(0, 101):
            bg = (i / 100.0,) * 3
            for variant in (False, True):
                out = E.text_on(bg, variant=variant)
                self.assertGreaterEqual(
                    E.contrast_ratio(out, bg), 4.5 - 1e-9, f"bg L={i/100} variant={variant}")

    def test_variant_is_dimmer_than_primary_text(self):
        bg = E.hex_to_rgb("#1a1410")
        main, var = E.text_on(bg), E.text_on(bg, variant=True)
        self.assertLessEqual(E.contrast_ratio(var, bg), E.contrast_ratio(main, bg))


class ReadableAccent(unittest.TestCase):
    def test_accent_contrast_and_text_pair_both_hold(self):
        rng = random.Random(7)
        for _ in range(200):
            acc = tuple(rng.random() for _ in range(3))
            for mood, surface in (("dark", (0.05, 0.04, 0.03)), ("light", (0.95, 0.94, 0.92))):
                out = E.readable_accent(acc, surface, mood)
                self.assertGreaterEqual(E.contrast_ratio(out, surface), 3.0 - 1e-9)
                self.assertGreaterEqual(
                    E.contrast_ratio(E.text_on(out), out), 4.5 - 1e-9,
                    f"{mood} accent {E.rgb_to_hex(acc)} -> {E.rgb_to_hex(out)}")


class SchemeInvariants(unittest.TestCase):
    """The rules the UI relies on, on every palette we can throw at it."""

    def palettes(self):
        yield from EDGE_PALETTES.items()
        rng = random.Random(20260101)
        for i in range(300):
            yield f"random#{i}", random_palette(rng)

    def check_all(self, check):
        failures = []
        for name, pal in self.palettes():
            problems = check(*scheme(pal))
            if problems:
                failures.append(f"{name}: {'; '.join(problems)}")
        self.assertFalse(failures, f"{len(failures)} palettes failed:\n" + "\n".join(failures[:15]))

    def test_exact_schema(self):
        def check(dark, light, _):
            return [f"{m} keys differ" for m, b in (("dark", dark), ("light", light))
                    if sorted(b) != sorted(E.SCHEMA_KEYS)]
        self.check_all(check)

    def test_text_contrast_at_least_4_5(self):
        def check(dark, light, _):
            out = []
            for mood, b in (("dark", dark), ("light", light)):
                for tok, bg in TEXT_PAIRS:
                    r = E.contrast_ratio(b[tok], b[bg])
                    if r < E.TEXT_CONTRAST - HEX_ROUNDING:
                        out.append(f"{mood}.{tok}/{bg}={r:.2f}")
            return out
        self.check_all(check)

    def test_accent_contrast_at_least_3_on_surface(self):
        def check(dark, light, _):
            out = []
            for mood, b in (("dark", dark), ("light", light)):
                for tok in ACCENTS:
                    r = E.contrast_ratio(b[tok], b["surface"])
                    if r < E.ACCENT_CONTRAST - HEX_ROUNDING:
                        out.append(f"{mood}.{tok}={r:.2f}")
            return out
        self.check_all(check)

    def test_dark_is_darker_than_light(self):
        def check(dark, light, _):
            return [] if E.relative_luminance(dark["surface"]) < E.relative_luminance(light["surface"]) \
                else ["dark surface is not darker than light surface"]
        self.check_all(check)

    def test_grayscale_wallpaper_gets_no_chroma(self):
        for name in ("grayscale", "all black", "all white"):
            dark, light, fb = scheme(EDGE_PALETTES[name])
            self.assertFalse(fb, name)
            worst = max(E.rgb_to_hls(v)[2] for b in (dark, light) for v in b.values())
            self.assertLess(worst, 0.02, f"{name}: saturation {worst:.3f}")

    def test_error_fallback_only_when_colourful_and_d8_neutral(self):
        _, _, fb = scheme(EDGE_PALETTES["saturated, d8 neutral"])
        self.assertTrue(fb)
        for name in ("grayscale", "pastel", "red wallpaper"):
            self.assertFalse(scheme(EDGE_PALETTES[name])[2], name)

    def test_error_fallback_values_are_the_fixed_reds(self):
        dark, light, _ = scheme(EDGE_PALETTES["saturated, d8 neutral"])
        self.assertEqual(E.rgb_to_hex(dark["error"]), E.ERROR_FALLBACK_DARK["error"])
        self.assertEqual(E.rgb_to_hex(light["error"]), E.ERROR_FALLBACK_LIGHT["error"])

    def test_accent_hue_follows_the_source_colour(self):
        # Saturated sources only: hue of a near-grey is not defined.
        rng = random.Random(3)
        bad = []
        for i in range(200):
            pal = [hsl(rng.random(), rng.uniform(0.5, 1.0), rng.uniform(0.3, 0.7)) for _ in range(8)]
            dark, light, _ = scheme(pal)
            for tok, src in zip(ACCENTS, (pal[1], pal[2], pal[3])):
                for mood, b in (("dark", dark), ("light", light)):
                    d = E.hue_delta_deg(E.rgb_to_hls(b[tok])[0], E.rgb_to_hls(src)[0])
                    if d >= 4.0:   # 8-bit rounding allows a little more than the engine's 2 deg
                        bad.append(f"#{i} {mood}.{tok} drift {d:.1f} deg")
        self.assertFalse(bad, "\n".join(bad[:10]))

    def _verify_failures(self):
        """{palette name: [failed check names]} from the engine's own gate."""
        import contextlib, io
        ref, out = list(E.SCHEMA_KEYS), {}
        for name, pal in self.palettes():
            dark, light, fb = E.derive_scheme(pal)
            buf = io.StringIO()
            with contextlib.redirect_stderr(buf):
                E.verify(pal, dark, light, ref, fb)
            bad = [ln.split()[1] for ln in buf.getvalue().splitlines() if ln.startswith("[FAIL]")]
            if bad:
                out[name] = bad
        return out

    def test_engine_self_check_passes_except_dark_vs_light(self):
        """verify() is the engine's own acceptance gate. main() exits 1 when it
        fails, yet after-wall.sh swallows that and applies the palette anyway,
        so a regression here would ship silently."""
        failed = {n: [c for c in checks if c != "G-dark-vs-light"]
                  for n, checks in self._verify_failures().items()}
        failed = {n: c for n, c in failed.items() if c}
        self.assertFalse(failed, f"{len(failed)} palettes fail verify(): {dict(list(failed.items())[:8])}")

    @unittest.expectedFailure
    def test_engine_self_check_dark_vs_light(self):
        """KNOWN ISSUE (docs/NOT-DONE.md): on bright saturated hues the dark-mode
        container is still bright, so on_*_container is the same near-black in
        both moods and check G fails (~1 in 5 palettes). Remove expectedFailure
        once container lightness is chosen by luminance, not HLS lightness."""
        self.assertFalse([n for n, c in self._verify_failures().items() if "G-dark-vs-light" in c])

if __name__ == "__main__":
    unittest.main()
