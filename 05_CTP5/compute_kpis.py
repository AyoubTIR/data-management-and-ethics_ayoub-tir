
import pandas as pd

df = pd.read_csv("governance_metrics_snapshots.csv")
df = df.set_index("week")

# name of the kpi : [numerator, denominator, target %]
kpis = {
    "Ownership coverage": ["models_with_owner", "models_total", 95],
    "Documentation coverage": ["columns_documented", "columns_total", 90],
    "PII protection": ["pii_columns_masked_for_analysts", "pii_columns_total", 100],
    "Quality test pass rate": ["quality_tests_passing", "quality_tests_total", 95],
    "Timeliness": ["gold_loads_on_time", "gold_loads_total", 95],
    "Access review": ["access_grants_reviewed_last_90d", "open_access_grants", 100],
    "DSAR on time": ["dsar_closed_within_30d", "dsar_received", 100],
}

result = pd.DataFrame()
for name in kpis:
    num, den, target = kpis[name]
    # when dsar_received = 0 there is nothing to compute -> NaN
    den_values = df[den].replace(0, float("nan"))
    result[name] = (100 * df[num] / den_values).round(1)

print(result.T.to_string())
print()

for name in kpis:
    target = kpis[name][2]
    w43 = result.loc["2026-W43", name]
    w48 = result.loc["2026-W48", name]
    # GREEN if >= target, AMBER if less than 10 points under, else RED
    if w48 >= target:
        status = "GREEN"
    elif w48 >= target - 10:
        status = "AMBER"
    else:
        status = "RED"
    print(name, "| W43 =", w43, "| W48 =", w48, "| target =", target, "|", status)
