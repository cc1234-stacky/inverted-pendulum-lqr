%% exp1_single_lqr.m  --  实验一 一级倒立摆 LQR 仿真（按实验指导书）
% 状态向量 x = [x, x_dot, phi, phi_dot]  (小车位移 m, 速度 m/s, 摆角 rad, 角速度 rad/s)
clear; clc; close all;
outdir = fullfile(pwd, 'figs');   if ~exist(outdir,'dir'), mkdir(outdir); end
datadir = fullfile(pwd, 'data');  if ~exist(datadir,'dir'), mkdir(datadir); end
if ispc
    set(groot,'defaultAxesFontName','SimHei');
end
set(groot,'defaultAxesFontSize',11);
set(groot,'defaultLineLineWidth',1.6);
% 强制浅色绘图（本机 MATLAB 默认按深色主题渲染导出图）
set(groot,'defaultAxesColor','w','defaultAxesXColor','k','defaultAxesYColor','k', ...
    'defaultAxesGridColor',[0.15 0.15 0.15],'defaultTextColor','k', ...
    'defaultLegendTextColor','k','defaultLegendColor','w');

fid = fopen(fullfile(datadir,'single_pendulum_log.txt'),'w','n','UTF-8');

%% ---------------- 1. 模型参数（指导书） ----------------
M = 1.096;      % 小车质量 kg
m = 0.109;      % 摆杆质量 kg
b = 0.1;        % 小车摩擦系数 N/(m/s)
I = 0.00223;    % 摆杆转动惯量 kg*m^2
g = 9.8;        % 重力加速度
l = 0.25;       % 摆杆质心到转轴距离 m

p = I*(M+m) + M*m*l^2;

A = [0, 1,                        0,                        0;
     0, -(I+m*l^2)*b/p,  (m^2*g*l^2)/p,                    0;
     0, 0,                        0,                        1;
     0, -(m*l*b)/p,      m*g*l*(M+m)/p,                     0];
B = [0; (I+m*l^2)/p; 0; m*l/p];
C = [1 0 0 0; 0 0 1 0];
D = [0; 0];

sys = ss(A,B,C,D);

fprintf(fid,'==== 一级倒立摆状态空间模型 ====\n');
fprintf(fid,'A =\n'); fprintf(fid,'%12.6f %12.6f %12.6f %12.6f\n', A');
fprintf(fid,'B = [%.6f %.6f %.6f %.6f]^T\n', B);
fprintf(fid,'C =\n'); fprintf(fid,'%12.6f %12.6f %12.6f %12.6f\n', C');
fprintf(fid,'开环极点: %s\n', mat2str(eig(A)',6));

%% ---------------- 2. 可控性 / 可观性 ----------------
co = ctrb(sys);  rco = rank(co);
ob = obsv(sys);  rob = rank(ob);
fprintf(fid,'\n==== 可控可观性 ====\n');
fprintf(fid,'ctrb 矩阵 %dx%d, rank = %d  (状态数 n = %d) -> 可控: %d\n', size(co,1),size(co,2), rco, size(A,1), rco==size(A,1));
fprintf(fid,'obsv 矩阵 %dx%d, rank = %d  (状态数 n = %d) -> 可观: %d\n', size(ob,1),size(ob,2), rob, size(A,1), rob==size(A,1));

%% ---------------- 3. LQR 设计 ----------------
Q = diag([5000 0 100 0]);   % 小车位置权重 5000, 摆角权重 100
R = 1;
[K, S, e_cl] = lqr(A,B,Q,R);
fprintf(fid,'\n==== LQR (Q=diag([5000 0 100 0]), R=1) ====\n');
fprintf(fid,'K = [%.4f %.4f %.4f %.4f]\n', K);
fprintf(fid,'闭环极点: %s\n', mat2str(sort(e_cl),5));
fprintf(fid,'最大实部 = %.4f\n', max(real(e_cl)));

Cc = [1 0 0 0];
Nbar = -1/(Cc*((A-B*K)\B));
fprintf(fid,'Nbar = %.6f\n', Nbar);

Acl = A - B*K; Bcl = B*Nbar;
syscl = ss(Acl, Bcl, C, D);   % 位置参考 r -> [x, phi]

%% ---------------- 4. 仿真工况 ----------------
dt = 0.01; t = (0:dt:5)';
res = struct();

% (a) 摆角初始偏差 0.1 rad 的稳摆调节
x0 = [0; 0; 0.1; 0];
[~, t_a, x_a] = lsim(syscl, zeros(size(t)), t, x0);
u_a = -(x_a*K');
res.ic = struct('t',t_a,'x',x_a,'u',u_a);

% (b) 小车位置阶跃 0.2 m
r_b = 0.2*ones(size(t));
res.step_track = sim_case(Acl,Bcl,C,D,t,r_b,zeros(4,1),K,Nbar);

% (c) 等效冲击扰动（1.0~1.1 s 处 2 N 脉冲，叠加于小车驱动力输入通道 B）
d = zeros(size(t)); d(t>=1 & t<1.1) = 2;
res.dist = sim_dist(A,B,C,D,K,t,d,zeros(4,1));

m1 = step_metrics(t, res.step_track.x(:,1), 0.2, 0.004);
fprintf(fid,'\n==== 工况(b) 位置阶跃 0.2 m 指标 ====\n');
fprintf(fid,'上升时间(10-90%%) = %.3f s, 超调量 = %.2f%%, 调节时间(2%%)=%.3f s, 稳态误差=%.4g m\n', ...
        m1.tr, m1.Mp, m1.ts, m1.ess);
fprintf(fid,'最大摆角 = %.4f rad (%.2f deg), 最大控制力 = %.3f N, 峰值小车位移 = %.4f m\n', ...
        max(abs(res.step_track.x(:,3))), max(abs(res.step_track.x(:,3)))*180/pi, ...
        max(abs(res.step_track.u)), max(abs(res.step_track.x(:,1))));
fprintf(fid,'\n==== 工况(a) 初始 0.1 rad 稳摆 ====\n');
fprintf(fid,'最大控制力 = %.3f N, 小车最大偏移 = %.4f m, 5 s 后摆角 = %.3e rad\n', ...
        max(abs(u_a)), max(abs(x_a(:,1))), x_a(end,3));
fprintf(fid,'\n==== 工况(c) 冲击扰动 ====\n');
fprintf(fid,'最大摆角偏差 = %.4f rad (%.2f deg), 最大控制力 = %.3f N, 5 s 后摆角 = %.3e rad\n', ...
        max(abs(res.dist.x(:,3))), max(abs(res.dist.x(:,3)))*180/pi, max(abs(res.dist.u)), res.dist.x(end,3));

%% ---------------- 5. 全维状态观测器 ----------------
P = [-40 -41 -42 -43];
L = place(A', C', P)';
fprintf(fid,'\n==== 全维状态观测器 (极点 %s) ====\n', mat2str(P));
fprintf(fid,'L =\n'); fprintf(fid,'%10.3f %10.3f\n', L');

n = 4;
% 观测器方程：xhat_dot = A*xhat + B*u + L*(y - C*xhat)，u = Nbar*r - K*xhat
%   => xhat_dot = L*C*x + (A-B*K-L*C)*xhat + B*Nbar*r
% 注：指导书给出的增广矩阵把该式写成 [A-BK, BK; 0, A-LC]，漏掉了 L*C*x 与
%     B*Nbar*r 项，按此实现时状态估计不跟踪真实状态，故此处按正确形式搭建。
Ace = [A,        -B*K;
       L*C,       A-B*K-L*C];
Bce = [B*Nbar;  B*Nbar];
Cce = [Cc, zeros(1,n)];
Dce = 0;
x0e = [0;0;0.1;0; 0;0;0;0];
[y_o, t_o, x_o] = lsim(ss(Ace,Bce,Cce,Dce), 0.2*ones(size(t)), t, x0e);
u_o = Nbar*0.2 - x_o(:,1:n)*K';
err = x_o(:,1:n) - x_o(:,n+1:2*n);
res.obs = struct('t',t_o,'y',y_o,'x',x_o(:,1:n),'xh',x_o(:,n+1:2*n),'u',u_o, ...
                 'L',L,'P',P,'errmax',max(abs(err(:))),'err_ss',max(max(abs(err(t_o>0.5,:)))));
fprintf(fid,'观测误差峰值 = %.4g（t=0 起，含初始 0.1 rad 偏差）；t>0.5 s 后最大误差 = %.3g\n', ...
        max(abs(err(:))), max(max(abs(err(t_o>0.5,:)))));
fprintf(fid,'观测器极点: %s\n', mat2str(sort(eig(A-L*C))',5));

%% ---------------- 6. Q/R 权重对比 ----------------
cases = { ...
  'Baseline Q=[5000,0,100,0], R=1',        diag([5000 0 100 0]),   1;
  'Position heavy Q=[20000,0,100,0]',      diag([20000 0 100 0]),  1;
  'Angle heavy Q=[5000,0,1000,0]',         diag([5000 0 1000 0]),  1;
  'Control heavy R=20',                    diag([5000 0 100 0]),   20;
  'Velocity weighted Q=[5000,100,100,10]', diag([5000 100 100 10]),1;
  'Aggressive Q=[1000,0,1000,0], R=0.1',   diag([1000 0 1000 0]),  0.1};

ncase = size(cases,1);
sweep = struct('name',{},'K',{},'poles',{},'ts',{},'Mp',{},'umax',{},'phimax',{},...
               'xmax',{},'ess',{},'GM',{},'PM',{},'Ms',{},'x_track',{},'phi_track',{},'u_track',{});
fprintf(fid,'\n==== Q/R 权重对比（位置阶跃 0.2 m）====\n');
for i = 1:ncase
    Qi = cases{i,2}; Ri = cases{i,3};
    Ki = lqr(A,B,Qi,Ri);
    Nb = -1/(Cc*((A-B*Ki)\B));
    ci = sim_case(A-B*Ki, B*Nb, C, D, t, 0.2*ones(size(t)), zeros(4,1), Ki, Nb);
    mi = step_metrics(t, ci.x(:,1), 0.2, 0.004);
    Rm = loop_margins(A,B,Ki);
    GM = Rm.GMup; PMv = Rm.PM; Ms = Rm.Ms;
    sweep(i).name = cases{i,1}; sweep(i).K = Ki; sweep(i).poles = eig(A-B*Ki);
    sweep(i).ts = mi.ts; sweep(i).Mp = mi.Mp; sweep(i).umax = max(abs(ci.u));
    sweep(i).phimax = max(abs(ci.x(:,3))); sweep(i).xmax = max(abs(ci.x(:,1)));
    sweep(i).ess = mi.ess; sweep(i).GM = GM; sweep(i).PM = PMv; sweep(i).Ms = Ms;
    sweep(i).GMdn = Rm.GMdn;
    sweep(i).x_track = ci.x(:,1); sweep(i).phi_track = ci.x(:,3); sweep(i).u_track = ci.u;
    if isfinite(GM), gmStr = sprintf('%.1f', GM); else, gmStr = 'Inf'; end
    fprintf(fid,'%2d. %-40s K=[%8.3f %8.3f %8.3f %8.3f] ts=%.3fs Mp=%.1f%% |u|max=%6.2fN phi_max=%.3frad GMup=%sdB GMdn=%.1fdB PM=%.1fdeg Ms=%.2f\n', ...
        i, sweep(i).name, Ki, mi.ts, mi.Mp, max(abs(ci.u)), max(abs(ci.x(:,3))), gmStr, Rm.GMdn, PMv, Ms);
end
res.sweep = sweep;

%% ---------------- 7. 绘图 ----------------
lbl = {'① 基准 Q=[5000,0,100,0], R=1', '② 位置加重 Q=[20000,0,100,0]', ...
       '③ 角度加重 Q=[5000,0,1000,0]', '④ 控制加重 R=20', ...
       '⑤ 速度加权 Q=[5000,100,100,10]', '⑥ 激进 Q=[1000,0,1000,0], R=0.1'};

f1 = figure('Position',[80 80 900 720],'Color','w');
tl = tiledlayout(f1,3,1,'TileSpacing','compact');
nexttile; plot(t_a, x_a(:,1),'b'); grid on; ylabel('小车位置 x (m)'); title('(a) 摆杆初始偏角 0.1 rad 的稳摆过程');
nexttile; plot(t_a, x_a(:,3)*180/pi,'r'); grid on; ylabel('摆角 \phi (°)');
nexttile; plot(t_a, u_a,'k'); grid on; ylabel('控制力 u (N)'); xlabel('时间 t (s)');
exportgraphics(f1, fullfile(outdir,'fig1_single_stabilize.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f2 = figure('Position',[80 80 900 720],'Color','w');
tl = tiledlayout(f2,3,1,'TileSpacing','compact');
nexttile; plot(t, res.step_track.x(:,1),'b', t, 0.2*ones(size(t)),'k--'); grid on;
ylabel('小车位置 x (m)'); legend('小车位置 x','参考 r = 0.2 m','Location','southeast'); title('(b) 小车位置阶跃响应（r = 0.2 m）');
nexttile; plot(t, res.step_track.x(:,3)*180/pi,'r'); grid on; ylabel('摆角 \phi (°)');
nexttile; plot(t, res.step_track.u,'k'); grid on; ylabel('控制力 u (N)'); xlabel('时间 t (s)');
exportgraphics(f2, fullfile(outdir,'fig2_single_step.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f3 = figure('Position',[80 80 900 720],'Color','w');
tl = tiledlayout(f3,3,1,'TileSpacing','compact');
nexttile; plot(t, res.dist.x(:,1),'b'); grid on; ylabel('小车位置 x (m)'); title('(c) 摆杆受 2 N、0.1 s 冲击扰动时的响应');
nexttile; plot(t, res.dist.x(:,3)*180/pi,'r'); grid on; ylabel('摆角 \phi (°)');
nexttile; plot(t, res.dist.u,'k'); grid on; ylabel('控制力 u (N)'); xlabel('时间 t (s)');
exportgraphics(f3, fullfile(outdir,'fig3_single_disturb.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f4 = figure('Position',[80 80 1000 700],'Color','w');
tl = tiledlayout(f4,2,1,'TileSpacing','compact');
nexttile; plot(t_o, res.obs.x(:,3)*180/pi,'b', t_o, res.obs.xh(:,3)*180/pi,'r--'); grid on;
ylabel('摆角 \phi (°)'); legend('真实状态','观测器估计','Location','northeast'); title('全维状态观测器的估计效果（极点 −40 ~ −43）');
nexttile; plot(t_o, res.obs.x(:,1),'b', t_o, res.obs.xh(:,1),'r--'); grid on;
ylabel('小车位置 x (m)'); xlabel('时间 t (s)'); legend('真实状态','观测器估计','Location','southeast');
exportgraphics(f4, fullfile(outdir,'fig4_single_observer.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f5 = figure('Position',[80 80 1100 780],'Color','w');
tl = tiledlayout(f5,2,1,'TileSpacing','compact');
cl = lines(ncase);
nexttile; hold on; grid on;
for i=1:ncase, plot(t, sweep(i).x_track,'Color',cl(i,:)); end
ylabel('小车位置 x (m)'); title('不同 Q、R 权重下的小车位置与摆角响应（0.2 m 阶跃）');
legend(lbl,'Location','southeast','FontSize',7.5);
nexttile; hold on; grid on;
for i=1:ncase, plot(t, sweep(i).phi_track*180/pi,'Color',cl(i,:)); end
ylabel('摆角 \phi (°)'); xlabel('时间 t (s)');
exportgraphics(f5, fullfile(outdir,'fig5_single_sweep.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f6 = figure('Position',[80 80 1100 460],'Color','w');
hold on; grid on;
for i=1:ncase, plot(t, sweep(i).u_track,'Color',cl(i,:)); end
ylabel('控制力 u (N)'); xlabel('时间 t (s)'); title('不同 Q、R 权重下的控制力');
legend(lbl,'Location','northeast','FontSize',7.5);
exportgraphics(f6, fullfile(outdir,'fig6_single_sweep_u.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

%% ---------------- 8. 保存 ----------------
save(fullfile(datadir,'single_pendulum_results.mat'),'A','B','C','D','K','Q','R','Nbar','res','sweep');
fid2 = fopen(fullfile(datadir,'single_sweep.csv'),'w','n','UTF-8');
fprintf(fid2,'case,K1,K2,K3,K4,settling_s,overshoot_pct,u_max_N,phi_max_rad,x_peak_m,GMup_dB,GMdn_dB,PM_deg,Ms\n');
for i=1:ncase
    fprintf(fid2,'"%s",%.4f,%.4f,%.4f,%.4f,%.4f,%.3f,%.3f,%.4f,%.4f,%.2f,%.2f,%.2f,%.3f\n', ...
        cases{i,1}, sweep(i).K, sweep(i).ts, sweep(i).Mp, sweep(i).umax, ...
        sweep(i).phimax, sweep(i).xmax, sweep(i).GM, sweep(i).GMdn, sweep(i).PM, sweep(i).Ms);
end
fclose(fid2);
fclose(fid);
fprintf('DONE single pendulum. K = [%.4f %.4f %.4f %.4f]\n', K);

%% ================= 局部函数 =================
function r = sim_case(A,B,C,D,t,r_in,x0,K,Nbar)
    sys = ss(A,B,C,D);
    [~,tout,x] = lsim(sys, r_in, t, x0);
    r.t = tout; r.x = x; r.u = -(x*K') + Nbar*r_in;
end

function r = sim_dist(A,B,C,D,K,t,d,x0)
    Acl = A-B*K;
    sys = ss(Acl, B, C, D);
    [~,tout,x] = lsim(sys, d, t, x0);
    r.t = tout; r.x = x; r.u = d - (x*K');
end

function m = step_metrics(t, y, yref, band)
    y = y(:);
    m.ess = yref - y(end);
    ymax = max(y);
    if yref > 0
        m.Mp = max(0, (ymax - yref)/abs(yref)*100);
        i10 = find(y >= 0.1*yref, 1); i90 = find(y >= 0.9*yref, 1);
    else
        m.Mp = NaN; i10 = 1; i90 = 1;
    end
    if ~isempty(i10) && ~isempty(i90)
        m.tr = t(i90) - t(i10);
    else
        m.tr = NaN;
    end
    m.ts = 0;
    idx = find(abs(y - yref) > abs(band), 1, 'last');
    if ~isempty(idx) && idx < numel(t)
        m.ts = t(idx+1) - t(1);
    end
end
