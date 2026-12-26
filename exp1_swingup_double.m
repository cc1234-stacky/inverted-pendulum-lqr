%% exp1_swingup_double.m  --  二级倒立摆起摆仿真（共振激励 + LQR 接管）
%  说明：二级的线性模型（指导书给的 A、B）只在倒立点附近有效，起摆需要非线性模型。
%  这里按指导书的线性化系数反推一个与之严格一致的非线性模型：
%      M(θ)θ̈ = [g1 sinθ1; g2 sinθ2] + [a2 sinΔ θ̇2²; -a2 sinΔ θ̇1²] + B·u,  Δ = θ1 - θ2
%      M(θ) = [a1, a2cosΔ; a2cosΔ, a3]
%  其中 a1、a2、a3、g1、g2、B 由 A22 = [k12 k13; k22 k23]、B2 = [k17; k27] 反解，
%  保证 θ=0 处线性化与指导书完全一致（脚本会打印偏差）。
%  起摆：对小车加速度施加共振激励 u = A sin(ωt)（A=8 m/s²、ω=4.5 rad/s），
%        叠加位置 PD 把小车拉回中间；两角同时进入 ±10° 且角速度 <3 rad/s 时切 LQR。

clear; clc; close all;
thisdir = fileparts(mfilename('fullpath'));
addpath(thisdir); cd(thisdir);
outdir = fullfile(thisdir,'figs');  if ~exist(outdir,'dir'), mkdir(outdir); end
datadir = fullfile(thisdir,'data'); if ~exist(datadir,'dir'), mkdir(datadir); end
set(groot,'defaultAxesFontName','SimHei');
set(groot,'defaultAxesFontSize',11);
set(groot,'defaultLineLineWidth',1.6);
set(groot,'defaultAxesColor','w','defaultAxesXColor','k','defaultAxesYColor','k', ...
    'defaultAxesGridColor',[0.15 0.15 0.15],'defaultTextColor','k', ...
    'defaultLegendTextColor','k','defaultLegendColor','w');

P = exp1_params();
fid = fopen(fullfile(datadir,'swingup_double_log.txt'),'w','n','UTF-8');

%% ---------------- 1. 由线性化系数反解非线性模型 ----------------
A22g = P.double.A(5:6,2:3);   B2g = P.double.B(5:6);
a1 = 1;
a2 = -a1*A22g(1,2)/A22g(2,2);
a3 = -a2*A22g(1,1)/A22g(2,1);
M0 = [a1 a2; a2 a3];
M0A22 = M0*A22g;
gg = diag(M0A22)';
sc = 0.02;                       % 惯性尺度（只影响非线性项量级，不改变线性化）
p.a1 = a1*sc; p.a2 = a2*sc; p.a3 = a3*sc;
p.g1 = gg(1)*sc; p.g2 = gg(2)*sc;
Bv = M0*B2g*sc; p.b1 = Bv(1); p.b2 = Bv(2);
p.K = P.double.K;

A = zeros(4); e = 1e-6;
for i = 1:4
    s1 = zeros(4,1); s1(i) = e;
    A(:,i) = (dp(s1,0,p) - dp(zeros(4,1),0,p))/e;
end
B = dp(zeros(4,1),1,p) - dp(zeros(4,1),0,p);
fprintf(fid,'==== 二级非线性模型（由 k 系数反解）====\n');
fprintf(fid,'M0 = [%.4f %.4f; %.4f %.4f], g = [%.4f %.4f]\n', ...
    M0(1,1),M0(1,2),M0(2,1),M0(2,2),gg(1),gg(2));
fprintf(fid,'线性化 A22 偏差 = %.3g, B2 偏差 = %.3g\n', ...
    max(max(abs(A(3:4,1:2)-A22g))), max(abs(B(3:4)-B2g)));

%% ---------------- 2. 起摆仿真 ----------------
dt = 0.001; T = 35; t = (0:dt:T)'; n = numel(t);
Aex = 8; wex = 4.5; kx = 30; kv = 15; Fmax = 10;
ang_sw = 10*pi/180; rate_sw = 3; Fmax_lqr = 15;

s = zeros(n,4); s(1,:) = [pi-0.02, pi-0.02, 0.02, 0.02];
x = 0; xd = 0; xs = zeros(n,1); u = zeros(n,1);
inlqr = false; t_sw = NaN;

for k = 1:n-1
    w1 = atan2(sin(s(k,1)),cos(s(k,1)));
    w2 = atan2(sin(s(k,2)),cos(s(k,2)));
    E = energy(s(k,:), p);

    if ~inlqr && abs(w1) < ang_sw && abs(w2) < ang_sw && ...
            abs(s(k,3)) < rate_sw && abs(s(k,4)) < rate_sw
        inlqr = true; t_sw = t(k);
    elseif inlqr && (abs(w1) > 25*pi/180 || abs(w2) > 25*pi/180)
        inlqr = false;
    end

    if inlqr
        F = -p.K*[x; w1; w2; xd; s(k,3); s(k,4)];
        F = max(min(F, Fmax_lqr), -Fmax_lqr);
    else
        fac = max(0, 1 - max(0, abs(x)-0.25)/0.10);    % 接近导轨限位时衰减激励
        F = Aex*fac*sin(wex*t(k)) - kx*x - kv*xd;
        F = max(min(F, Fmax), -Fmax);
    end
    u(k) = F;

    % 统一用 RK4 推进摆角与小车位置/速度（与常值加速度保持 4 阶精度一致）
    k1 = dp(s(k,:)', F, p); k2 = dp(s(k,:)'+dt/2*k1, F, p);
    k3 = dp(s(k,:)'+dt/2*k2, F, p); k4 = dp(s(k,:)'+dt*k3, F, p);
    s(k+1,:) = (s(k,:)' + dt/6*(k1 + 2*k2 + 2*k3 + k4))';

    kc1 = [xd; F]; kc2 = [xd + dt/2*kc1(2); F];
    kc3 = [xd + dt/2*kc2(2); F]; kc4 = [xd + dt*kc3(2); F];
    x  = x  + dt/6*(kc1(1) + 2*kc2(1) + 2*kc3(1) + kc4(1));
    xd = xd + dt/6*(kc1(2) + 2*kc2(2) + 2*kc3(2) + kc4(2));
    xs(k) = x;
end
u(end) = u(end-1); xs(end) = xs(end-1);

th1 = atan2(sin(s(:,1)),cos(s(:,1)))*180/pi;
th2 = atan2(sin(s(:,2)),cos(s(:,2)))*180/pi;
E = zeros(n,1);
for k = 1:n, E(k) = energy(s(k,:), p); end

%% ---------------- 3. 指标 ----------------
i_sw = find(t >= t_sw, 1);
if isempty(i_sw), i_sw = n; end
idx = find(max(abs(th1(i_sw:end)), abs(th2(i_sw:end))) > 2, 1, 'last');
if isempty(idx), t_settle = 0; else, t_settle = t(min(i_sw+idx, n)) - t_sw; end

fprintf(fid,'\n==== 二级起摆结果（共振激励 A=%g m/s², ω=%g rad/s；PD kx=%g, kv=%g）====\n', Aex, wex, kx, kv);
fprintf(fid,'起摆时间（切 LQR）= %.2f s\n', t_sw);
% 注：已保存的历史日志中起摆段最大小车偏移 0.427 m 略超 ±0.4 m 导轨限位 2.7 cm；
% 实车部署前需调小激励幅值 Aex 或提高近限位衰减系数。
fprintf(fid,'起摆段最大小车偏移 = %.3f m（导轨半长 0.4 m）\n', max(abs(xs)));
fprintf(fid,'最大控制加速度 = %.2f m/s²（起摆限幅 ±%g，LQR 限幅 ±%g）\n', max(abs(u)), Fmax, Fmax_lqr);
fprintf(fid,'切换后两角回到 ±2° 内用时 = %.2f s\n', t_settle);
fprintf(fid,'终止状态：θ1 = %.3f°, θ2 = %.3f°, θ̇1 = %.3f, θ̇2 = %.3f rad/s, x = %.4f m\n', ...
        th1(end), th2(end), s(end,3), s(end,4), xs(end));

%% ---------------- 4. 绘图 ----------------
f = figure('Position',[80 80 1000 900],'Color','w');
tl = tiledlayout(f,4,1,'TileSpacing','compact');

nexttile;
plot(t, th1, 'r', t, th2, 'm'); hold on; grid on;
yline(0,'k:'); xline(t_sw,'k--');
ylabel('摆角 (°)'); ylim([-200 200]); yticks(-180:90:180);
legend('\theta_1','\theta_2','Location','southeast');
title('二级倒立摆起摆过程：共振激励起摆 + LQR 稳摆（t = ' + string(round(t_sw,2)) + ' s 切换）');

nexttile;
plot(t, xs, 'b'); hold on; grid on;
yline( 0.4,'r:'); yline(-0.4,'r:'); xline(t_sw,'k--');
ylabel('小车位置 x (m)'); ylim([-0.5 0.5]);
legend('小车位置','导轨限位 ±0.4 m','Location','southeast');

nexttile;
plot(t, u, 'k'); hold on; grid on; xline(t_sw,'k--');
ylabel('控制加速度 u (m/s²)'); ylim([-18 18]);

nexttile;
plot(t, E, 'm'); hold on; grid on; yline(0,'k:'); xline(t_sw,'k--');
ylabel('两级摆总能量 E (J)'); xlabel('时间 t (s)');

exportgraphics(f, fullfile(outdir,'fig14_swingup_double.png'),'Resolution',150, ...
    'BackgroundColor','white','Padding',10);

save(fullfile(datadir,'swingup_double_results.mat'),'t','s','u','E','xs','th1','th2','t_sw');
T = table(t, xs, th1, th2, u, E, 'VariableNames',{'t','x','th1_deg','th2_deg','u','E'});
writetable(T, fullfile(datadir,'swingup_double.csv'));
fclose(fid);
fprintf('DONE swingup double: t_sw=%.2f s, maxx=%.3f m, maxu=%.2f\n', t_sw, max(abs(xs)), max(abs(u)));

%% ---------------- 局部函数 ----------------
function ds = dp(s, u, p)
    th1 = s(1); th2 = s(2); d1 = s(3); d2 = s(4); D = th1 - th2;
    M = [p.a1, p.a2*cos(D); p.a2*cos(D), p.a3];
    rhs = [p.g1*sin(th1) + p.a2*sin(D)*d2^2;
           p.g2*sin(th2) - p.a2*sin(D)*d1^2] + [p.b1; p.b2]*u;
    acc = M\rhs;
    ds = [d1; d2; acc(1); acc(2)];
end

function E = energy(s, p)
    th1 = s(1); th2 = s(2); d1 = s(3); d2 = s(4); D = th1 - th2;
    M = [p.a1, p.a2*cos(D); p.a2*cos(D), p.a3];
    E = 0.5*[d1 d2]*M*[d1; d2] + p.g1*(cos(th1)-1) + p.g2*(cos(th2)-1);
end
