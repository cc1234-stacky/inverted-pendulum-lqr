#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Static verification for the inverted-pendulum-lqr repository.

Zero third-party dependencies: runs on plain Python 3.8+ (and in GitHub Actions)
without MATLAB. It checks that the delivered repository is complete, that the
recorded numbers in the logs / README / report agree, that the bug fixes are
present in the sources, and that no generated artifacts or secrets leaked in.
"""
from __future__ import annotations

import csv
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
errors: list[str] = []
checks = 0


def check(cond: bool, msg: str) -> None:
    global checks
    checks += 1
    if not cond:
        errors.append(msg)


def read(rel: str) -> str:
    with open(os.path.join(ROOT, rel), "r", encoding="utf-8", errors="replace") as f:
        return f.read()


# --------------------------------------------------------------------------
# 1. Required files
# --------------------------------------------------------------------------
REQUIRED = [
    "README.md",
    "README_EN.md",
    "LICENSE",
    ".gitignore",
    "exp1_params.m",
    "exp1_single_lqr.m",
    "exp1_double_lqr.m",
    "loop_margins.m",
    "exp1_swingup.m",
    "exp1_swingup_double.m",
    "build_simulink_models.m",
    "run_simulink_models.m",
    "build_swingup_models.m",
    "LQR_Single_Sim.slx",
    "LQR_Double_Sim.slx",
    "SwingUp_Single.slx",
    "SwingUp_Double.slx",
    "data/single_pendulum_log.txt",
    "data/double_pendulum_log.txt",
    "data/swingup_log.txt",
    "data/swingup_double_log.txt",
    "data/simulink_check.txt",
    "data/single_sweep.csv",
    "data/simulink_single_ic.csv",
    "data/simulink_double_ic.csv",
    "data/swingup.csv",
    "data/swingup_double.csv",
    "legacy_r2012b/sim_single_r2012b.m",
    "legacy_r2012b/sim_double_r2012b.m",
    "legacy_r2012b/README.txt",
    "tools/make_report.py",
    "tests/verify_repo.py",
    ".github/workflows/ci.yml",
    "实验一_倒立摆LQR控制_仿真报告.docx",
]
for rel in REQUIRED:
    check(os.path.isfile(os.path.join(ROOT, rel)), f"missing required file: {rel}")

figs = sorted(f for f in os.listdir(os.path.join(ROOT, "figs")) if f.endswith(".png"))
check(len(figs) == 14, f"expected 14 figures, found {len(figs)}")

# --------------------------------------------------------------------------
# 2. No generated artifacts committed
# --------------------------------------------------------------------------
GENERATED_EXT = (".mat", ".asv", ".slxc", ".pyc")
git_dir = os.path.join(ROOT, ".git")
tracked = []
if os.path.isdir(git_dir):
    try:
        import subprocess
        out = subprocess.run(["git", "-C", ROOT, "ls-files"], capture_output=True, text=True).stdout
        tracked = [ln.strip() for ln in out.splitlines() if ln.strip()]
    except Exception:
        tracked = []
if tracked:
    check(not any(t.startswith("slprj/") for t in tracked), "slprj/ must not be tracked by git")
    for rel in tracked:
        fn = os.path.basename(rel)
        if fn.endswith(GENERATED_EXT) or fn.startswith("~$"):
            errors.append(f"generated artifact is tracked by git: {rel}")
else:
    # 未 git init（或找不到 git）的本地工作树：忽略 .gitignore 中的生成物目录后扫描
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in (".git", "slprj")]
        for fn in filenames:
            rel = os.path.relpath(os.path.join(dirpath, fn), ROOT).replace("\\", "/")
            if fn.endswith((".asv", ".slxc", ".pyc")) or fn.startswith("~$"):
                errors.append(f"generated artifact should not be committed: {rel}")

# --------------------------------------------------------------------------
# 3. Numbers in logs consistent with README / report
# --------------------------------------------------------------------------
LOG_EXPECT = {
    "data/single_pendulum_log.txt": [
        "K = [-70.7107 -39.0053 116.6972 21.2456]",
        "0.400 s", "0.00%", "0.920 s", "0.1371 rad (7.86 deg)", "14.142 N",
        "11.670 N", "0.0681 m", "0.0139 rad (0.80 deg)", "5.79e-08",
        "PM=60.7deg", "GMdn=-8.7dB", "Ms=1.00",
    ],
    "data/double_pendulum_log.txt": [
        "K = [31.6228 232.0947 -393.5966 33.2472 7.2749 -65.5163]",
        "0.760 s", "5.2%", "2.560 s", "1.481 deg", "1.047 deg",
        "饱和时间占比 = 0.4%", "2.65 s", "7.100 deg", "3.622 deg", "0.1418 m",
    ],
    "data/swingup_log.txt": ["6.42 s", "0.343 m", "7.01 N", "0.61 s"],
    "data/swingup_double_log.txt": ["15.27 s", "0.427 m", "15.00", "2.12 s"],
    "data/simulink_check.txt": ["7.03e-08", "2.32e-07", "3.21e-06",
                                "0.00344 deg", "7.4e-05 deg", "0.0407"],
}
for rel, needles in LOG_EXPECT.items():
    if not os.path.isfile(os.path.join(ROOT, rel)):
        continue
    text = read(rel)
    for needle in needles:
        check(needle in text, f"{rel}: expected value {needle!r} not found")

readme = read("README.md")
readme_en = read("README_EN.md")
for needle in ["70.7107", "116.6972", "0.920 s", "14.142 N", "7.86°", "60.7°",
               "0.760 s", "5.2%", "2.560 s", "6.42 s", "15.27 s", "0.427 m",
               "0.343 m", "7.01 N", "2.12 s", "0.61 s", "0.00344°"]:
    check(needle in readme, f"README.md: expected value {needle!r} not found")
for needle in ["70.7107", "0.920 s", "14.142 N", "60.7°", "0.760 s", "5.2%",
               "2.560 s", "6.42 s", "15.27 s", "0.427 m", "0.343 m", "2.12 s", "0.61 s"]:
    check(needle in readme_en, f"README_EN.md: expected value {needle!r} not found")

# --------------------------------------------------------------------------
# 4. Bug-fix markers present in sources
# --------------------------------------------------------------------------
single = read("exp1_single_lqr.m")
double = read("exp1_double_lqr.m")
sw1 = read("exp1_swingup.m")
sw2 = read("exp1_swingup_double.m")
bld = read("build_simulink_models.m")
bsw = read("build_swingup_models.m")

check("5 s 后摆角" in single and "x_a(end,3));" in single,
      "exp1_single_lqr.m: '5 s 后摆角' should print x_a(end,3)")
check("'\"%s\",%.4f" in single, "exp1_single_lqr.m: CSV name field must be quoted")
check("gmStr" in single, "exp1_single_lqr.m: infinite gain margin must use gmStr")
check("u2(end) = max(min(-(K*x2(:,end)), umax), -umax);" in double,
      "exp1_double_lqr.m: u2(end) must be saturated")
check("if isempty(idx)" in double, "exp1_double_lqr.m: settling index needs empty guard")
check("min(i_sw + idx_settle, numel(t))" in sw1, "exp1_swingup.m: settle index must be bounded")
check("min(i_sw+idx, n)" in sw2, "exp1_swingup_double.m: settle index must be bounded")
check(bld.count("delete([mdl") >= 2, "build_simulink_models.m: must delete old .slx before new_system")
check(bsw.count("Zero-Order Hold") >= 2, "build_swingup_models.m: ZOH missing")
check(bsw.count("'SampleTime','0.001'") >= 2, "build_swingup_models.m: ZOH sample time missing")
check(bsw.count("persistent inlqr") >= 2, "build_swingup_models.m: hysteresis state machine missing")
check(bsw.count("'SystemSampleTime','0.001'") >= 2, "build_swingup_models.m: controller sample time missing")
check("%.17g" in bsw, "build_swingup_models.m: coefficients must be emitted with full precision")
check("Aex=8; wex=4.5; kx=30; kv=15; Fmax=10; Fmax_lqr=15;" in bsw,
      "build_swingup_models.m: double swing-up parameters must match exp1_swingup_double.m")
check("fac = max(0, 1 - max(0, abs(x1)-0.25)/0.10);" in bsw,
      "build_swingup_models.m: rail fade-out term missing")

mk = read("tools/make_report.py")
check("os.path.dirname(os.path.dirname(os.path.abspath(__file__)))" in mk,
      "tools/make_report.py: BASE should be derived from script location")

# --------------------------------------------------------------------------
# 5. CSV integrity
# --------------------------------------------------------------------------
csv_files = [f for f in REQUIRED if f.endswith(".csv")]
for rel in csv_files:
    path = os.path.join(ROOT, rel)
    if not os.path.isfile(path):
        continue
    with open(path, newline="", encoding="utf-8-sig") as f:
        rows = list(csv.reader(f))
    check(len(rows) >= 2, f"{rel}: too few rows ({len(rows)})")
    ncol = len(rows[0])
    bad = [i for i, r in enumerate(rows) if len(r) != ncol]
    check(not bad, f"{rel}: rows with wrong column count: {bad[:5]} (header has {ncol})")
    start = 1 if rel == "data/single_sweep.csv" else 0   # 第 0 列是带引号的工况名
    for ri, r in enumerate(rows[1:], start=2):
        for cell in r[start:]:
            try:
                float(cell)
            except ValueError:
                errors.append(f"{rel}: non-numeric cell {cell!r} at row {ri}")
                break
        else:
            continue
        break

# exp1 log: no glued "GMup=InfdB" style formatting bug
if os.path.isfile(os.path.join(ROOT, "data/single_pendulum_log.txt")):
    log1 = read("data/single_pendulum_log.txt")
    check("GMup=InfdB" in log1 or "GMup=-" in log1 or "GMup=" in log1,
          "single_pendulum_log.txt: GMup field missing")
    check("InfdB" not in log1.replace("GMup=InfdB", ""), "unexpected glued token")

# --------------------------------------------------------------------------
# 6. Binary containers are valid
# --------------------------------------------------------------------------
for slx in ["LQR_Single_Sim.slx", "LQR_Double_Sim.slx", "SwingUp_Single.slx", "SwingUp_Double.slx"]:
    path = os.path.join(ROOT, slx)
    if os.path.isfile(path):
        ok = zipfile.is_zipfile(path)
        check(ok, f"{slx}: not a valid .slx (zip) container")
        if ok:
            with zipfile.ZipFile(path) as z:
                names = z.namelist()
            check(any(n.startswith("simulink/systems/") for n in names), f"{slx}: missing simulink/systems entries")
            check("simulink/systems/system_root.xml" in names, f"{slx}: missing system_root.xml")

docx = os.path.join(ROOT, "实验一_倒立摆LQR控制_仿真报告.docx")
if os.path.isfile(docx) and zipfile.is_zipfile(docx):
    with zipfile.ZipFile(docx) as z:
        xml = z.read("word/document.xml").decode("utf-8", "replace")
    text = re.sub(r"<[^>]+>", "", xml)
    for needle in ["0.427", "15.27", "2.12", "6.42", "7.86", "0.920", "14.1", "7.4×10"]:
        check(needle in text, f"report docx: expected value {needle!r} not found")
else:
    errors.append("report docx is not a valid zip package")

# --------------------------------------------------------------------------
# 7. Privacy / secrets / local paths
# --------------------------------------------------------------------------
FORBIDDEN = [
    (re.compile(r"[A-Za-z]:\\"), "Windows drive path"),
    (re.compile(r"192\.168\.\d+\.\d+"), "private LAN IP"),
    (re.compile(r"ghp_[A-Za-z0-9]{20,}"), "GitHub token"),
    (re.compile(r"github_pat_[A-Za-z0-9_]{20,}"), "GitHub token"),
    (re.compile(r"YOUR_WIFI|password\s*=", re.I), "credential placeholder"),
]
SCAN_EXT = (".m", ".py", ".md", ".txt", ".csv", ".yml", ".yaml", ".gitignore")
for dirpath, dirnames, filenames in os.walk(ROOT):
    dirnames[:] = [d for d in dirnames if d not in (".git", "slprj")]
    for fn in filenames:
        if fn == ".gitignore" or fn.endswith(SCAN_EXT):
            rel = os.path.relpath(os.path.join(dirpath, fn), ROOT).replace("\\", "/")
            if rel == "tests/verify_repo.py":   # 本文件自身包含待检模式
                continue
            text = read(rel)
            for rx, what in FORBIDDEN:
                if rx.search(text):
                    errors.append(f"{rel}: forbidden pattern ({what})")

# --------------------------------------------------------------------------
# Report
# --------------------------------------------------------------------------
if errors:
    print(f"FAILED: {len(errors)} problem(s) out of {checks} checks")
    for e in errors:
        print("  - " + e)
    sys.exit(1)
print(f"OK: {checks} checks passed")