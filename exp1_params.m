function P = exp1_params()
%EXP1_PARAMS  实验一所用模型与 LQR 增益（供 Simulink 模型调用）
%   用法：  P = exp1_params();  然后 simulink 模型中使用 P.single.K 等变量，
%   或在运行前把字段展开到工作区（见 build_simulink_models.m）。
%
%   一级倒立摆：x = [x, xdot, phi, phidot]，u 为小车驱动力 (N)
%   二级倒立摆：x = [x, th1, th2, xdot, th1dot, th2dot]，u 为小车加速度 (m/s^2)

%% ---------- 一级倒立摆 ----------
M = 1.096;  m = 0.109;  b = 0.1;  I = 0.00223;  g = 9.8;  l = 0.25;
p = I*(M+m) + M*m*l^2;

A1 = [0, 1,                       0,                       0;
      0, -(I+m*l^2)*b/p,  (m^2*g*l^2)/p,                   0;
      0, 0,                       0,                       1;
      0, -(m*l*b)/p,      m*g*l*(M+m)/p,                    0];
B1 = [0; (I+m*l^2)/p; 0; m*l/p];
C1 = [1 0 0 0; 0 0 1 0];
D1 = [0;0];

Q1 = diag([5000 0 100 0]);
R1 = 1;
K1 = lqr(A1,B1,Q1,R1);
Cc1 = [1 0 0 0];
Nb1 = -1/(Cc1*((A1-B1*K1)\B1));

P.single.M = M; P.single.m = m; P.single.b = b; P.single.I = I;
P.single.l = l; P.single.g = g;
P.single.A = A1; P.single.B = B1; P.single.C = C1; P.single.D = D1;
P.single.Q = Q1; P.single.R = R1; P.single.K = K1; P.single.Nbar = Nb1;
P.single.poles = eig(A1-B1*K1);

%% ---------- 二级倒立摆 ----------
m1 = 0.05;  m2 = 0.13;  m3 = 0.236;  l1 = 0.0775;  l2 = 0.25;
k12 =  86.69;  k13 = -21.62;  k17 =  6.64;
k22 = -40.31;  k23 =  39.45;  k27 = -0.088;

A2 = [0 0 0 1 0 0;
      0 0 0 0 1 0;
      0 0 0 0 0 1;
      0 0 0 0 0 0;
      0 k12 k13 0 0 0;
      0 k22 k23 0 0 0];
B2 = [0;0;0;1;k17;k27];
C2 = [1 0 0 0 0 0;
      0 1 0 0 0 0;
      0 0 1 0 0 0];
D2 = zeros(3,1);

Q2 = diag([1000 0 0 0 100 100]);
R2 = 1;
K2 = lqr(A2,B2,Q2,R2);
Cc2 = [1 0 0 0 0 0];
Nb2 = -1/(Cc2*((A2-B2*K2)\B2));

P.double.M = M; P.double.m1 = m1; P.double.m2 = m2; P.double.m3 = m3;
P.double.l1 = l1; P.double.l2 = l2; P.double.g = g;
P.double.A = A2; P.double.B = B2; P.double.C = C2; P.double.D = D2;
P.double.Q = Q2; P.double.R = R2; P.double.K = K2; P.double.Nbar = Nb2;
P.double.poles = eig(A2-B2*K2);
P.double.k = [k12 k13 k17; k22 k23 k27];
end
