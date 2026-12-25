import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT = (
    Path(__file__).resolve().parents[1]
    / "skills" / "financial-planning" / "scripts" / "unit_economics.py"
)

BASE = {
    "price": 100,
    "variable_per_unit": {"materials": 30, "delivery": 10},
    "percent_of_price": {"tax": 6, "card fee": 4},
    "fixed_monthly": {"rent": 1000},
    "startup": {"tools": 500},
    "monthly_units": [10, 20, 40],
}


class UnitEconomicsTests(unittest.TestCase):
    def run_script(self, spec: dict) -> tuple[int, dict, str]:
        return self.run_text(json.dumps(spec))

    def run_text(self, text: str) -> tuple[int, dict, str]:
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "numbers.json"
            path.write_text(text, encoding="utf-8")
            done = subprocess.run(
                [sys.executable, str(SCRIPT), str(path)], capture_output=True, text=True
            )
        return done.returncode, json.loads(done.stdout or "{}"), done.stderr

    def test_percentages_come_out_of_the_price(self) -> None:
        _, result, _ = self.run_script(BASE)
        base = result["base"]
        self.assertEqual(base["contribution_per_unit"], 50)
        self.assertEqual(base["break_even_units_per_month"], 20)
        self.assertEqual(base["monthly_result"], [-500, 0, 1000])
        self.assertEqual(base["price_floor"], 44.44)

    def test_cash_needed_is_startup_plus_the_deepest_hole(self) -> None:
        _, result, _ = self.run_script(BASE)
        self.assertEqual(result["base"]["cash_needed"], 1000)

    def test_lower_price_also_lowers_percentage_costs(self) -> None:
        _, result, _ = self.run_script(BASE)
        self.assertEqual(result["scenarios"]["price -10%"]["contribution_per_unit"], 41)

    def test_unit_that_loses_money_never_breaks_even(self) -> None:
        _, result, _ = self.run_script({**BASE, "price": 40})
        self.assertIsNone(result["base"]["break_even_units_per_month"])
        self.assertIn("loses_money_per_unit", result["base"]["flags"])

    def test_capacity_and_capital_are_checked(self) -> None:
        _, result, _ = self.run_script(
            {**BASE, "capacity_per_month": 15, "capital_available": 800}
        )
        flags = result["base"]["flags"]
        self.assertIn("break_even_above_capacity", flags)
        self.assertIn("plan_above_capacity", flags)
        self.assertIn("cash_needed_above_capital", flags)

    def test_exact_tie_with_capital_is_not_flagged(self) -> None:
        spec = {**BASE, "startup": {"a": 0.1, "b": 0.2}, "monthly_units": [40]}
        _, result, _ = self.run_script({**spec, "capital_available": 0.3})
        self.assertNotIn("cash_needed_above_capital", result["base"]["flags"])

    def test_hours_give_the_result_per_hour(self) -> None:
        _, result, _ = self.run_script({**BASE, "monthly_hours": 100})
        self.assertEqual(result["base"]["last_month_result_per_hour"], 10)
        _, result, _ = self.run_script(BASE)
        self.assertNotIn("last_month_result_per_hour", result["base"])

    def test_missing_inputs_are_named_not_filled(self) -> None:
        spec = {k: v for k, v in BASE.items() if k not in ("price", "fixed_monthly")}
        code, result, error = self.run_script(spec)
        self.assertEqual(code, 2)
        self.assertEqual(result, {})
        self.assertIn("price", error)
        self.assertIn("fixed_monthly", error)

    def test_invalid_numbers_are_rejected(self) -> None:
        for change in (
            {"price": "22"},
            {"price": -1},
            {"price": float("nan")},
            {"monthly_units": []},
            {"percent_of_price": {"tax": 100}},
            {"variable_per_unit": {"materials": -3}},
            {"capital_available": "6000"},
            {"monthly_hours": 0},
            {"price": 10**400},
        ):
            with self.subTest(change=change):
                code, _, error = self.run_script({**BASE, **change})
                self.assertEqual(code, 2)
                self.assertTrue(error.startswith("error:"), error)

    def test_unknown_field_is_named_not_ignored(self) -> None:
        code, _, error = self.run_script({**BASE, "capital_availabe": 1})
        self.assertEqual(code, 2)
        self.assertIn("capital_availabe", error)

    def test_repeated_label_is_named_not_dropped(self) -> None:
        text = json.dumps(BASE).replace('"delivery"', '"materials"')
        code, _, error = self.run_text(text)
        self.assertEqual(code, 2)
        self.assertIn("materials", error)


if __name__ == "__main__":
    unittest.main()
