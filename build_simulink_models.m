%% build_simulink_models.m  --  生成两个可仿真的 Simulink 模型
%  生成 LQR_Single_Sim.slx 与 LQR_Double_Sim.slx
%  模型中直接引用工作区变量 A/B/C/D/K/Nbar（一级）与 A2/B2/C2/D2/K2/Nbar2（二级），
%  运行前执行 exp1_params 并赋值到 base 工作区即可（run_simulink_models.m 已包含）。

clear; clc; close all;
thisdir = fileparts(mfilename('fullpath'));
addpath(thisdir);
P = exp1_params();

%% ============ 模型 1：一级倒立摆 ============
mdl = 'LQR_Single_Sim';
if bdIsLoaded(mdl), close_system(mdl,0); end
if exist([mdl '.slx'],'file'), delete([mdl '.slx']); end   % 避免同名模型遮蔽警告
new_system(mdl); open_system(mdl);

% 把所有参数写成字面数值，模型不依赖工作区变量，双击即可运行
A1 = mat2str(P.single.A, 10);
B1 = mat2str(P.single.B, 10);
C1 = 'eye(4)';
D1 = 'zeros(4,1)';
K1 = mat2str(P.single.K, 10);
Nb1 = mat2str(P.single.Nbar, 10);

add_block('simulink/Sources/Step',[mdl '/r_step'],'Position',[40 100 80 140], ...
    'Time','0','Before','0','After','0','SampleTime','0');
add_block('simulink/Math Operations/Gain',[mdl '/Nbar'],'Position',[130 100 180 140], ...
    'Gain',Nb1);
add_block('simulink/Math Operations/Sum',[mdl '/u_sum'],'Position',[220 90 250 150], ...
    'Inputs','++-','IconShape','round');
add_block('simulink/Continuous/State-Space',[mdl '/Pendulum'],'Position',[310 70 400 170], ...
    'A',A1,'B',B1,'C',C1,'D',D1,'X0','[0;0;0.1;0]');
add_block('simulink/Signal Routing/Demux',[mdl '/demux'],'Position',[440 60 450 180], ...
    'Outputs','4');
add_block('simulink/Math Operations/Gain',[mdl '/K_gain'],'Position',[440 240 490 280], ...
    'Gain',K1,'Multiplication','Matrix(K*u)');
add_block('simulink/Sources/Step',[mdl '/dist_step'],'Position',[130 300 170 340], ...
    'Time','1','Before','0','After','0','SampleTime','0');
add_block('simulink/Signal Routing/Mux',[mdl '/mux'],'Position',[560 80 570 200], ...
    'Inputs','3');
add_block('simulink/Sinks/Scope',[mdl '/Scope'],'Position',[640 100 680 180], ...
    'OpenAtSimulationStart','on');
add_block('simulink/Sinks/To Workspace',[mdl '/simout'],'Position',[640 240 710 280], ...
    'VariableName','simout','SaveFormat','Timeseries');

add_line(mdl,'r_step/1','Nbar/1','autorouting','on');
add_line(mdl,'Nbar/1','u_sum/1','autorouting','on');
add_line(mdl,'dist_step/1','u_sum/2','autorouting','on');
add_line(mdl,'u_sum/1','Pendulum/1','autorouting','on');
add_line(mdl,'Pendulum/1','demux/1','autorouting','on');
add_line(mdl,'Pendulum/1','K_gain/1','autorouting','on');
add_line(mdl,'K_gain/1','u_sum/3','autorouting','on');
add_line(mdl,'demux/1','mux/1','autorouting','on');
add_line(mdl,'demux/3','mux/2','autorouting','on');
add_line(mdl,'u_sum/1','mux/3','autorouting','on');
add_line(mdl,'mux/1','Scope/1','autorouting','on');
add_line(mdl,'mux/1','simout/1','autorouting','on');

set_param(mdl,'StopTime','5','Solver','ode4','FixedStep','0.01', ...
    'ReturnWorkspaceOutputs','off','SaveOutput','off');
save_system(mdl, fullfile(thisdir,[mdl '.slx']));
fprintf('built %s\n', mdl);

%% ============ 模型 2：二级倒立摆 ============
mdl2 = 'LQR_Double_Sim';
if bdIsLoaded(mdl2), close_system(mdl2,0); end
if exist([mdl2 '.slx'],'file'), delete([mdl2 '.slx']); end
new_system(mdl2); open_system(mdl2);

% 同样写死参数，脱离工作区变量
u2 = pi/180;
A2 = mat2str(P.double.A, 10);
B2 = mat2str(P.double.B, 10);
C2 = 'eye(6)';
D2 = 'zeros(6,1)';
K2 = mat2str(P.double.K, 10);
Nb2 = mat2str(P.double.Nbar, 10);
X02 = sprintf('[0;%.10g;%.10g;0;0;0]', 3*u2, -3*u2);

add_block('simulink/Sources/Step',[mdl2 '/r_step'],'Position',[40 100 80 140], ...
    'Time','0','Before','0','After','0','SampleTime','0');
add_block('simulink/Math Operations/Gain',[mdl2 '/Nbar'],'Position',[130 100 180 140], ...
    'Gain',Nb2);
add_block('simulink/Math Operations/Sum',[mdl2 '/u_sum'],'Position',[220 90 250 150], ...
    'Inputs','++-','IconShape','round');
add_block('simulink/Continuous/State-Space',[mdl2 '/Pendulum'],'Position',[310 60 400 180], ...
    'A',A2,'B',B2,'C',C2,'D',D2,'X0',X02);
add_block('simulink/Signal Routing/Demux',[mdl2 '/demux'],'Position',[440 50 450 190], ...
    'Outputs','6');
add_block('simulink/Math Operations/Gain',[mdl2 '/K_gain'],'Position',[440 250 490 290], ...
    'Gain',K2,'Multiplication','Matrix(K*u)');
add_block('simulink/Sources/Step',[mdl2 '/dist_step'],'Position',[130 300 170 340], ...
    'Time','1','Before','0','After','0','SampleTime','0');
add_block('simulink/Signal Routing/Mux',[mdl2 '/mux'],'Position',[560 70 570 210], ...
    'Inputs','4');
add_block('simulink/Sinks/Scope',[mdl2 '/Scope'],'Position',[640 100 680 180], ...
    'OpenAtSimulationStart','on');
add_block('simulink/Sinks/To Workspace',[mdl2 '/simout'],'Position',[640 250 710 290], ...
    'VariableName','simout2','SaveFormat','Timeseries');

add_line(mdl2,'r_step/1','Nbar/1','autorouting','on');
add_line(mdl2,'Nbar/1','u_sum/1','autorouting','on');
add_line(mdl2,'dist_step/1','u_sum/2','autorouting','on');
add_line(mdl2,'u_sum/1','Pendulum/1','autorouting','on');
add_line(mdl2,'Pendulum/1','demux/1','autorouting','on');
add_line(mdl2,'Pendulum/1','K_gain/1','autorouting','on');
add_line(mdl2,'K_gain/1','u_sum/3','autorouting','on');
add_line(mdl2,'demux/1','mux/1','autorouting','on');
add_line(mdl2,'demux/2','mux/2','autorouting','on');
add_line(mdl2,'demux/3','mux/3','autorouting','on');
add_line(mdl2,'u_sum/1','mux/4','autorouting','on');
add_line(mdl2,'mux/1','Scope/1','autorouting','on');
add_line(mdl2,'mux/1','simout/1','autorouting','on');

set_param(mdl2,'StopTime','8','Solver','ode4','FixedStep','0.01', ...
    'ReturnWorkspaceOutputs','off','SaveOutput','off');
save_system(mdl2, fullfile(thisdir,[mdl2 '.slx']));
fprintf('built %s\n', mdl2);
