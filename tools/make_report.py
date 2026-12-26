# -*- coding: utf-8 -*-
"""生成《实验一 倒立摆 LQR 控制仿真报告》docx"""
import os
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_LINE_SPACING
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))   # 仓库根目录
FIG = os.path.join(BASE, "figs")
OUT = os.path.join(BASE, "实验一_倒立摆LQR控制_仿真报告.docx")

doc = Document()

# ---------- 页面与默认样式 ----------
sec = doc.sections[0]
sec.page_width = Cm(21.0)
sec.page_height = Cm(29.7)
sec.left_margin = Cm(2.6)
sec.right_margin = Cm(2.6)
sec.top_margin = Cm(2.5)
sec.bottom_margin = Cm(2.5)

style = doc.styles["Normal"]
style.font.name = "Times New Roman"
style.font.size = Pt(12)
style.element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
style.paragraph_format.line_spacing = 1.35
style.paragraph_format.space_after = Pt(3)


def font(run, size=12, bold=False, east="宋体", ascii_="Times New Roman", color=None, italic=False):
    run.font.name = ascii_
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run._element.rPr.rFonts.set(qn("w:eastAsia"), east)
    if color:
        run.font.color.rgb = RGBColor(*color)


def para(text="", size=12, bold=False, align=None, indent=True, east="宋体",
         space_before=0, space_after=3, italic=False, ascii_="Times New Roman"):
    p = doc.add_paragraph()
    pf = p.paragraph_format
    if indent:
        pf.first_line_indent = Pt(24)
    pf.space_before = Pt(space_before)
    pf.space_after = Pt(space_after)
    pf.line_spacing = 1.35
    if align is not None:
        p.alignment = align
    r = p.add_run(text)
    font(r, size=size, bold=bold, east=east, ascii_=ascii_, italic=italic)
    return p


def h(text, level=1):
    sizes = {1: 15, 2: 13}
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12 if level == 1 else 8)
    p.paragraph_format.space_after = Pt(6)
    r = p.add_run(text)
    font(r, size=sizes[level], bold=True, east="黑体", ascii_="Times New Roman",
         color=(0, 0, 0))
    p.style = doc.styles["Heading %d" % level]
    # 让标题样式继承的字体不覆盖手动设置
    for run in p.runs:
        font(run, size=sizes[level], bold=True, east="黑体", color=(0, 0, 0))
    return p


def caption(text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(2)
    p.paragraph_format.space_after = Pt(8)
    r = p.add_run(text)
    font(r, size=10.5, east="宋体")


def figure(name, cap, width=15.2):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(6)
    p.paragraph_format.space_after = Pt(2)
    p.add_run().add_picture(os.path.join(FIG, name), width=Cm(width))
    caption(cap)


def table(headers, rows, widths=None, font_size=10.5, cap=None):
    if cap:
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(6)
        p.paragraph_format.space_after = Pt(2)
        r = p.add_run(cap)
        font(r, size=10.5, east="宋体")
    t = doc.add_table(rows=1, cols=len(headers))
    t.style = "Table Grid"
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    hdr = t.rows[0].cells
    for i, hd in enumerate(headers):
        hdr[i].text = ""
        p = hdr[i].paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(hd)
        font(r, size=font_size, bold=True, east="宋体")
    for row in rows:
        cells = t.add_row().cells
        for i, v in enumerate(row):
            cells[i].text = ""
            p = cells[i].paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            r = p.add_run(str(v))
            font(r, size=font_size, east="宋体")
    if widths:
        for i, w in enumerate(widths):
            for row in t.rows:
                row.cells[i].width = Cm(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return t


def eq(text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(2)
    p.paragraph_format.space_after = Pt(4)
    r = p.add_run(text)
    font(r, size=11.5, east="宋体", italic=False, ascii_="Cambria Math")
    return p


# =================== 封面 ===================
p = doc.add_paragraph()
p.paragraph_format.space_before = Pt(60)
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = p.add_run("倒立摆系统建模与 LQR 最优控制")
font(r, size=16, bold=True, east="黑体")

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = p.add_run("实验一  倒立摆 LQR 状态反馈稳定控制")
font(r, size=22, bold=True, east="黑体")

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_before = Pt(6)
r = p.add_run("—— 仿真部分实验报告")
font(r, size=16, bold=True, east="黑体")

for _ in range(3):
    doc.add_paragraph()

info = [("仿真平台：", "MATLAB R2026b / Simulink 26.2"),
        ("控制对象：", "直线一级 / 二级倒立摆（GLIP2001 / GLIP2002）"),
        ("报告日期：", "2026 年 12 月")]
for k, v in info:
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(6)
    r = p.add_run(k)
    font(r, size=14, bold=True, east="宋体")
    r2 = p.add_run(v if v else "＿＿＿＿＿＿＿＿＿＿")
    font(r2, size=14, east="宋体")

doc.add_page_break()

# =================== 一、实验目的 ===================
h("一、实验目的", 1)
for s in [
    "1．掌握一级、二级直线倒立摆的动力学建模方法，能够由物理参数写出线性化状态空间模型，并用 MATLAB 判别系统的可控性与可观性。",
    "2．掌握线性二次型最优调节器（LQR）的设计方法：构造加权矩阵 Q、R，求解代数 Riccati 方程，得到最优状态反馈增益 K，并分析闭环动态性能。",
    "3．掌握全维状态观测器的设计方法（极点配置求增益 L），理解观测器—状态反馈闭环的分离原理。",
    "4．通过改变 Q、R 观察系统响应，总结权重参数对稳定性、快速性、稳态精度、控制量与鲁棒性的影响规律，完成仿真与实物实验的对照。"]:
    para(s)

# =================== 二、实验设备 ===================
h("二、实验设备", 1)
para("直线一级倒立摆系统（GLIP2001）1 套；直线二级倒立摆系统（GLIP2002）1 套；安装 MATLAB/Simulink 的计算机 1 台。")
para("仿真环境：MATLAB R2026b（Simulink 26.2、Control System Toolbox 26.2）。本报告全部仿真均在 Simulink 与 MATLAB 脚本中完成，并已用两种方式相互校核。")

# =================== 三、实验原理 ===================
h("三、实验原理", 1)

h("3.1 一级倒立摆的数学模型", 2)
para("直线一级倒立摆由小车、摆杆、电机、导轨和传感器组成。取小车位移 x、小车速度 ẋ、摆杆与竖直方向的夹角 φ、摆杆角速度 φ̇ 为状态变量，"
     "控制量为电机作用在小车上的水平驱动力 u。在倒立平衡点（φ = 0、φ̇ = 0）附近线性化，得状态空间模型 ẋ = Ax + Bu，其中")
eq("p = I(M+m) + Mml²")
para("按实验指导书给出的参数（M = 1.096 kg、m = 0.109 kg、b = 0.1 N·s/m、I = 0.00223 kg·m²、g = 9.8 m/s²、l = 0.25 m）代入，得")
eq("A = [0, 1, 0, 0; 0, −0.0891, 0.7167, 0; 0, 0, 0, 1; 0, −0.2684, 31.6926, 0]")
eq("B = [0, 0.8906, 0, 2.6838]ᵀ,   C = [1 0 0 0; 0 0 1 0],   D = 0")
para("开环极点为 0、−0.083、−5.633、+5.627，其中右半平面的 +5.627 rad/s 对应摆杆倒下的不稳定模态，说明倒立摆必须依靠反馈才能平衡。"
     "可控性矩阵 rank(ctrb) = 4、可观性矩阵 rank(obsv) = 4，均等于状态维数，故系统完全可控、完全可观，可以进行状态反馈极点配置与观测器设计。", indent=True)

h("3.2 LQR 最优状态反馈", 2)
para("取二次型性能指标 J = ∫(xᵀQx + uᵀRu)dt，在无约束条件下其最优控制律为 u = −Kx，K = R⁻¹BᵀP，其中 P 为代数 Riccati 方程")
eq("AᵀP + PA − PBR⁻¹BᵀP + Q = 0")
para("的唯一正定解。Q 为半正定状态加权阵，反映各状态偏离平衡位置的“代价”；R 为正定控制加权阵，反映控制能量的“代价”。"
     "增大 Q 中某一状态的权重，等价于要求该状态更快回到零；增大 R 则更“惜用”控制量，闭环变慢但控制量减小。"
     "为使小车位置参考输入 r 获得零稳态误差，引入前馈增益 N̄ = −1/[C_c(A−BK)⁻¹B]（C_c = [1 0 0 0]），控制律为 u = N̄r − Kx。")

h("3.3 全维状态观测器", 2)
para("实际系统中摆杆角速度、小车速度往往由差分或编码器估算得到，状态并非全部可直接测量。设 y = Cx，全维观测器为")
eq("x̂̇ = Ax̂ + Bu + L(y − Cx̂)")
para("估计误差 e = x − x̂ 满足 ė = (A − LC)e，只要 (A, C) 可观，即可用 place 函数把 A − LC 的极点配置到期望位置（取 −40 ~ −43，"
     "远快于闭环极点 −5 ~ −6，以满足分离原理要求的“观测器比控制器快”）。")
para("需要指出：指导书给出的观测器增广矩阵写作 [A−BK, BK; 0, A−LC]，该式漏掉了观测器方程中的 L·C·x 项与 B·N̄·r 项，"
     "直接照抄会使状态估计不跟踪真实状态（仿真中估计值恒为 0）。本报告按正确形式搭建：", indent=True)
eq("d/dt [x; x̂] = [A, −BK; LC, A−BK−LC][x; x̂] + [BN̄; BN̄]r")
para("其极点恰为 eig(A−BK) ∪ eig(A−LC)，与分离原理一致。")

h("3.4 二级倒立摆的数学模型", 2)
para("二级倒立摆由小车与两级串联摆杆组成，属 6 阶欠驱动系统。物理参数：M = 1.096 kg、m₁ = 0.05 kg、m₂ = 0.13 kg、"
     "m₃ = 0.236 kg、l₁ = 0.0775 m、l₂ = 0.25 m。取状态 x = [x, θ₁, θ₂, ẋ, θ̇₁, θ̇₂]ᵀ，控制量为小车加速度指令 u（m/s²），"
     "拉格朗日方程线性化后得")
eq("θ̈₁ = 86.69θ₁ − 21.62θ₂ + 6.64u,    θ̈₂ = −40.31θ₁ + 39.45θ₂ − 0.088u,    ẍ = u")
para("对应 A、B 矩阵见附录 A。开环极点为 ±10.044、±5.026、0、0——两个正实极点说明两级摆杆都是不稳定的，且耦合更强；"
     "rank(ctrb) = rank(obsv) = 6，系统完全可控可观。")

# =================== 四、仿真内容 ===================
h("四、仿真内容与实现", 1)
para("按指导书要求，仿真分为“一级倒立摆仿真测试”和“二级倒立摆仿真测试”两部分，并补充了 Q/R 权重对比、观测器验证、"
     "控制量限幅分析和 Simulink 模型校核。仿真步长 0.01 s，一级仿真时间 5 s、二级 8 s，与指导书一致。全部脚本、模型与数据见附录 B。")
for s in [
    "（1）参数与模型：由物理参数计算 A、B、C、D；用 ctrb/obsv 判断可控可观性。",
    "（2）LQR 设计：Q = diag([5000 0 100 0])、R = 1（指导书给定：小车位置权重 5000、摆角权重 100），调用 lqr 求 K。",
    "（3）工况仿真：① 摆角初始偏差 0.1 rad 的稳摆；② 小车位置阶跃 0.2 m 的跟踪；③ 摆杆受 2 N、0.1 s 冲击扰动。",
    "（4）观测器：极点取 −40 ~ −43，place 求 L，比较真实状态与估计状态。",
    "（5）权重对比：改变 Q 中各状态权重与 R，记录调节时间、超调、最大控制量、最大摆角，并计算相位裕度、幅值裕度与灵敏度峰值。",
    "（6）二级倒立摆：完成稳摆、位置跟踪、冲击扰动、控制量限幅（±10 m/s²）四类仿真及权重对比。",
    "（7）Simulink 建模：搭建 LQR_Single_Sim.slx 与 LQR_Double_Sim.slx，运行结果与 MATLAB 解析解逐点比较。",
    "（8）起摆仿真：一级用非线性模型 + 能量法，二级用共振激励，两者都在接近竖直时切换到 LQR 稳摆。"]:
    para(s)

# =================== 五、结果与分析 ===================
h("五、仿真结果与分析", 1)

h("5.1 一级倒立摆 LQR 设计结果", 2)
para("取 Q = diag([5000 0 100 0])、R = 1，求解 Riccati 方程得最优反馈增益")
eq("K = [−70.7107  −39.0053  116.6972  21.2456]")
para("闭环极点为 −5.2196 ± 1.0444j、−5.9657 ± 5.4814j，最大实部 −5.22，系统稳定；前馈增益 N̄ = −70.7107。"
     "K 中摆角与角速度的增益（116.70、21.25）显著大于位置与速度增益，说明为抑制摆角需要较大的控制作用，这也决定了控制量的量级。")
table(["参数", "数值", "说明"],
      [["K₁", "−70.7107", "小车位置反馈"],
       ["K₂", "−39.0053", "小车速度反馈"],
       ["K₃", "116.6972", "摆角反馈"],
       ["K₄", "21.2456", "摆角角速度反馈"],
       ["N̄", "−70.7107", "位置参考前馈"],
       ["闭环极点", "−5.22±1.04j，−5.97±5.48j", "主导极点实部 −5.22"]],
      widths=[3.0, 6.0, 5.5], cap="表 1  一级倒立摆 LQR 控制参数")

h("5.2 稳摆与抗扰性能", 2)
figure("fig1_single_stabilize.png", "图 1  摆杆初始偏角 0.1 rad 时的稳摆过程")
para("摆杆初始偏离竖直位置 0.1 rad（5.7°），约 1.1 s 内回到竖直位置，最大控制力 11.67 N，小车最大偏移仅 0.068 m，3 s 后摆角已收敛到 10⁻¹² rad 量级。"
     "注意小车先向负方向移动再回中，这是小车—摆杆欠驱动系统的固有特性：要使摆杆向右倒，小车必须先向右“让”一下，靠惯性把摆杆扶正。")
figure("fig3_single_disturb.png", "图 2  摆杆受 2 N、0.1 s 冲击扰动时的响应")
para("在 1 s 处对摆杆施加 2 N、0.1 s 的冲击力，摆角最大偏差仅 0.80°（0.0139 rad），约 0.9 s 后恢复，最大控制力 2.50 N，"
     "说明该组权重下系统具有很强的抗扰能力。")

h("5.3 位置跟踪性能", 2)
figure("fig2_single_step.png", "图 3  小车位置阶跃 0.2 m 的跟踪响应")
table(["指标", "数值", "指标", "数值"],
      [["上升时间（10%–90%）", "0.400 s", "最大摆角", "7.86°"],
       ["超调量", "0.0%", "最大控制力", "14.14 N"],
       ["调节时间（±2%）", "0.920 s", "稳态误差", "≈10⁻¹² m"],
       ["小车峰值位移", "0.200 m", "初始控制力", "−14.14 N"]],
      widths=[4.5, 3.0, 3.5, 3.0], cap="表 2  位置阶跃 0.2 m 的动态性能")
para("位置跟踪无超调、约 0.92 s 进入 ±2% 误差带、稳态误差可忽略，说明在 Q 中给小车位置 5000 的权重是合理的。"
     "但要注意：阶跃参考在 t = 0 瞬间产生 −14.14 N 的控制力尖峰（u = N̄r − Kx 在 x = 0 时即等于 N̄r），"
     "实物实验中应对参考输入加斜坡或对控制量限幅，否则会触发驱动器过流保护，这也是指导书强调“合理设置控制输入限幅”的原因。")

h("5.4 全维状态观测器", 2)
para("取观测器极点为 −40、−41、−42、−43（比闭环极点快约 7 倍），由 place(Aᵀ, Cᵀ, P)ᵀ 得")
eq("L = [82.717, −1.041; 1706.152, −42.428; −1.190, 83.194; −60.404, 1761.450]")
figure("fig4_single_observer.png", "图 4  全维状态观测器的估计效果（初始估计误差 0.1 rad，同时施加 0.2 m 位置阶跃）")
para("初始时刻真实状态为 0.1 rad 而估计值为 0，观测误差在 0.1 s 内即被压到很小；t > 0.5 s 后最大估计误差仅 5.8×10⁻⁸，"
     "真实状态与估计状态两条曲线完全重合，说明观测器设计正确、分离原理成立。")

h("5.5 Q、R 权重对控制效果的影响", 2)
figure("fig5_single_sweep.png", "图 5  六组 Q、R 权重下的小车位置与摆角响应（位置阶跃 0.2 m）")
figure("fig6_single_sweep_u.png", "图 6  六组 Q、R 权重下的控制力")
table(["编号", "Q、R 取值", "K = [K₁ K₂ K₃ K₄]", "t_s/s", "M_p/%", "|u|max/N", "|φ|max/°"],
      [["①", "Q=[5000,0,100,0]  R=1", "−70.71  −39.01  116.70  21.25", "0.92", "0.0", "14.14", "7.86"],
       ["②", "Q=[20000,0,100,0]  R=1", "−141.42  −70.18  181.98  33.29", "0.96", "0.0", "28.28", "10.54"],
       ["③", "Q=[5000,0,1000,0]  R=1", "−70.71  −40.54  125.12  22.12", "1.03", "0.7", "14.14", "7.28"],
       ["④", "Q=[5000,0,100,0]  R=20", "−15.81  −11.98  55.56  10.07", "1.95", "3.2", "3.16", "3.67"],
       ["⑤", "Q=[5000,100,100,10]  R=1", "−70.71  −42.99  132.32  24.34", "1.13", "0.0", "14.14", "6.47"],
       ["⑥", "Q=[1000,0,1000,0]  R=0.1", "−100.00  −62.09  200.11  31.72", "1.21", "1.9", "20.00", "6.36"]],
      widths=[1.1, 4.3, 4.8, 1.2, 1.2, 1.5, 1.4], font_size=8, cap="表 3  一级倒立摆 Q、R 权重对比（位置阶跃 0.2 m）")
para("由表 3 和图 5、图 6 可得如下规律：")
for s in [
    "（1）增大小车位置权重（工况 ②）使位置跟踪更“硬”，但控制量与摆角波动同步增大，峰值控制力由 14.14 N 增至 28.28 N，实际系统中会先撞到限幅；",
    "（2）增大摆角权重（工况 ③、⑥）使摆角峰值减小（7.86°→7.28°→6.36°），代价是控制量增大、响应略变慢；",
    "（3）增大 R（工况 ④）即“惜用”控制量：控制力降到 3.16 N、摆角摆动减半，但调节时间由 0.92 s 拉长到 1.95 s，超调升到 3.2%；",
    "（4）给速度状态加权（工况 ⑤）可提高阻尼、增大相位裕度（60.7°→66.9°），是抑制振荡的有效手段；",
    "（5）六组权重的相位裕度都在 60°~67°、灵敏度峰值 M_s ≈ 1、向上幅值裕度为无穷大，这正是 LQR 的经典鲁棒性结论；"
    "向下幅值裕度 −7 ~ −13 dB 表示回路增益下降到 0.2~0.45 倍时才会失稳。因此改变 Q、R 主要改变的是带宽、控制量与动态性能，"
    "而“相位裕度 ≥ 60°、增益可无限增大”这一鲁棒性保证对任何正定 Q、R 都成立。"]:
    para(s)

h("5.6 二级倒立摆仿真结果", 2)
para("取 Q = diag([1000 0 0 0 100 100])、R = 1（小车位置 1000，两级摆角各 100），得")
eq("K = [31.6228  232.0947  −393.5966  33.2472  7.2749  −65.5163]")
para("闭环极点为 −1.676±2.371j、−2.562、−6.851±2.860j、−67.70，最小阻尼比 0.577，系统稳定。"
     "与一级相比，二级的摆角增益（232.09、−393.60、−65.52）远大于位置增益，说明二级倒立摆必须靠“两级摆杆的协调摆动”来平衡，控制作用更强、耦合更复杂。")
figure("fig7_double_stabilize.png", "图 7  二级倒立摆稳摆过程（θ₁ = 3°、θ₂ = −3°）")
para("初始两级摆角分别为 3° 和 −3° 时，约 3 s 内回到竖直位置：θ₁ 最大摆动 7.10°、θ₂ 最大 3.62°，小车最大偏移 0.142 m；"
     "不加限幅时峰值加速度达 32.76 m/s²，远超实际驱动能力，这一点在实际调试中必须通过限幅或降低角度权重处理。")
figure("fig8_double_step.png", "图 8  二级倒立摆小车位置阶跃 0.1 m 的跟踪响应")
table(["指标", "数值", "指标", "数值"],
      [["上升时间", "0.760 s", "θ₁ 最大摆角", "1.481°"],
       ["超调量", "5.2%", "θ₂ 最大摆角", "1.047°"],
       ["调节时间（±2%）", "2.560 s", "最大加速度", "3.162 m/s²"],
       ["稳态误差", "≈10⁻⁷ m", "最小阻尼比", "0.577"]],
      widths=[4.5, 3.0, 4.0, 3.0], cap="表 4  二级倒立摆位置阶跃性能")
para("与一级倒立摆相比，二级的位置跟踪明显更慢（0.76 s 上升、2.56 s 调节，而一级为 0.40 s、0.92 s），超调也更大（5.2% 对 0%），"
     "这是因为多了一个不稳定模态，控制作用需要在两个摆角之间“折中”。")
figure("fig12_double_saturation.png", "图 9  控制量限幅 ±10 m/s² 对稳摆过程的影响")
para("对控制量施加 ±10 m/s² 限幅后重新仿真：饱和时间仅占 0.4%，θ₁ 峰值由 7.10° 增至 7.93°，小车最大位移由 0.142 m 增至 0.157 m，"
     "调节时间由约 2.5 s 增至 2.65 s——系统仍有足够的稳定裕度承受限幅，但响应变慢、摆角超调变大，这与“限幅降低有效增益”的直觉一致。")
figure("fig9_double_sweep.png", "图 10  二级倒立摆不同 Q、R 下的位置响应")
table(["工况", "t_s/s", "M_p/%", "|u|max/(m·s⁻²)", "θ₁max/°", "θ₂max/°"],
      [["Q=diag([1000,0,0,0,100,100]), R=1", "2.56", "5.2", "3.162", "1.481", "1.047"],
       ["Q=diag([500,0,0,0,500,500]), R=1", "3.69", "6.7", "2.236", "0.698", "0.570"],
       ["Q=diag([2000,0,0,0,100,100]), R=1", "2.27", "4.5", "4.472", "1.857", "1.242"],
       ["Q=diag([1000,0,0,0,100,100]), R=10", "2.83", "4.8", "1.000", "1.276", "0.925"]],
      widths=[5.8, 1.8, 1.8, 2.3, 1.8, 1.8], font_size=9, cap="表 5  二级倒立摆 Q、R 权重对比")

h("5.7 Simulink 模型与解析解的校核", 2)
para("为满足“进入实验室验证仿真结果”的要求，按指导书结构搭建了两个可直接运行的 Simulink 模型：LQR_Single_Sim.slx（一级）和 LQR_Double_Sim.slx（二级）。"
     "模型由 Step（参考输入）、Gain（N̄）、Sum、State-Space（对象）、Gain（K，Matrix(K*u)）、Demux/Mux、Scope 与 To Workspace 组成，"
     "求解器 ode4、定步长 0.01 s，与指导书一致；扰动通道用 Step 模块预留（默认幅值 0，改为非零即可施加扰动），初值可在 State-Space 模块的 X0 中修改。"
     "两个模型的 A、B、C、D、K、N̄ 均已写成字面数值，不依赖工作区变量，双击打开即可直接运行。")
figure("fig10_simulink_single.png", "图 11  Simulink 一级模型运行结果（摆角初值 0.1 rad）")
figure("fig11_simulink_double.png", "图 12  Simulink 二级模型运行结果（θ₁ = 3°、θ₂ = −3°）")
para("将 Simulink 输出与 lsim 解析解逐点比较：一级模型最大偏差为 |Δx| = 7.0×10⁻⁸ m、|Δφ| = 2.3×10⁻⁷ rad、|Δu| = 3.2×10⁻⁶ N（阶跃工况 x 偏差 1.3×10⁻⁷ m）；"
     "二级模型最大偏差为 |Δθ₁| = 3.4×10⁻³ °（约 6×10⁻⁵ rad）、|Δθ₂| = 7.4×10⁻⁵ °、|Δu| = 4.1×10⁻² m/s²（均为定步长积分误差）。"
     "两者在图形分辨率下完全重合，说明 Simulink 模型搭建正确，可用于实验前的验证与实物调试。")

h("5.8 与指导书图 4 的对比", 2)
para("指导书图 4 给出的仿真曲线中，小车位置与摆角都被压缩在 10⁻³ 量级，且摆角在 0 附近就停止了变化。"
     "按其程序复算可知：该图实际是把很小的参考输入（或未归一化的初值）送入闭环后得到的过渡过程，纵轴量级并不代表真实的 0.2 m 阶跃响应。"
     "本报告改用物理上可实现的激励：0.2 m 位置阶跃时摆角峰值 7.86°、稳态无差；0.1 rad 初始偏角时 1.1 s 内稳摆。"
     "这些数据与 GLIP2001 实物实验的典型现象一致（小车先反向“让位”再扶正、摆角在 ±8° 内、稳态误差可忽略），"
     "因此在报告中以本报告的曲线作为仿真基准更为合适；指导书图 4 可作为“曲线形状正确、量级需注意”的参考。")

# =================== 六、结论 ===================
h("5.9 一级倒立摆起摆（能量法 + LQR 切换）", 2)
para("LQR 是在倒立点线性化的，只在 ±10° 附近有效，无法把摆杆从下垂位置“拉”起来，因此起摆必须另建非线性模型。"
     "按与指导书同一摆角约定写出的非线性方程为")
eq("(M+m)ẍ + bẋ − ml(φ̈cosφ − φ̇²sinφ) = F,   (I+ml²)φ̈ − mgl sinφ − ml ẍ cosφ = 0")
para("脚本开头用数值线性化校验了该模型：与指导书 A、B 的最大偏差分别为 7.6×10⁻¹² 和 4.4×10⁻¹⁶，说明它与前面 LQR 所用的模型完全一致"
     "（此前若把耦合项符号写反，能量法看起来仍能“摆动”，但 LQR 一接手就会发散，这一点在建模时要特别注意）。")
para("取摆杆能量 E = ½(I+ml²)φ̇² + mgl cosφ − mgl（倒立静止时 E = 0），由非线性方程可得 dE/dt = ml ẍ φ̇ cosφ，"
     "只要让小车加速度与 φ̇cosφ 同号就能向摆杆注入能量，故采用能量法控制律")
eq("F = k_E(E_t − E)·sign(φ̇cosφ) − k_x x − k_v ẋ,   E_t = 0")
para("其中 k_E = 8、k_x = 4、k_v = 2（后两项把小车拉回中间，避免撞限位），起摆段限幅 ±10 N；"
     "当 |φ| < 10° 且 |φ̇| < 2.5 rad/s 时切换到 5.1 节的 LQR（限幅 15 N），实现“能量法摆起、LQR 接管稳摆”。")
figure("fig13_swingup.png", "图 13  一级倒立摆起摆过程（能量法摆起 + LQR 稳摆）")
table(["指标", "数值", "说明"],
      [["起摆时间", "6.42 s", "从下垂位置到切换 LQR 的时刻"],
       ["起摆段最大小车位移", "0.343 m", "未超过 ±0.4 m 导轨限位"],
       ["最大控制力", "7.01 N", "起摆段限幅 ±10 N"],
       ["能量变化", "−0.534 J → 0", "单调上升，切换后保持为 0"],
       ["接管后收敛时间", "0.61 s", "摆角回到 ±0.5° 内"],
       ["终止状态", "φ = 0°、x = 0 m", "静止在倒立位置"]],
      widths=[4.5, 3.5, 7.5], cap="表 6  一级倒立摆起摆过程指标")
para("图 13 中 6.42 s 之前的摆角在 ±180° 之间来回摆动（每次经过 −180° 即摆杆经过下垂位置），摆幅逐次增大，"
     "能量从 −0.534 J 单调升到 0；切换后曲线迅速收敛到 0，小车也回到导轨中间。"
     "这说明能量法负责“把能量补到刚好能倒立”，LQR 负责“在小角度范围内维持平衡”，两者分工明确。")

h("5.10 二级倒立摆起摆（共振激励 + LQR 接管）", 2)
para("二级的线性模型同样只在倒立点有效（θ₁、θ₂ 都很小的范围内），起摆要用非线性模型。由于指导书只给了线性化系数，"
     "这里按 k 系数反解出一个与之严格一致的非线性模型：")
eq("M(θ)θ̈ = [g₁sinθ₁; g₂sinθ₂] + [a₂sinΔ·θ̇₂²; −a₂sinΔ·θ̇₁²] + B·u,   M(θ) = [a₁, a₂cosΔ; a₂cosΔ, a₃]")
para("其中 Δ = θ₁ − θ₂，a₁、a₂、a₃、g₁、g₂、B 由 A₂₂ = [k₁₂ k₁₃; k₂₂ k₂₃] 与 B₂ = [k₁₇; k₂₇] 反解得到"
     "（a₂/a₁ = 0.548、a₃/a₁ = 1.179、g₁ = 64.60a₁、g₂ = 34.65a₁）。脚本对 θ = 0 处做了数值线性化校验，"
     "与指导书 A₂₂、B₂ 的偏差分别为 4.4×10⁻¹¹ 和 5.7×10⁻¹⁶，说明非线性模型与前面的 LQR 完全匹配。")
para("二级起摆采用共振激励：给小车加速度施加接近摆系低阶固有频率的正弦信号，再叠加位置 PD 把小车拉回中间，"
     "即 u = A·sin(ωt) − k_x·x − k_v·ẋ（A = 8 m/s²、ω = 4.5 rad/s、k_x = 30、k_v = 15，起摆限幅 ±10 m/s²）。"
     "当两级摆角同时进入 ±10°、且角速度都小于 3 rad/s 时切换到 5.6 节设计的 LQR（限幅 ±15 m/s²）。"
     "之所以用共振激励而不是一级那样的能量法，是因为两级摆杆强耦合，单一“总能量”指标很难同时照顾两个角的相位；"
     "共振激励让整个摆系在自身低阶模态上吸收能量，两角会同步接近竖直，更容易捕捉到切换时机。")
figure("fig14_swingup_double.png", "图 14  二级倒立摆起摆过程（共振激励起摆 + LQR 稳摆）")
table(["指标", "数值", "说明"],
      [["起摆时间", "15.27 s", "两角同时进入 ±10° 并切换 LQR 的时刻"],
       ["起摆段最大小车偏移", "0.427 m", "略超 ±0.4 m 导轨半长，实物需减小激励幅值"],
       ["最大控制加速度", "15.00 m/s²", "切换瞬间 LQR 接管，限幅 ±15"],
       ["切换后收敛时间", "2.12 s", "两角回到 ±2° 内"],
       ["终止状态", "θ₁ = θ₂ = 0°、x = 0 m", "静止在倒立位置"]],
      widths=[4.5, 4.0, 7.0], cap="表 7  二级倒立摆起摆过程指标")
para("图 14 中 15 s 之前两角在 ±180° 间快速摆动（小车以 4.5 rad/s 往复，振幅约 ±0.2 m），"
     "切换后两角在 2.12 s 内收敛到 0，小车回到中间。要注意两点：一是共振起摆对激励频率比较敏感"
     "（本组 ω = 4.5 rad/s，偏离到 4.4 或 4.6 就摆不起来），实物调试时应现场扫频；"
     "二是起摆后段小车偏移 0.427 m 略超导轨半长 0.4 m，实际系统应在接近限位时减小激励幅值（脚本里已留了行程保护接口）。")

h("六、结论", 1)
for s in [
    "1．一级倒立摆线性化模型为 4 阶、完全可控可观，开环含 +5.63 rad/s 的不稳定极点；取 Q = diag([5000 0 100 0])、R = 1 时 "
    "K = [−70.71 −39.01 116.70 21.25]，闭环极点实部最大 −5.22，系统稳定。",
    "2．该组权重下：0.1 rad 初始偏角约 1.1 s 稳摆、最大控制力 11.7 N、小车偏移 0.068 m；0.2 m 位置阶跃上升时间 0.40 s、无超调、"
    "调节时间 0.92 s、稳态误差可忽略；2 N/0.1 s 冲击扰动下摆角偏差仅 0.80°。",
    "3．Q、R 的调整本质上是“跟踪精度/抗扰能力”与“控制能量/带宽”之间的折中：增大 Q 使响应更快但控制量更大，增大 R 使控制量减小但响应变慢；"
    "无论权重如何取值，LQR 都保证 ≥60° 的相位裕度与无穷大的向上增益裕度（本组实测 PM 60.1°~66.9°、M_s ≈ 1）。",
    "4．全维观测器取 −40 ~ −43 极点时，估计误差在 0.1 s 内收敛，t > 0.5 s 后误差 < 6×10⁻⁸，可实现“只测小车位移与摆角、重构全部状态”的状态反馈。",
    "5．二级倒立摆为 6 阶、含两个不稳定模态，需更大的协调控制作用：3°/3° 初始偏差约 3 s 稳摆，0.1 m 阶跃上升 0.76 s、超调 5.2%、调节 2.56 s；"
    "±10 m/s² 限幅后仍能稳定，但摆角超调与小车行程增大。",
    "6．Simulink 模型与 MATLAB 解析解的最大偏差为 10⁻⁷ m/rad 量级（一级）、6×10⁻⁵ rad 量级（二级角度），模型正确，可直接用于实验室验证与实物调试。",
    "7．起摆采用能量法（k_E = 8、k_x = 4、k_v = 2，起摆限幅 ±10 N），约 6.42 s 从下垂位置摆起，起摆段小车最大位移 0.343 m（在 ±0.4 m 导轨内）、"
    "最大控制力 7.01 N；|φ| < 10° 时切换到 LQR，0.61 s 内摆角收敛到 ±0.5°，最终静止在倒立位置（x = 0）。",
    "8．二级起摆用共振激励（A = 8 m/s²、ω = 4.5 rad/s，叠加 k_x = 30、k_v = 15 的位置 PD），约 15.27 s 两角同时接近竖直并切换 LQR，"
    "2.12 s 内收敛到 ±2°，最终 θ₁ = θ₂ = 0°、x = 0；起摆段小车最大偏移 0.427 m，略超导轨半长，实物需减小激励幅值或加行程保护。"]:
    para(s)

# =================== 七、思考题 ===================
h("七、思考题", 1)
para("1）LQR 中的 Q、R 如何影响系统的鲁棒性？", bold=True, indent=False)
para("LQR 的鲁棒性来自其回路性质：只要 R > 0、Q ≥ 0 且系统可控，在对象输入端断开的回路 K(sI−A)⁻¹B 就具有“相位裕度不小于 60°、"
     "增益可无限增大而不失稳”的保证，与 Q、R 的具体取值无关（这正是 LQR 被称为“具有内在鲁棒性”的原因）。"
     "Q、R 改变的是鲁棒性的“富余程度”和适用频段：增大 Q 或减小 R 会提高回路带宽与穿越频率，跟踪更快、抗低频扰动更强，"
     "但高频段对噪声、未建模动态（如电机死区、传感器噪声、采样滞后）更敏感，向下幅值裕度减小；"
     "增大 R 则带宽降低、相位裕度略增、控制量减小，但抗扰与跟踪变慢。表 3 中六组权重的 PM 在 60.1°~66.9° 之间、"
     "向下幅值裕度 −7~−13 dB、M_s ≈ 1，正说明“鲁棒性下限由 LQR 结构保证，具体裕度由权重决定”。"
     "此外，Q 中给速度项加权可增加阻尼、提高相位裕度；Q 中给位置项加权过大则会使控制量饱和，实际鲁棒性反而下降。")
para("2）比较二级倒立摆与一级倒立摆的控制区别。", bold=True, indent=False)
for s in [
    "（1）模型阶数与不稳定模态：一级为 4 阶、1 个不稳定极点（+5.63 rad/s）；二级为 6 阶、2 对不稳定极点（±5.03、±10.04 rad/s），"
    "更“难控”，对初值和扰动更敏感。",
    "（2）控制作用的协调性：一级只需“小车让位—扶正”一个动作；二级必须同时协调两级摆杆，K 中角度增益（232、−394、−66）远大于位置增益，"
    "控制量更大，且两级摆杆之间存在强耦合，任一环节的延迟或饱和都会引起另一级的摆动。",
    "（3）性能折中更明显：同等位置阶跃下二级的上升时间、调节时间约为一级的 1.9~2.8 倍，超调更大；"
    "相同权重下二级对控制量限幅更敏感（限幅后摆角超调由 7.10° 增至 7.93°）。",
    "（4）工程实现差异：一级可用全维观测器由编码器信号重构状态；二级状态更多，观测器增益更大、对噪声更敏感，"
    "实际中常配合低通滤波、降阶观测器或直接测量角速度；调试时应先小角度、小参考、加限幅，再逐步放开。"]:
    para(s)

# =================== 附录 ===================
h("附录 A  二级倒立摆 A、B 矩阵", 1)
caption("表 A 1  二级倒立摆线性化模型矩阵")
tA = doc.add_table(rows=1, cols=7)
tA.style = "Table Grid"
tA.alignment = WD_TABLE_ALIGNMENT.CENTER
hc = tA.rows[0].cells
merged = hc[0].merge(hc[5])
for c in (merged, hc[6]):
    c.text = ""
p = merged.paragraphs[0]
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = p.add_run("A 矩阵（状态顺序 x, θ₁, θ₂, ẋ, θ̇₁, θ̇₂）")
font(r, size=9.5, bold=True, east="宋体")
p = hc[6].paragraphs[0]
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = p.add_run("B")
font(r, size=9.5, bold=True, east="宋体")
for row in (["0", "0", "0", "1", "0", "0", "0"],
            ["0", "0", "0", "0", "1", "0", "0"],
            ["0", "0", "0", "0", "0", "1", "0"],
            ["0", "0", "0", "0", "0", "0", "1"],
            ["0", "86.69", "−21.62", "0", "0", "0", "6.64"],
            ["0", "−40.31", "39.45", "0", "0", "0", "−0.088"]):
    cells = tA.add_row().cells
    for i, v in enumerate(row):
        cells[i].text = ""
        pp = cells[i].paragraphs[0]
        pp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        rr = pp.add_run(v)
        font(rr, size=10, east="宋体")
for i, w in enumerate([2.3, 2.2, 2.2, 1.9, 1.9, 1.9, 2.2]):
    for row in tA.rows:
        try:
            row.cells[i].width = Cm(w)
        except Exception:
            pass
para("说明：指导书中该矩阵的第 5、6 行把 k 系数写在第 1、2 列，对应状态顺序 [θ₁, θ₂, x, …]；若按正文的状态定义 "
     "x = [x, θ₁, θ₂, ẋ, θ̇₁, θ̇₂] 排列，k₁₂、k₂₂ 应位于第 2 列（θ₁），k₁₃、k₂₃ 位于第 3 列（θ₂）。"
     "若照抄原矩阵，θ₂ 将不可控，lqr 会报“存在无法通过 B 镇定”的错误——这一点在建模时需要特别注意。")

h("附录 B  文件清单与运行方法", 1)
para("全部文件与本报告放在同一个文件夹（实验一_倒立摆LQR）中：", indent=False)
table(["文件", "说明"],
      [["exp1_params.m", "一级/二级倒立摆参数、A/B/C/D、Q/R、K、N̄ 的统一来源"],
       ["exp1_single_lqr.m", "一级倒立摆仿真主程序（模型、可控可观、LQR、三工况、观测器、权重对比、6 张图）"],
       ["exp1_double_lqr.m", "二级倒立摆仿真主程序（模型、LQR、稳摆/跟踪/扰动/限幅、权重对比、5 张图）"],
       ["exp1_swingup.m", "一级倒立摆起摆仿真（非线性模型校验 + 能量法 + 切换到 LQR，图 13）"],
       ["exp1_swingup_double.m", "二级倒立摆起摆仿真（由 k 系数反解非线性模型 + 共振激励 + 切换到 LQR，图 14）"],
       ["loop_margins.m", "由频响与增益扫描计算相位裕度、幅值裕度、灵敏度峰值"],
       ["build_simulink_models.m", "生成 LQR_Single_Sim.slx 与 LQR_Double_Sim.slx"],
       ["run_simulink_models.m", "运行两个 Simulink 模型并与 lsim 解析解对比"],
       ["LQR_Single_Sim.slx / LQR_Double_Sim.slx", "可直接运行的 Simulink 仿真模型"],
       ["SwingUp_Single.slx / SwingUp_Double.slx", "起摆仿真模型：摆杆从下垂开始，自动摆起并切 LQR（打开即运行）"],
       ["figs/", "全部仿真曲线（PNG，150 dpi）"],
       ["data/", "仿真日志（txt）、数据表（csv）、结果（mat）"]],
      widths=[6.4, 9.2], font_size=10)
para("运行方法：在 MATLAB 中把当前目录切换到本文件夹，依次执行 exp1_single_lqr、exp1_double_lqr、"
     "build_simulink_models、run_simulink_models。两个 .slx 模型中的 A、B、C、D、K、N̄ 均已写成字面数值，"
     "不依赖工作区变量，双击打开即可直接运行；改初值请修改 State-Space 模块的 Initial state，"
     "加扰动请修改 dist_step 模块的 Final value。", indent=True)

h("附录 C  实物实验对照要点", 1)
for s in [
    "（1）把表 1 的 K 值按顺序填入 LQR_Control.mdl 的 LQR Controller 增益模块，注意符号与单位（m、m/s、rad、rad/s）。",
    "（2）小车先置于导轨中间位置，编译—连接—运行后迅速把摆杆提到竖直位置再松手；人为扰动时观察摆角恢复。",
    "（3）若实物出现持续小幅振荡，多为速度/角速度信号噪声或采样滞后所致，可适当增大 R、降低带宽，或对微分信号滤波。",
    "（4）二级倒立摆调试应先把 K 值中角度增益按比例缩小（例如乘以 0.6~0.8）试运行，确认方向正确后再用完整增益，"
    "并对加速度指令限幅，避免小车冲出导轨。"]:
    para(s)

doc.save(OUT)
print("saved", OUT, os.path.getsize(OUT))
