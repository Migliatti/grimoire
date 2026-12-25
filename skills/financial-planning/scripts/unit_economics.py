#!/usr/bin/env python3
"""Unit economics for financial-planning. Standard library only, no network.

    python3 unit_economics.py numbers.json

Required (one currency throughout):
    price               what the customer pays per unit, taxes included
    variable_per_unit   {label: amount}   cost of one unit
    percent_of_price    {label: percent}  taxes and fees charged on the price (6 = 6%)
    fixed_monthly       {label: amount}   paid every month whatever is sold
    startup             {label: amount}   spent once before selling
    monthly_units       [n, n, ...]       units sold in each month of the plan
Use {} only when the user confirmed there is no such cost.

Optional:
    capacity_per_month, capital_available, monthly_hours

Prints JSON. Missing, unknown, repeated or invalid inputs are named, never filled in or ignored.
"""

import json
import math
import sys

GROUPS = ("variable_per_unit", "percent_of_price", "fixed_monthly", "startup")
REQUIRED = ("price", *GROUPS, "monthly_units")
OPTIONAL = ("capacity_per_month", "capital_available", "monthly_hours")


def no_repeats(pairs):
    names = [name for name, _ in pairs]
    repeated = sorted({name for name in names if names.count(name) > 1})
    if repeated:
        raise ValueError("repeated: " + ", ".join(repeated))
    return dict(pairs)


def number(value, name, positive=False):
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value):
        raise ValueError(f"{name} must be a number")
    if value < 0 or (positive and value == 0):
        raise ValueError(f"{name} must be {'above' if positive else 'at least'} zero")
    return value


def validate(spec):
    if not isinstance(spec, dict):
        raise ValueError("the file must hold one JSON object")
    missing = [name for name in REQUIRED if spec.get(name) is None]
    if missing:
        raise ValueError("missing: " + ", ".join(missing))
    unknown = [name for name in spec if name not in REQUIRED + OPTIONAL]
    if unknown:
        raise ValueError("unknown: " + ", ".join(unknown))
    number(spec["price"], "price", positive=True)
    for group in GROUPS:
        if not isinstance(spec[group], dict):
            raise ValueError(f"{group} must be an object of label: number")
        for label, value in spec[group].items():
            number(value, f"{group}.{label}")
    if sum(spec["percent_of_price"].values()) >= 100:
        raise ValueError("percent_of_price must add up to less than 100")
    if not isinstance(spec["monthly_units"], list) or not spec["monthly_units"]:
        raise ValueError("monthly_units must be a non-empty list")
    for index, value in enumerate(spec["monthly_units"], 1):
        number(value, f"monthly_units month {index}")
    for name in OPTIONAL:
        if spec.get(name) is not None:
            number(spec[name], name, positive=name == "monthly_hours")


def analyse(spec, price=1.0, volume=1.0, cost=1.0):
    amount = spec["price"] * price
    kept = 1 - sum(spec["percent_of_price"].values()) / 100
    variable = sum(spec["variable_per_unit"].values()) * cost
    fixed = sum(spec["fixed_monthly"].values())
    units = [n * volume for n in spec["monthly_units"]]
    contribution = amount * kept - variable

    # the subtraction absorbs float noise so 20.000000001 does not become 21
    break_even = math.ceil(fixed / contribution - 1e-9) if contribution > 1e-9 else None
    results = [n * contribution - fixed for n in units]
    balance = lowest = -sum(spec["startup"].values())
    for result in results:
        balance += result
        lowest = min(lowest, balance)

    capacity, capital = spec.get("capacity_per_month"), spec.get("capital_available")
    flags = []
    if break_even is None:
        flags.append("loses_money_per_unit")
    if results[-1] < -1e-9:
        flags.append("last_month_loses_money")
    if capacity is not None and break_even is not None and break_even > capacity:
        flags.append("break_even_above_capacity")
    if capacity is not None and max(units) > capacity + 1e-9:
        flags.append("plan_above_capacity")
    if capital is not None and -lowest > capital + 1e-9:
        flags.append("cash_needed_above_capital")

    out = {
        "price": round(amount, 2),
        "contribution_per_unit": round(contribution, 2),
        "contribution_percent": round(contribution / amount * 100, 1),
        "price_floor": round(variable / kept, 2),
        "break_even_units_per_month": break_even,
        "monthly_result": [round(result, 2) for result in results],
        "cash_needed": round(-lowest, 2),
        "balance_at_end": round(balance, 2),
        "flags": flags,
    }
    if units[-1]:
        out["price_to_break_even_at_last_month_units"] = round(
            (variable + fixed / units[-1]) / kept, 2
        )
    if spec.get("monthly_hours") is not None:
        out["last_month_result_per_hour"] = round(results[-1] / spec["monthly_hours"], 2)
    return out


def main(argv):
    if len(argv) != 2:
        print("error: usage: unit_economics.py numbers.json", file=sys.stderr)
        return 2
    try:
        with open(argv[1], encoding="utf-8") as handle:
            # parse_int=float turns an oversized integer into infinity, which number() rejects
            spec = json.load(handle, object_pairs_hook=no_repeats, parse_int=float)
        validate(spec)
    except (OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    print(json.dumps({
        "base": analyse(spec),
        "scenarios": {
            "price -10%": analyse(spec, price=0.9),
            "volume -20%": analyse(spec, volume=0.8),
            "variable costs +15%": analyse(spec, cost=1.15),
        },
    }, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
