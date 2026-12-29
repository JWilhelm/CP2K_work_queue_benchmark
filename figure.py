#!/usr/bin/env python3
"""Run time of artificial jobs of 0.5 ms (mean), divided by the run time with perfectly distributed jobs."""
import glob
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import MultipleLocator

plt.rcParams.update({"font.family": "sans-serif", "font.sans-serif": ["Liberation Sans", "Arial", "DejaVu Sans"], "font.size": 11})
VERSIONS = (("info", "one counter, corrected version", "tab:blue"), ("pr", "this pull request", "tab:orange"))
LAYOUTS = ("8x1", "16x8", "128x1")


def mean_ratio(nodes, version, layout):
    """Mean of three runs; None if no run ended within 25 s"""
    ratios, inside = [], False
    for line in open(glob.glob(f"outputs/job3_{nodes}n_*.out")[0]):
        words = line.split()
        if line.startswith("=="):
            inside = words == ["==", version, "nodes", str(nodes), layout, "us", "500", "chunk", "1"]
        elif inside and line.startswith("RESULT"):
            ratios.append(float(words[7]))
    return sum(ratios)/len(ratios) if ratios else None


figure, panels = plt.subplots(1, 2, figsize=(5.0, 3.7), sharey=True)
for panel, nodes, label in zip(panels, (1, 4), "ab"):
    for i, (version, name, color) in enumerate(VERSIONS):
        for j, layout in enumerate(LAYOUTS):
            ratio = mean_ratio(nodes, version, layout)
            print(nodes, version, layout, ratio)
            x = j + 0.36*(i - 0.5)
            if ratio is None:
                panel.text(x, 0.12, "stopped after 25 s", rotation=90, ha="center", va="bottom", color=color, fontsize=10)
            else:
                panel.bar(x, ratio, 0.34, color=color, edgecolor="black", linewidth=0.6, label=name if j == 0 else None)
    panel.set_xticks(range(len(LAYOUTS)), [s.replace("x", " × ") for s in LAYOUTS])
    panel.set_xlabel("MPI ranks × threads per node")
    panel.set_ylim(0, 6)
    panel.set_xlim(-0.6, 2.6)
    panel.yaxis.set_major_locator(MultipleLocator(1))
    panel.grid(True, color="0.85", linewidth=0.5)
    panel.set_axisbelow(True)
    panel.text(0.03, 0.97, f"({label})  {nodes} node" + "s"*(nodes > 1), transform=panel.transAxes, va="top")
panels[0].set_ylabel("Run time / ideal run time")
handles, labels = panels[0].get_legend_handles_labels()
figure.legend(handles, labels, loc="upper center", ncol=2, frameon=True, fancybox=False, edgecolor="black",
              facecolor="white", framealpha=1, fontsize=9.5, columnspacing=1.0, handlelength=1.4)
figure.tight_layout(rect=(0, 0, 1, 0.91))
figure.savefig("queue.png", dpi=200)
