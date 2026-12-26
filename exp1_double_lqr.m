%% exp1_double_lqr.m  --  实验一 二级倒立摆 LQR 仿真（按实验指导书）
% 状态向量 x = [x, theta1, theta2, xdot, theta1dot, theta2dot]
% u 为小车加速度指令 (m/s^2)，模型取自实验指导书 4.2 节线性化结果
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

fid = fopen(fullfile(datadir,'double_pendulum_log.txt'),'w','n','UTF-8');

%% ---------------- 1. 物理参数与状态方程 ----------------
M  = 1.096;   % 小车质量 kg
m1 = 0.05;    % 一级摆质量 kg
m2 = 0.13;    % 二级摆质量 kg
m3 = 0.236;   % 质量块质量 kg
l1 = 0.0775;  % 一级摆质心到转轴距离 m
l2 = 0.25;    % 二级摆质心到转轴距离 m
g  = 9.8;

k12 =  86.69;  k13 = -21.62;  k17 =  6.64;
k22 = -40.31;  k23 =  39.45;  k27 = -0.088;

% 注：指导书中该矩阵的第 5、6 行把 k 系数写在第 1、2 列，对应状态顺序
%     [theta1, theta2, x, ...]；本脚本按指导书正文的状态定义
%     x = [x, theta1, theta2, xdot, theta1dot, theta2dot] 排列，
%     故 k12/k22 位于第 2 列（theta1），k13/k23 位于第 3 列（theta2）。
A = [0 0 0 1 0 0;
     0 0 0 0 1 0;
     0 0 0 0 0 1;
     0 0 0 0 0 0;
     0 k12 k13 0 0 0;
     0 k22 k23 0 0 0];
B = [0;0;0;1;k17;k27];
C = [1 0 0 0 0 0;
     0 1 0 0 0 0;
     0 0 1 0 0 0];
D = zeros(3,1);

fprintf(fid,'==== 二级倒立摆状态空间模型 (x,th1,th2,xdot,th1dot,th2dot) ====\n');
fprintf(fid,'A =\n'); fprintf(fid,'%9.3f %9.3f %9.3f %9.3f %9.3f %9.3f\n', A');
fprintf(fid,'B = [%g %g %g %g %g %g]^T\n', B);
fprintf(fid,'开环极点: %s\n', mat2str(eig(A)',5));

sys = ss(A,B,C,D);
co = ctrb(sys); ob = obsv(sys);
fprintf(fid,'rank(ctrb) = %d, rank(obsv) = %d (n = 6)\n', rank(co), rank(ob));

%% ---------------- 2. LQR 设计 ----------------
Q = diag([1000 0 0 0 100 100]);
R = 1;
[K,~,e_cl] = lqr(A,B,Q,R);
fprintf(fid,'\n==== LQR (Q=diag([1000 0 0 0 100 100]), R=1) ====\n');
fprintf(fid,'K = [%.4f %.4f %.4f %.4f %.4f %.4f]\n', K);
fprintf(fid,'闭环极点:\n'); fprintf(fid,'%18.4f %18.4f\n', [real(e_cl) imag(e_cl)]');
fprintf(fid,'最小阻尼比 = %.4f\n', min(-real(e_cl)./abs(e_cl)));

Cc = [1 0 0 0 0 0];
Nbar = -1/(Cc*((A-B*K)\B));
fprintf(fid,'Nbar = %.6f\n', Nbar);

Acl = A-B*K; Bcl = B*Nbar;
t = (0:0.01:8)';
res = struct();

%% ---------------- 3. 仿真工况 ----------------
% (a) 双摆同时偏离平衡位置：th1 = 3 deg, th2 = -3 deg
x0a = [0; 3*pi/180; -3*pi/180; 0;0;0];
[~,t_a,x_a] = lsim(ss(Acl,Bcl,C,D), zeros(size(t)), t, x0a);
u_a = -(x_a*K');
res.ic = struct('t',t_a,'x',x_a,'u',u_a);

% (b) 小车位置阶跃 0.1 m
r = 0.1*ones(size(t));
[~,t_b,x_b] = lsim(ss(Acl,Bcl,C,D), r, t, zeros(6,1));
u_b = Nbar*r - x_b*K';
res.step = struct('t',t_b,'x',x_b,'u',u_b);

% (c) 等效冲击扰动（t=1.00~1.05 s 施加 0.5 m/s^2 加速度脉冲于小车输入通道 u）
d = zeros(size(t)); d(t>=1 & t<1.05) = 0.5;
[~,t_c,x_c] = lsim(ss(Acl,B,C,D), d, t, zeros(6,1));
u_c = d - x_c*K';
res.dist = struct('t',t_c,'x',x_c,'u',u_c);

fprintf(fid,'\n==== 工况(a) th1=3deg, th2=-3deg 稳摆 ====\n');
fprintf(fid,'th1 峰值 = %.3f deg, th2 峰值 = %.3f deg, |u|max = %.3f m/s^2, 小车偏移 = %.4f m\n', ...
    max(abs(x_a(:,2)))*180/pi, max(abs(x_a(:,3)))*180/pi, max(abs(u_a)), max(abs(x_a(:,1))));
fprintf(fid,'8 s 后 th1 = %.2e deg, th2 = %.2e deg\n', x_a(end,2)*180/pi, x_a(end,3)*180/pi);

m1 = step_metrics(t_b, x_b(:,1), 0.1, 0.002);
fprintf(fid,'\n==== 工况(b) 位置阶跃 0.1 m ====\n');
fprintf(fid,'上升时间 = %.3f s, 超调 = %.1f%%, 调节时间(2%%) = %.3f s, 稳态误差 = %.3g m\n', ...
    m1.tr, m1.Mp, m1.ts, m1.ess);
fprintf(fid,'th1 最大 = %.3f deg, th2 最大 = %.3f deg, |u|max = %.3f m/s^2\n', ...
    max(abs(x_b(:,2)))*180/pi, max(abs(x_b(:,3)))*180/pi, max(abs(u_b)));
fprintf(fid,'\n==== 工况(c) 冲击扰动 ====\n');
fprintf(fid,'th1 峰值 = %.3f deg, th2 峰值 = %.3f deg, 8 s 后 th1 = %.2e deg\n', ...
    max(abs(x_c(:,2)))*180/pi, max(abs(x_c(:,3)))*180/pi, x_c(end,2)*180/pi);

%% ---------------- 4. 控制量限幅的影响（±10 m/s^2，欧拉积分） ----------------
umax = 10; dt2 = 0.001; T2 = 8; t2 = (0:dt2:T2)';
x2 = zeros(6,numel(t2)); x2(:,1) = x0a;
u2 = zeros(numel(t2),1);
for k = 1:numel(t2)-1
    uk = -(K*x2(:,k));
    uk = max(min(uk,umax),-umax);
    u2(k) = uk;
    x2(:,k+1) = x2(:,k) + dt2*(A*x2(:,k) + B*uk);
end
u2(end) = max(min(-(K*x2(:,end)), umax), -umax);
res.sat = struct('t',t2,'x',x2','u',u2);
idx = find(max(abs(x2(2:3,:))*180/pi, [], 1) > 0.2, 1, 'last');
if isempty(idx), idx = numel(t2); end
fprintf(fid,'\n==== 工况(d) 限幅 ±10 m/s^2 ====\n');
fprintf(fid,'|u| 饱和时间占比 = %.1f%%, th1 峰值 = %.3f deg, 小车最大位移 = %.4f m, 调节时间 = %.2f s\n', ...
    100*mean(abs(u2) >= umax-1e-9), max(abs(x2(2,:)))*180/pi, max(abs(x2(1,:))), t2(idx));

%% ---------------- 5. Q/R 对比 ----------------
cases = { ...
  'Q=diag([1000,0,0,0,100,100]), R=1', diag([1000 0 0 0 100 100]), 1;
  'Q=diag([500,0,0,0,500,500]), R=1',  diag([500 0 0 0 500 500]),  1;
  'Q=diag([2000,0,0,0,100,100]), R=1', diag([2000 0 0 0 100 100]), 1;
  'Q=diag([1000,0,0,0,100,100]), R=10',diag([1000 0 0 0 100 100]), 10};
ncase = size(cases,1);
sw = struct('name',{},'K',{},'ts',{},'Mp',{},'umax',{},'th1max',{},'th2max',{},...
            'x_track',{},'th1_track',{},'th2_track',{},'u_track',{});
fprintf(fid,'\n==== Q/R 对比 (位置阶跃 0.1 m) ====\n');
for i=1:ncase
    Ki = lqr(A,B,cases{i,2},cases{i,3});
    Nb = -1/(Cc*((A-B*Ki)\B));
    [~,~,xi] = lsim(ss(A-B*Ki,B*Nb,C,D), 0.1*ones(size(t)), t, zeros(6,1));
    ui = Nb*0.1 - xi*Ki';
    mi = step_metrics(t, xi(:,1), 0.1, 0.002);
    sw(i).name = cases{i,1}; sw(i).K = Ki; sw(i).ts = mi.ts; sw(i).Mp = mi.Mp;
    sw(i).umax = max(abs(ui)); sw(i).th1max = max(abs(xi(:,2)))*180/pi;
    sw(i).th2max = max(abs(xi(:,3)))*180/pi;
    sw(i).x_track = xi(:,1); sw(i).th1_track = xi(:,2); sw(i).th2_track = xi(:,3);
    sw(i).u_track = ui;
    fprintf(fid,'%d. %-38s ts=%.3fs Mp=%.1f%% |u|max=%.3f th1max=%.3fdeg th2max=%.3fdeg\n', ...
        i, sw(i).name, mi.ts, mi.Mp, max(abs(ui)), sw(i).th1max, sw(i).th2max);
end
res.sweep = sw;

%% ---------------- 6. 绘图 ----------------
lbl = {'① 基准 Q=[1000,0,0,0,100,100], R=1', '② 摆角加重 Q=[500,0,0,0,500,500]', ...
       '③ 位置加重 Q=[2000,0,0,0,100,100]', '④ 控制加重 R=10'};

f1 = figure('Position',[80 80 950 780],'Color','w');
tl = tiledlayout(f1,3,1,'TileSpacing','compact');
nexttile; plot(t_a, x_a(:,1),'b'); grid on; ylabel('小车位置 x (m)'); title('(a) 二级摆稳摆过程（\theta_1 = 3°、\theta_2 = −3°）');
nexttile; plot(t_a, x_a(:,2)*180/pi,'r', t_a, x_a(:,3)*180/pi,'m'); grid on;
ylabel('摆角 \theta (°)'); legend('\theta_1','\theta_2');
nexttile; plot(t_a, u_a,'k'); grid on; ylabel('控制加速度 u (m/s²)'); xlabel('时间 t (s)');
exportgraphics(f1, fullfile(outdir,'fig7_double_stabilize.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f2 = figure('Position',[80 80 950 780],'Color','w');
tl = tiledlayout(f2,3,1,'TileSpacing','compact');
nexttile; plot(t_b, x_b(:,1),'b', t_b, 0.1*ones(size(t_b)),'k--'); grid on;
ylabel('小车位置 x (m)'); legend('小车位置 x','参考 r = 0.1 m'); title('(b) 二级摆小车位置阶跃响应（r = 0.1 m）');
nexttile; plot(t_b, x_b(:,2)*180/pi,'r', t_b, x_b(:,3)*180/pi,'m'); grid on;
ylabel('摆角 \theta (°)'); legend('\theta_1','\theta_2');
nexttile; plot(t_b, u_b,'k'); grid on; ylabel('控制加速度 u (m/s²)'); xlabel('时间 t (s)');
exportgraphics(f2, fullfile(outdir,'fig8_double_step.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f3 = figure('Position',[80 80 950 780],'Color','w');
tl = tiledlayout(f3,2,1,'TileSpacing','compact');
nexttile; hold on; grid on; cl = lines(ncase);
for i=1:ncase, plot(t, sw(i).x_track,'Color',cl(i,:)); end
ylabel('小车位置 x (m)'); title('二级摆不同 Q、R 权重下的小车位置响应（0.1 m 阶跃）'); legend(lbl,'Location','southeast','FontSize',7.5);
nexttile; hold on; grid on;
for i=1:ncase, plot(t, sw(i).th1_track*180/pi,'Color',cl(i,:)); end
ylabel('一级摆角 \theta_1 (°)'); xlabel('时间 t (s)');
exportgraphics(f3, fullfile(outdir,'fig9_double_sweep.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

f4 = figure('Position',[80 80 950 700],'Color','w');
tl = tiledlayout(f4,2,1,'TileSpacing','compact');
nexttile; plot(t_a, x_a(:,2)*180/pi,'b--', res.sat.t, res.sat.x(:,2)*180/pi,'r'); grid on;
ylabel('一级摆角 \theta_1 (°)'); legend('不加限幅','限幅 ±10 m/s²'); title('(d) 控制量限幅 ±10 m/s² 的影响（\theta_1 = 3°、\theta_2 = −3°）');
nexttile; plot(t_a, u_a,'b--', res.sat.t, res.sat.u,'r'); grid on;
ylabel('控制加速度 u (m/s²)'); xlabel('时间 t (s)'); legend('不加限幅','限幅后');
exportgraphics(f4, fullfile(outdir,'fig12_double_saturation.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

save(fullfile(datadir,'double_pendulum_results.mat'),'A','B','C','K','Q','R','Nbar','res');
fclose(fid);
fprintf('DONE double pendulum. K = [%.4f %.4f %.4f %.4f %.4f %.4f]\n', K);

%% ================= 局部函数 =================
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
