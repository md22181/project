import pandas as pd
import matplotlib.pyplot as plt

grid_colors = {"CISO": "#257de0", "MISO": "#f47230"}
model_table = pd.read_csv("data/processed-data/model_table.csv", dtype={"GEOID": str})

years = [2013, 2020, 2026]
caiso_share = [2.0, 18.8, 25.4]
miso_share = [0.0, 0.8, 11.5]

fig, ax = plt.subplots(figsize=(7, 4.5))
ax.plot(years, caiso_share, marker="o", color=grid_colors["CISO"], linewidth=2.5)
ax.plot(years, miso_share, marker="o", color=grid_colors["MISO"], linewidth=2.5)
ax.text(2026.3, caiso_share[-1], "California (CAISO)", color=grid_colors["CISO"], va="center")
ax.text(2026.3, miso_share[-1], "MISO", color=grid_colors["MISO"], va="center")
ax.set_xticks(years)
ax.set_xlim(2012, 2030)
ax.set_ylim(0, 30)
ax.set_ylabel("Solar share of power plant capacity (%)")
ax.set_title("California's solar boom came first; MISO's is now underway", loc="left")
ax.spines[["top", "right"]].set_visible(False)
plt.tight_layout()
plt.savefig("assets/report-solar-share.png", dpi=150)
print("saved assets/report-solar-share.png")

fig, axes = plt.subplots(1, 2, figsize=(12, 4.5), sharey=True)
panels = [("CISO", "California (CAISO)"), ("MISO", "MISO")]
for ax, (code, label) in zip(axes, panels):
    grid = model_table[model_table["balancing_authority_code"] == code]
    ax.scatter(grid["capacity_factor"], grid["solar_added_mw"], color=grid_colors[code], alpha=0.6)
    ax.set_yscale("symlog", linthresh=1)
    ax.set_yticks([0, 1, 10, 100, 1000])
    ax.set_yticklabels(["0", "1", "10", "100", "1,000"])
    ax.set_title(label, loc="left")
    ax.set_xlabel("Sunshine: estimated solar output (capacity factor, %)")
    ax.spines[["top", "right"]].set_visible(False)
axes[0].set_ylabel("New solar added (MW)")
fig.suptitle("Sunnier counties added more solar in California, but not in MISO", x=0.01, ha="left")
plt.tight_layout()
plt.savefig("assets/report-sunshine.png", dpi=150)
print("saved assets/report-sunshine.png")

types = ["Nuclear plant", "Coal plant", "Gas plant", "Only small plants", "Wind farms"]
share = [50, 47, 44, 33, 31]
counties = [12, 64, 105, 223, 90]

fig, ax = plt.subplots(figsize=(8, 4.5))
bars = ax.barh(types, share, color=["#f2a600", "#f2a600", "#f2a600", "#bfbfbf", "#bfbfbf"])
ax.invert_yaxis()
for bar, pct, n in zip(bars, share, counties):
    ax.text(bar.get_width() + 1, bar.get_y() + bar.get_height() / 2, f"{pct}%  ({n} counties)", va="center")
ax.set_xlim(0, 70)
ax.set_xlabel("Share of counties that added solar (%)")
ax.set_title("MISO: solar went where big power plants already stood", loc="left")
ax.spines[["top", "right"]].set_visible(False)
plt.tight_layout()
plt.savefig("assets/report-county-types.png", dpi=150)
print("saved assets/report-county-types.png")

grids = ["California (CAISO)", "MISO"]
guess = [61, 62]
model = [85, 65]
x = [0, 1]

fig, ax = plt.subplots(figsize=(7, 4.5))
ax.bar([i - 0.2 for i in x], guess, width=0.4, color="#bfbfbf", label="Best guess without a model")
ax.bar([i + 0.2 for i in x], model, width=0.4, color="#262626", label="Our model")
for i in x:
    ax.text(i - 0.2, guess[i] + 1.5, f"{guess[i]}%", ha="center")
    ax.text(i + 0.2, model[i] + 1.5, f"{model[i]}%", ha="center")
ax.set_xticks(x)
ax.set_xticklabels(grids)
ax.set_ylim(0, 100)
ax.set_ylabel("Counties correctly predicted (%)")
ax.set_title("Our model beat guessing in California, but barely in MISO", loc="left")
ax.legend(frameon=False, loc="upper right")
ax.spines[["top", "right"]].set_visible(False)
plt.tight_layout()
plt.savefig("assets/report-prediction.png", dpi=150)
print("saved assets/report-prediction.png")