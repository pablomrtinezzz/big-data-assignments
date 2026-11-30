"""Simple, clean figures for the 4-slide deck and the Spanish defense guide."""
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parent
RES = ROOT.parent / "benchmarks" / "results"
OUT = ROOT / "figures"
OUT.mkdir(exist_ok=True)

INK, GREY, LIGHT = "#1F2A44", "#8A93A6", "#E6E9EF"
BLUE, CORAL, TEAL = "#3D6FE0", "#F25F5C", "#2A9D8F"

plt.rcParams.update({
    "font.family": "Avenir Next", "font.size": 13, "axes.edgecolor": LIGHT,
    "axes.labelcolor": INK, "xtick.color": GREY, "ytick.color": GREY,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.color": LIGHT, "grid.linewidth": 0.8,
    "axes.axisbelow": True, "figure.dpi": 220, "savefig.bbox": "tight",
    "savefig.transparent": True,
})

par = pd.read_csv(RES / "summary_parallel_benchmarks.csv")
vec = pd.read_csv(RES / "summary_vector_benchmarks.csv")


def save(fig, name):
    fig.savefig(OUT / name)
    plt.close(fig)


# 1) Speed-up vs threads (n = 1024, static) against the pure sequential baseline
d = par[(par.n == 1024) & (par.schedule == "static")].sort_values("threads")
fig, ax = plt.subplots(figsize=(7.2, 4.2))
ax.axvspan(0.5, 4.5, color=BLUE, alpha=0.06)
ax.axvspan(4.5, 8.5, color=TEAL, alpha=0.06)
ax.axvspan(8.5, 16.5, color=CORAL, alpha=0.06)
for x, t, c in [(2.5, "fast P-cores", BLUE), (6.5, "+ slow E-cores", TEAL), (12.5, "more threads than cores", CORAL)]:
    ax.text(x, 2.75, t, ha="center", color=c, fontsize=11, weight="demibold")
ax.axhline(1, color=GREY, ls="--", lw=1.2)
ax.text(16.3, 1.05, "sequential C = 1×", ha="right", va="bottom", color=GREY, fontsize=10.5)
ax.plot(d.threads, d.speedup, "-o", color=INK, lw=2.6, ms=8, mfc="white", mew=2.2)
for p, s in zip(d.threads, d.speedup):
    if p in (1, 8, 16):
        off, ha = ((12, -4), "left") if p == 1 else ((0, 12), "center")
        ax.annotate(f"{s:.2f}×", (p, s), xytext=off, textcoords="offset points",
                    ha=ha, weight="bold", color=CORAL if p == 1 else INK)
ax.set_xticks([1, 2, 4, 6, 8, 12, 16])
ax.set_xlim(0.5, 16.5)
ax.set_ylim(0, 3)
ax.set_xlabel("threads p")
ax.set_ylabel("speed-up vs sequential")
save(fig, "simple_speedup.png")

# 2) Static vs dynamic scheduling, p = 8, n = 1024
g = par[(par.n == 1024) & (par.threads == 8)].set_index("schedule")["gflops"]
fig, ax = plt.subplots(figsize=(5.2, 4.2))
vals = [g["static"], g["dynamic_8"]]
bars = ax.bar(["static\n(equal rows)", "dynamic, 8\n(take work when free)"], vals,
              color=[GREY, TEAL], width=0.55)
for b, v in zip(bars, vals):
    ax.text(b.get_x() + b.get_width() / 2, v + 0.6, f"{v:.1f}", ha="center", weight="bold", color=INK)
ax.set_ylim(0, 38)
ax.set_ylabel("GFLOPS (higher = better)")
ax.grid(axis="x", visible=False)
save(fig, "simple_scheduling.png")

# 3) Scalar vs NEON SIMD throughput, n = 1024
s = vec[(vec.n == 1024) & vec.method.isin(["omp_ikj", "omp_simd"])]
piv = s.pivot(index="threads", columns="variant", values="gflops")
fig, ax = plt.subplots(figsize=(6.4, 4.2))
x = range(len(piv))
w = 0.38
ax.bar([i - w / 2 for i in x], piv["scalar"], w, color=GREY, label="scalar")
ax.bar([i + w / 2 for i in x], piv["simd"], w, color=BLUE, label="NEON SIMD")
ax.set_xticks(list(x), [str(t) for t in piv.index])
ax.set_xlabel("threads p")
ax.set_ylabel("GFLOPS")
ax.legend(frameon=False, loc="upper left")
ax.grid(axis="x", visible=False)
save(fig, "simple_simd.png")

print("figures written to", OUT)
