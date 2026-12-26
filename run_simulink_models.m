%% run_simulink_models.m  --  运行两个 Simulink 模型并与 MATLAB 解析解对比
%  输出：figs/fig10_simulink_single.png, fig11_simulink_double.png
%        data/simulink_check.txt（Simulink 与 lsim 的最大偏差）
clear; clc; close all;
thisdir = fileparts(mfilename('fullpath'));
addpath(thisdir); cd(thisdir);
outdir = fullfile(thisdir,'figs');  if ~exist(outdir,'dir'), mkdir(outdir); end
datadir = fullfile(thisdir,'data'); if ~exist(datadir,'dir'), mkdir(datadir); end
set(groot,'defaultAxesFontName','SimHei');
set(groot,'defaultAxesFontSize',11);
set(groot,'defaultLineLineWidth',1.6);
% 强制浅色绘图（本机 MATLAB 默认按深色主题渲染导出图）
set(groot,'defaultAxesColor','w','defaultAxesXColor','k','defaultAxesYColor','k', ...
    'defaultAxesGridColor',[0.15 0.15 0.15],'defaultTextColor','k', ...
    'defaultLegendTextColor','k','defaultLegendColor','w');

P = exp1_params();
assignin('base','A',P.single.A);  assignin('base','B',P.single.B);
assignin('base','C',eye(4));      assignin('base','D',zeros(4,1));
assignin('base','K',P.single.K);  assignin('base','Nbar',P.single.Nbar);
assignin('base','A2',P.double.A); assignin('base','B2',P.double.B);
assignin('base','C2',eye(6));     assignin('base','D2',zeros(6,1));
assignin('base','K2',P.double.K); assignin('base','Nbar2',P.double.Nbar);

fid = fopen(fullfile(datadir,'simulink_check.txt'),'w','n','UTF-8');
fprintf(fid,'==== Simulink 模型与 MATLAB 解析解对比 ====\n');

%% ---------- 一级：稳摆 (初始 0.1 rad) ----------
m = 'LQR_Single_Sim';
load_system(m);
set_param([m '/r_step'],'After','0');
set_param([m '/dist_step'],'After','0');
set_param([m '/Pendulum'],'X0','[0;0;0.1;0]');
set_param(m,'StopTime','5');
sim(m);
t1 = simout.Time;  y1 = squeeze(simout.Data);   % [x, phi, u]
Acl = P.single.A - P.single.B*P.single.K;
[~,~,xr] = lsim(ss(Acl,P.single.B,P.single.C,0), zeros(size(t1)), t1, [0;0;0.1;0]);
ur = -(xr*P.single.K');
e1 = max(abs(y1(:,1)-xr(:,1))); e2 = max(abs(y1(:,2)-xr(:,3))); e3 = max(abs(y1(:,3)-ur));
fprintf(fid,'一级稳摆: max|x_sim-x_lsim| = %.3g m, max|phi| 偏差 = %.3g rad, max|u| 偏差 = %.3g N\n', e1,e2,e3);
fprintf('single stabilize: dx=%.2e dphi=%.2e du=%.2e\n', e1,e2,e3);

f10 = figure('Position',[80 80 950 700],'Color','w');
tl = tiledlayout(f10,3,1,'TileSpacing','compact');
nexttile; plot(t1,y1(:,1),'b'); grid on; ylabel('小车位置 x (m)');
title('Simulink 一级模型：摆角初值 0.1 rad 时的稳摆');
nexttile; plot(t1,y1(:,2)*180/pi,'r'); grid on; ylabel('摆角 \phi (°)');
nexttile; plot(t1,y1(:,3),'k'); grid on; ylabel('控制力 u (N)'); xlabel('时间 t (s)');
exportgraphics(f10, fullfile(outdir,'fig10_simulink_single.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

%% ---------- 一级：位置阶跃 0.2 m ----------
set_param([m '/Pendulum'],'X0','[0;0;0;0]');
set_param([m '/r_step'],'After','0.2');
sim(m);
t2 = simout.Time; y2 = squeeze(simout.Data);
[~,~,xr2] = lsim(ss(Acl,P.single.B*P.single.Nbar,P.single.C,0), 0.2*ones(size(t2)), t2, zeros(4,1));
ur2 = P.single.Nbar*0.2 - xr2*P.single.K';
fprintf(fid,'一级位置阶跃: max|x 偏差| = %.3g m, max|phi| 偏差 = %.3g rad\n', ...
    max(abs(y2(:,1)-xr2(:,1))), max(abs(y2(:,2)-xr2(:,3))));

%% ---------- 二级：稳摆 ----------
m2 = 'LQR_Double_Sim';
load_system(m2);
set_param([m2 '/r_step'],'After','0');
set_param([m2 '/dist_step'],'After','0');
set_param([m2 '/Pendulum'],'X0','[0;3*pi/180;-3*pi/180;0;0;0]');
set_param(m2,'StopTime','8');
sim(m2);
t3 = simout2.Time; y3 = squeeze(simout2.Data);   % [x, th1, th2, u]
Acl2 = P.double.A - P.double.B*P.double.K;
[~,~,xr3] = lsim(ss(Acl2,P.double.B,P.double.C,0), zeros(size(t3)), t3, [0;3*pi/180;-3*pi/180;0;0;0]);
ur3 = -(xr3*P.double.K');
fprintf(fid,'二级稳摆: max|th1 偏差| = %.3g deg, max|th2 偏差| = %.3g deg, max|u| 偏差 = %.3g\n', ...
    max(abs(y3(:,2)-xr3(:,2)))*180/pi, max(abs(y3(:,3)-xr3(:,3)))*180/pi, max(abs(y3(:,4)-ur3)));
fprintf('double stabilize: dth1=%.2e dth2=%.2e du=%.2e\n', ...
    max(abs(y3(:,2)-xr3(:,2))), max(abs(y3(:,3)-xr3(:,3))), max(abs(y3(:,4)-ur3)));

f11 = figure('Position',[80 80 950 760],'Color','w');
tl = tiledlayout(f11,3,1,'TileSpacing','compact');
nexttile; plot(t3,y3(:,1),'b'); grid on; ylabel('小车位置 x (m)');
title('Simulink 二级模型：\theta_1 = 3°、\theta_2 = −3° 时的稳摆');
nexttile; plot(t3,y3(:,2)*180/pi,'r',t3,y3(:,3)*180/pi,'m'); grid on;
ylabel('摆角 \theta (°)'); legend('\theta_1','\theta_2');
nexttile; plot(t3,y3(:,4),'k'); grid on; ylabel('控制加速度 u (m/s²)'); xlabel('时间 t (s)');
exportgraphics(f11, fullfile(outdir,'fig11_simulink_double.png'),'Resolution',150,'BackgroundColor','white','Padding',10);

%% ---------- 保存数据 ----------
T = table(t1, y1(:,1), y1(:,2), y1(:,3), 'VariableNames',{'t','x','phi','u'});
writetable(T, fullfile(datadir,'simulink_single_ic.csv'));
T2 = table(t3, y3(:,1), y3(:,2), y3(:,3), y3(:,4), 'VariableNames',{'t','x','th1','th2','u'});
writetable(T2, fullfile(datadir,'simulink_double_ic.csv'));
fclose(fid);
fprintf('DONE simulink runs\n');
