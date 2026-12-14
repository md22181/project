import warnings
warnings.filterwarnings("ignore")
import geopandas as gpd
import matplotlib.pyplot as plt

grid_colors = {"CISO": "#257de0", "MISO": "#f47230"}

counties = gpd.read_file("data/raw-data/cb_2020_us_county_20m.zip")
counties = counties[~counties["STATEFP"].isin(["02", "15", "72"])]
states = counties.dissolve("STATEFP").to_crs(5070)

isos = gpd.read_file("data/raw-data/independent-systems-operators-shapefile.zip").to_crs(5070)
caiso = isos[isos["ID"] == "2775"]
miso = isos[isos["ID"] == "56669"]

fig, ax = plt.subplots(figsize=(11, 7))
states.plot(ax=ax, color="#f2f2f2", edgecolor="#bfbfbf", linewidth=0.5)
caiso.plot(ax=ax, color=grid_colors["CISO"], alpha=0.75)
miso.plot(ax=ax, color=grid_colors["MISO"], alpha=0.75)
states.boundary.plot(ax=ax, color="white", linewidth=0.5)

xmin, ymin, xmax, ymax = states.total_bounds
ax.set_xlim(xmin, xmax)
ax.set_ylim(ymin, ymax)
ax.set_axis_off()

ax.text(-2300000, 1150000, "CAISO", color=grid_colors["CISO"], fontsize=14, fontweight="bold")
ax.text(450000, 2950000, "MISO", color=grid_colors["MISO"], fontsize=14, fontweight="bold")
ax.set_title(r"CAISO and MISO's $\bf{U.S.}$ grid regions", loc="left", fontsize=14)

plt.tight_layout()
plt.savefig("assets/grid-regions.png", dpi=150, bbox_inches="tight")
print("saved assets/grid-regions.png")