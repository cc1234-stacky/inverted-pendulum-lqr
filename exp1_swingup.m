%% exp1_swingup.m  --  一级倒立摆起摆仿真（能量法 + LQR 平滑切换）
%  说明：LQR 是在倒立点线性化的，只在 ±10° 附近有效，所以起摆必须用非线性模型。
%        非线性方程（与指导书 A、B 同一摆角约定，脚本开头会做数值线性化校验）：
%          (M+m)xdd + b*xd - m*l*(phdd*cos(ph) - phd^2*sin(ph)) = F
%          (I+m*l^2)*phdd - m*g*l*sin(ph) - m*l*xdd*cos(ph) = 0
%  能量法：E = 0.5*(I+m*l^2)*phd^2 + m*g*l*cos(ph) - m*g*l（倒立静止时 E=0）
%          dE/dt = m*l*xdd*phd*cos(ph)
%          F = kE*(0-E)*sign(phd*cos(ph)) - kx*x - kv*xd  （kE 项负责泵能，kx/kv 把小车拉回中间）
%          接近 E=0 时再加 2 N 恒幅助推，越过“能量差最后几个百分点”的失速点。
%  切换：|phi| < 10° 且 |phidot| < 2.5 rad/s 时切到 LQR（u = -Kx），实现平滑接管。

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
p.M = P.single.M; p.m = P.single.m; p.l = P.single.l;
p.I = P.single.I; p.b = P.single.b; p.g = P.single.g;
K = P.single.K;
fid = fopen(fullfile(datadir,'swingup_log.txt'),'w','n','UTF-8');

%% ---------------- 1. 非线性模型校验 ----------------
A = zeros(4); e = 1e-6;
for i = 1:4
    s1 = zeros(4,1); s1(i) = e;
    A(:,i) = (cartpole(s1,0,p) - cartpole(zeros(4,1),0,p))/e;
end
B = cartpole(zeros(4,1),1,p) - cartpole(zeros(4,1),0,p);
fprintf(fid,'==== 非线性模型数值线性化校验 ====\n');
fprintf(fid,'A 与指导书 A 的最大偏差 = %.3g\n', max(abs(A(:)-P.single.A(:))));
fprintf(fid,'B 与指导书 B 的最大偏差 = %.3g\n', max(abs(B-P.single.B)));

%% ---------------- 2. 起摆 + 切换仿真 ----------------
dt = 0.001; T = 15; t = (0:dt:T)'; n = numel(t);
kE = 8; kx = 4; kv = 2; Fboost = 2;
Fmax_swing = 10; Fmax_lqr = 15;
ang_sw = 10*pi/180; rate_sw = 2.5;

s = zeros(n,4); s(1,:) = [0, 0, pi-0.03, 0.1];   % 从下垂位置出发，给 0.1 rad/s 初扰动
u = zeros(n,1); inlqr = false; t_sw = NaN;

for k = 1:n-1
    x = s(k,1); xd = s(k,2); ph = s(k,3); phd = s(k,4);
    phw = atan2(sin(ph),cos(ph));
    E = 0.5*(p.I+p.m*p.l^2)*phd^2 + p.m*p.g*p.l*cos(ph) - p.m*p.g*p.l;

    if ~inlqr && abs(phw) < ang_sw && abs(phd) < rate_sw
        inlqr = true; t_sw = t(k);
    elseif inlqr && abs(phw) > 22*pi/180
        inlqr = false;              % 万一没接住，退回起摆
    end

    if inlqr
        F = -K*[x; xd; phw; phd];
        F = max(min(F, Fmax_lqr), -Fmax_lqr);
    else
        F = kE*(0 - E)*sign(phd*cos(ph)) - kx*x - kv*xd;
        if abs(E) < 0.06
            F = F + Fboost*sign(phd*cos(ph));
        end
        F = max(min(F, Fmax_swing), -Fmax_swing);
    end
    u(k) = F;

    k1 = cartpole(s(k,:)', F, p);
    k2 = cartpole(s(k,:)' + dt/2*k1, F, p);
    k3 = cartpole(s(k,:)' + dt/2*k2, F, p);
    k4 = cartpole(s(k,:)' + dt*k3, F, p);
    s(k+1,:) = (s(k,:)' + dt/6*(k1 + 2*k2 + 2*k3 + k4))';
end
u(end) = u(end-1);

phi_deg = atan2(sin(s(:,3)),cos(s(:,3)))*180/pi;
E = 0.5*(p.I+p.m*p.l^2)*s(:,4).^2 + p.m*p.g*p.l*cos(s(:,3)) - p.m*p.g*p.l;

%% ---------------- 3. 指标 ----------------
i_sw = find(t >= t_sw, 1);
if isempty(i_sw), i_sw = 1; end
idx_settle = find(abs(phi_deg(i_sw:end)) > 0.5, 1, 'last');
if isempty(idx_settle)
    t_settle = 0;
else
    t_settle = t(min(i_sw + idx_settle, numel(t))) - t_sw;
end
fprintf(fid,'\n==== 起摆结果（kE=%g, kx=%g, kv=%g, 助推 %g N, 起摆限幅 ±%g N）====\n', ...
        kE, kx, kv, Fboost, Fmax_swing);
fprintf(fid,'起摆时间（切 LQR 时刻） = %.2f s\n', t_sw);
fprintf(fid,'起摆阶段最大小车位移 = %.3f m（导轨半长 0.4 m）\n', max(abs(s(1:i_sw,1))));
fprintf(fid,'最大控制力 = %.2f N\n', max(abs(u)));
fprintf(fid,'切换后摆角回到 ±0.5° 内用时 = %.2f s\n', t_settle);
fprintf(fid,'终止时刻：phi = %.3f°, phidot = %.3f rad/s, x = %.4f m, xdot = %.4f m/s\n', ...
        phi_deg(end), s(end,4), s(end,1), s(end,2));
fprintf(fid,'能量：初始 %.4f J，切换时 %.4f J，终止 %.2e J（目标 0）\n', ...
        E(1), E(i_sw), E(end));

%% ---------------- 4. 绘图 ----------------
f = figure('Position',[80 80 980 860],'Color','w');
tl = tiledlayout(f,4,1,'TileSpacing','compact');

nexttile;
plot(t, phi_deg,'b'); hold on; grid on;
yline(0,'k:'); xline(t_sw,'r--');
ylabel('摆角 \phi (°)'); ylim([-190 190]); yticks(-180:90:180);
title('一级倒立摆起摆过程：能量法摆起 + LQR 稳摆（t = ' + string(round(t_sw,2)) + ' s 切换）');

nexttile;
plot(t, s(:,1),'b'); hold on; grid on;
yline( 0.4,'r:'); yline(-0.4,'r:');
xline(t_sw,'r--');
ylabel('小车位置 x (m)'); ylim([-0.5 0.5]);
legend('小车位置','导轨限位 ±0.4 m','Location','southeast');

nexttile;
plot(t, u,'k'); hold on; grid on; xline(t_sw,'r--');
ylabel('控制力 F (N)'); ylim([-18 18]);

nexttile;
plot(t, E,'m'); hold on; grid on; yline(0,'k:'); xline(t_sw,'r--');
ylabel('摆杆能量 E (J)'); xlabel('时间 t (s)');
ylim([-0.6 0.1]);

exportgraphics(f, fullfile(outdir,'fig13_swingup.png'),'Resolution',150, ...
    'BackgroundColor','white','Padding',10);

save(fullfile(datadir,'swingup_results.mat'),'t','s','u','E','K','kE','kx','kv','t_sw');
T = table(t, s(:,1), s(:,2), phi_deg, s(:,4), u, E, ...
    'VariableNames',{'t','x','xdot','phi_deg','phidot','F','E'});
writetable(T, fullfile(datadir,'swingup.csv'));
fclose(fid);
fprintf('DONE swingup: t_sw=%.2f s, maxx=%.3f m, maxF=%.2f N\n', t_sw, max(abs(s(:,1))), max(abs(u)));

%% ---------------- 局部函数 ----------------
function ds = cartpole(s, F, p)
    x = s(1); xd = s(2); ph = s(3); phd = s(4);
    A11 = p.M + p.m;  A12 = -p.m*p.l*cos(ph);
    A21 = A12;        A22 = p.I + p.m*p.l^2;
    b1 = F - p.b*xd - p.m*p.l*phd^2*sin(ph);
    b2 = p.m*p.g*p.l*sin(ph);
    sol = [A11 A12; A21 A22]\[b1; b2];
    ds = [xd; sol(1); phd; sol(2)];
end

