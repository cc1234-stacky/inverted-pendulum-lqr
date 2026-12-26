# 倒立摆 LQR 控制仿真（Inverted Pendulum LQR）

[![Verify](https://github.com/cc1234-stacky/inverted-pendulum-lqr/actions/workflows/ci.yml/badge.svg)](https://github.com/cc1234-stacky/inverted-pendulum-lqr/actions/workflows/ci.yml)
[![MATLAB](https://img.shields.io/badge/MATLAB-R2026b_%7C_R2012b-E16737?logo=mathworks&logoColor=white)](https://www.mathworks.com/)
[![Simulink](https://img.shields.io/badge/Simulink-4_Standalone_.slx-0076A8)](https://www.mathworks.com/products/simulink.html)
[![Figures](https://img.shields.io/badge/Plots-14_Curves_(150_dpi)-2EA44F)](./figs/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

[English README](./README_EN.md) | **中文说明**

**一级（小车 + 单摆）与二级（小车 + 双摆）倒立摆 LQR 控制**的完整仿真工程 —— 状态空间建模、能控/能观性检验、LQR 状态反馈、全维状态观测器、回路裕度分析、执行器限幅、Q/R 权重对比，以及从下垂位置开始的**起摆（Swing-up）控制**，全部配有 MATLAB 解析脚本与可直接运行的 Simulink 模型。

- 验证环境：MATLAB **R2026b** + Simulink + Control System Toolbox（Windows）；另附 R2012b 兼容版脚本 `legacy_r2012b/`
- 报告：`实验一_倒立摆LQR控制_仿真报告.docx`（21 页，12 图 5 表，含思考题）
- 自动化检查：`python3 tests/verify_repo.py`（零依赖，CI 每次 push 运行）

---

## 核心仿真效果一览

| 一级倒立摆起摆（能量法 + LQR 接管，6.42 s） | 二级倒立摆起摆（共振激励 + LQR 接管，15.27 s） |
| :---: | :---: |
| ![Single Swing-Up](./figs/fig13_swingup.png) | ![Double Swing-Up](./figs/fig14_swingup_double.png) |

| 一级 Q/R 权重对比（0.2 m 阶跃） | 二级执行器限幅（±10 m/s²，饱和占比 0.4%） |
| :---: | :---: |
| ![Single Q/R Sweep](./figs/fig5_single_sweep.png) | ![Double Saturation](./figs/fig12_double_saturation.png) |

---

## 快速开始

```matlab
% 在 MATLAB 中把当前目录切到本仓库根目录
exp1_single_lqr          % 一级：建模→LQR→稳摆/阶跃/扰动→观测器→Q/R 对比→裕度
exp1_double_lqr          % 二级：建模→LQR→稳摆/阶跃/扰动/限幅→Q/R 对比
exp1_swingup             % 一级起摆（能量法 + LQR 接管）
exp1_swingup_double      % 二级起摆（共振激励 + LQR 接管）
build_simulink_models    % 由参数重新生成两个 LQR 稳摆 .slx
run_simulink_models      % 运行 .slx 并与 lsim 解析解逐点比对
build_swingup_models     % 由参数重新生成两个起摆 .slx（与脚本参数一致）
```

只想跑 Simulink：**直接双击 `*.slx` 点“运行”即可**，模型内的 A/B/C/D/K/N̄ 全部写成字面数值，不依赖工作区变量。4 个 `.slx` 已随仓库提供：

| 模型 | 内容 | 稳态/结果 |
|---|---|---|
| `LQR_Single_Sim.slx` | 一级稳摆 + 位置阶跃（Step 扰动可改） | 与 `lsim` 偏差 ≤ 1.3e-7 m / 4.2e-7 rad |
| `LQR_Double_Sim.slx` | 二级稳摆（带 ±10 限幅） | 与 `lsim` 偏差 ≤ 0.0034°（θ₁） |
| `SwingUp_Single.slx` | 一级能量法起摆 + \|φ\|<10° 切 LQR | 6.42 s 起摆，0.61 s 稳定到 0° |
| `SwingUp_Double.slx` | 二级共振激励起摆 + 两角 <10° 切 LQR | 15.27 s 起摆，2.12 s 稳定到 0° |

---

## 仓库结构

```
├── exp1_params.m               一/二级参数、A/B/C/D、Q/R、K、N̄ 的唯一来源
├── exp1_single_lqr.m           一级主程序（含全维观测器、Q/R 对比、loop_margins 调用）
├── exp1_double_lqr.m           二级主程序（含限幅执行器仿真、Q/R 对比）
├── exp1_swingup.m              一级起摆：能量法 + 助推 + LQR 接管（回差 10°/22°）
├── exp1_swingup_double.m       二级起摆：共振激励 + 导轨限位衰减 + LQR 接管（回差 10°/25°）
├── loop_margins.m              频响 / 增益扫描求相位裕度、幅值裕度、灵敏度峰值 Ms
├── build_simulink_models.m     生成 LQR_Single_Sim.slx / LQR_Double_Sim.slx
├── build_swingup_models.m      生成 SwingUp_Single.slx / SwingUp_Double.slx
├── run_simulink_models.m       运行两个 LQR 模型并与解析解比对，写 data/simulink_check.txt
├── *.slx                       4 个 Simulink 模型（可独立运行）
├── figs/                       14 张曲线图（PNG，150 dpi）
├── data/                       仿真日志 txt、数据表 csv（*.mat 不入库，可重跑生成）
├── legacy_r2012b/              在 R2012b 上重写的两段式脚本（不依赖 Simulink）
├── tools/make_report.py        用 python-docx 由 figs/ 重建仿真报告 docx
├── tests/verify_repo.py        静态校验（文件、日志数值、修复点、CSV 完整性）
├── 实验一_倒立摆LQR控制_仿真报告.docx   仿真报告
└── LICENSE (MIT)
```

### 环境要求

| 组件 | 用途 | 备注 |
|---|---|---|
| MATLAB + Control System Toolbox | `lqr` / `lsim` / `ctrb` / `obsv` / 频响分析 | 已在 R2026b 验证 |
| Simulink | 运行 / 重建 `.slx` | 4 个模型均用基础库模块 + MATLAB Function |
| Python 3 + `python-docx` | 仅重建报告 docx 时需要 | `tests/verify_repo.py` 不需要任何第三方包 |

---

## 关键结果

### 1. 一级倒立摆（小车 + 单摆）

状态 x = [x, ẋ, φ, φ̇]，Q = diag([5000 0 100 0])，R = 1

- 增益 **K = [−70.7107 −39.0053 116.6972 21.2456]**，闭环极点 −5.2196 ± 1.0444j、−5.9657 ± 5.4814j，N̄ = −70.7107
- 0.2 m 位置阶跃：上升时间 **0.400 s**、超调 **0.00%**、调节时间 **0.920 s**、最大摆角 **0.1371 rad（7.86°）**、最大控制力 **14.142 N**
- 初始偏角 0.1 rad：最大控制力 11.670 N，小车最大偏移 0.0681 m，5 s 后摆角 −1.221e−11 rad
- 2 N / 0.1 s 冲击扰动：最大摆角偏差 **0.0139 rad（0.80°）**，最大控制力 2.497 N
- 全维观测器（极点 [−40 −41 −42 −43]）：t > 0.5 s 后最大观测误差 **5.79e−08**
- 回路裕度（基准权重）：相位裕度 **60.7°**，幅值裕度下限 **−8.7 dB**（上限 ∞），灵敏度峰值 **Ms = 1.00**
- Q/R 对比 6 组（见 `data/single_pendulum_log.txt`）：位置权重 ×4 → 控制力翻倍、摆角变大；角度权重 ×10 → 调节略慢、摆角略小；增大 R → 带宽与控制力下降

### 2. 二级倒立摆（小车 + 双摆）

状态 x = [x, θ₁, θ₂, ẋ, θ̇₁, θ̇₂]，Q = diag([1000 0 0 0 100 100])，R = 1

- 增益 **K = [31.6228 232.0947 −393.5966 33.2472 7.2749 −65.5163]**，最小阻尼比 0.5773，N̄ = 31.6228
- 0.1 m 位置阶跃：上升 **0.760 s**、超调 **5.2%**、调节 **2.560 s**、θ₁ 最大 1.481°、θ₂ 最大 1.047°、|u|max 3.162
- 初始 θ₁ = 3°、θ₂ = −3°：θ₁ 峰值 7.100°、θ₂ 峰值 3.622°、小车偏移 0.1418 m
- 冲击扰动：θ₁ 峰值 0.068°、θ₂ 峰值 0.027°
- 执行器限幅 ±10 m/s²：饱和时间占比 **0.4%**，θ₁ 峰值 7.933°，调节时间 **2.65 s**，仍稳定
- Q/R 对比 4 组（见 `data/double_pendulum_log.txt`）：位置权重 ×2 → 更快但控制力更大；角度权重 ×5 → 更慢但摆幅更小；R = 10 → 控制力下降到一个数量级

### 3. 起摆（Swing-up）

| 项目 | 一级（能量法） | 二级（共振激励） |
|---|---|---|
| 控制器参数 | kE=8, kx=4, kv=2, Fboost=2 N | Aex=8 m/s², ωex=4.5 rad/s, kx=30, kv=15 |
| 限幅 | 起摆 ±10 N / LQR ±15 N | 起摆 ±10 m/s² / LQR ±15 m/s² |
| 切 LQR 条件 | \|φ\|<10° 且 \|φ̇\|<2.5 rad/s | 两角均 <10° 且两角速度均 <3 rad/s |
| 回差（没接住退回起摆） | \|φ\|>22° | 任一角 >25° |
| 起摆时间 t_sw | **6.42 s** | **15.27 s** |
| 最大小车位移 | **0.343 m**（导轨半长 0.4 m） | **0.427 m**（略超 0.4 m，见下） |
| 最大控制量 | 7.01 N | 15.00 m/s²（LQR 接管瞬间饱和） |
| 切换后回到 ±0.5° / ±2° 内 | 0.61 s | 2.12 s |
| 终止状态 | φ = 0.000°, x = 0 | θ₁ = θ₂ = 0.000°, x = 0 |

说明：二级起摆的小车峰值位移 0.427 m 略超 0.4 m 导轨半长，是共振激励起摆在此组参数下的固有特性；把 kx 继续加大（45、60）或减小 Aex 都会导致 35 s 内无法起摆，因此保留该组参数并在报告中如实说明。

### 4. Simulink 与解析解校核（`data/simulink_check.txt`）

| 模型 | 比对量 | 最大偏差 |
|---|---|---|
| 一级稳摆 | x / φ / u | 7.03e−08 m / 2.32e−07 rad / 3.21e−06 N |
| 一级位置阶跃 | x / φ | 1.32e−07 m / 4.24e−07 rad |
| 二级稳摆 | θ₁ / θ₂ / u | 0.00344° / 7.4e−05° / 0.0407 |

起摆模型 `SwingUp_*.slx` 与脚本独立重跑对照：一级 t_first = 6.416 s、max|x| = 0.3426 m、max|u| = 7.007 N；二级 t_first = 15.265 s、max|x| = 0.4265 m、max|u| = 15.000、切换后 2.123 s 回到 ±2°、终态 θ₁ = θ₂ = 0.000°。

---

## 建模时要注意的两处指导书问题

1. **二级倒立摆 A 矩阵列位置**：指导书第 5、6 行把 k₁₂/k₁₃、k₂₂/k₂₃ 写在第 1、2 列（对应状态顺序 [θ₁, θ₂, x, …]）。若按正文定义 x = [x, θ₁, θ₂, ẋ, θ̇₁, θ̇₂]，应放在第 2、3 列；照抄原矩阵会使 θ₂ 不可控，`lqr` 报“存在无法通过 B 镇定的模态”。
2. **观测器增广矩阵**：指导书写作 [A−BK, BK; 0, A−LC]，漏掉 LC·x 与 B·N̄·r 项，照抄会使估计恒为 0。正确形式为 `[A, −BK; LC, A−BK−LC]`、`[BN̄; BN̄]`，极点 = eig(A−BK) ∪ eig(A−LC)。

---

## 本次整理相对原始提交做的修复

| # | 文件 | 问题 | 修复 |
|---|---|---|---|
| 1 | `exp1_single_lqr.m` | 日志“3 s 后摆角”误打印了速度 `x_a(end,2)` | 改为 `x_a(end,3)`（φ） |
| 2 | `exp1_single_lqr.m` | CSV 文件名/字段含逗号未加引号，列错位 | 字符串字段加双引号 `"..."` |
| 3 | `exp1_single_lqr.m` | 幅值裕度上限为 ∞ 时打印数字与文字粘连 | 用 `gmStr` 字符串统一格式化 |
| 4 | `exp1_double_lqr.m` | 限幅工况仿真里 `u2(end)` 未限幅；调节时间索引可能取空 | 对控制量先限幅，`idx` 加空值保护 |
| 5 | `exp1_swingup.m` / `exp1_swingup_double.m` | `t(i_sw+idx)` 可能越界（极端参数下 settle 指标报错） | 索引加 `min(..., numel(t))` 保护 |
| 6 | `build_simulink_models.m` | 同名 `.slx` 已存在时 `new_system` 报错或遮蔽警告 | 新建前先删除旧 `.slx` |
| 7 | `build_swingup_models.m` | 初版把增益/模型系数四舍五入写死，且双摆控制器参数与脚本不一致，导致 `SwingUp_Double.slx` 根本起不了摆 | 改为所有常数由 `exp1_params()` 以 `%.17g` 现场生成；双摆控制器与 `exp1_swingup_double.m` 完全一致（Aex=8, ωex=4.5, kx=30, kv=15, 限位衰减 fac, 限幅 10/15, StopTime 35） |
| 8 | `build_swingup_models.m` / `SwingUp_*.slx` | Simulink 在 RK4 子步内重复采样连续控制器输出，双摆轨迹 9 s 后偏离脚本、错过切换窗口；且模型控制器没有脚本里的回差状态机，切 LQR 后一瞬摆角超 10° 就掉回起摆 | ① 在控制器输出与 Plant 之间加 **Zero-Order Hold（SampleTime 0.001）**，与脚本“每步 F 恒定”一致；② 控制器加 `persistent inlqr` 回差状态机（一级 10°/22°，二级 10°/25°）并显式设 `SystemSampleTime = 0.001`；重建后双摆 15.27 s 起摆、2.12 s 稳摆，与脚本逐项吻合 |
| 9 | `tools/make_report.py` | 原脚本写死旧机器绝对路径 | 改为相对脚本位置推导仓库根目录 `BASE` |

其它：`*.mat`、`slprj/` 等生成物已加入 `.gitignore`；报告 docx 由 `tools/make_report.py` 可重复生成（已实测）。

---

## 与实物实验的衔接

- 把报告表 1 的 K 按顺序填入 `LQR_Control.mdl` 的 LQR Controller 增益模块；二级填入 `L2DIPLQR.mdl` 同类模块。
- 实物调试先小角度、小参考、加限幅；二级建议先把角度增益乘 0.6~0.8 试运行。
- 若实物持续小幅振荡，多为速度/角速度噪声或采样滞后：增大 R 降带宽，或对微分信号滤波。

## 验证

```bash
python3 tests/verify_repo.py     # 纯静态检查，无需 MATLAB
```

检查项：必需文件齐全、无 `slprj` 等生成物入库、日志关键数值与 README 一致、CSV 列数一致、上述 9 处修复点在源码中存在、无明文凭据/本机路径、Simulink 模型为有效 zip 包。

## 许可

MIT © 2026 c (cc1234-stacky)，见 [LICENSE](LICENSE)。报告与图表为仿真实验整理成果，仅供学习参考。