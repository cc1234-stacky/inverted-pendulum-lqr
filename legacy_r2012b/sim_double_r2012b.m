function sim_double_r2012b()
%SIM_DOUBLE_R2012B  Double inverted pendulum: LQR + swing-up.
%   Compatible with MATLAB R2012b (no tiledlayout / exportgraphics / string /
%   xline / table, no local functions in scripts).
%   Usage:  >> sim_double_r2012b
%   Output: fig_double_lqr.png, fig_double_swingup.png in the current folder.
%
%   Nonlinear model (matches the linearised coefficients given in the lab
%   manual exactly):  M(th)*thdd = [g1*sin(th1); g2*sin(th2)] + Coriolis + B*u
%   State: [x; xdot; th1; th2; dth1; dth2],  u = cart acceleration (m/s^2)

clc; close all;
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultAxesFontSize',11);
set(0,'DefaultLineLineWidth',1.5);
set(0,'DefaultAxesColor','w');
set(0,'DefaultAxesXColor','k');
set(0,'DefaultAxesYColor','k');
set(0,'DefaultTextColor','k');

%% ---------- 1. Linear model (from the manual) ----------
k12 =  86.69;  k13 = -21.62;  k17 =  6.64;
k22 = -40.31;  k23 =  39.45;  k27 = -0.088;

A = [0 0 0 1 0 0;
     0 0 0 0 1 0;
     0 0 0 0 0 1;
     0 0 0 0 0 0;
     0 k12 k13 0 0 0;
     0 k22 k23 0 0 0];
B = [0;0;0;1;k17;k27];
C = [1 0 0 0 0 0; 0 1 0 0 0 0; 0 0 1 0 0 0];
D = zeros(3,1);

fprintf('rank(ctrb) = %d, rank(obsv) = %d  (n = 6)\n', rank(ctrb(A,B)), rank(obsv(A,C)));
fprintf('open-loop poles: %s\n', mat2str(sort(eig(A))',4));

%% ---------- 2. LQR ----------
Q = diag([1000 0 0 0 100 100]);
R = 1;
K = lqr(A,B,Q,R);
Nbar = -1/([1 0 0 0 0 0]*((A-B*K)\B));
fprintf('K = [%.4f %.4f %.4f %.4f %.4f %.4f]\n', K(1),K(2),K(3),K(4),K(5),K(6));
fprintf('Nbar = %.4f\n', Nbar);
fprintf('closed-loop poles: %s\n', mat2str(sort(eig(A-B*K))',4));

%% ---------- 3. Step response 0.1 m ----------
t = (0:0.01:8)';
Acl = A - B*K;  Bcl = B*Nbar;
[yy, tt, x] = lsim(ss(Acl,Bcl,C,0), 0.1*ones(size(t)), t, zeros(6,1));
u = Nbar*0.1 - x*K';

fig1 = figure('Color','w','Position',[100 100 900 760]);
subplot(3,1,1); plot(t, x(:,1), 'b'); grid on;
ylabel('x (m)'); title('Double pendulum LQR: cart position step 0.1 m');
subplot(3,1,2); plot(t, x(:,2)*180/pi, 'r'); grid on; hold on;
plot(t, x(:,3)*180/pi, 'm'); grid on;
ylabel('theta (deg)'); legend('theta1','theta2');
subplot(3,1,3); plot(t, u, 'k'); grid on;
ylabel('u (m/s^2)'); xlabel('t (s)');
print(fig1,'-dpng','-r150','fig_double_lqr.png');
fprintf('step: max|theta1| = %.2f deg, max|u| = %.2f m/s^2\n', ...
    max(abs(x(:,2)))*180/pi, max(abs(u)));

%% ---------- 4. Swing-up: resonance + LQR ----------
% build the nonlinear model from the same k coefficients (do not use rounded
% constants: the double pendulum is chaotic and tiny differences change the result)
A22g = [k12 k13; k22 k23];   B2g = [k17; k27];
a1 = 1;
a2 = -a1*A22g(1,2)/A22g(2,2);
a3 = -a2*A22g(1,1)/A22g(2,1);
M0 = [a1 a2; a2 a3];
gg = diag(M0*A22g)';
sc = 0.02;
p.a1 = a1*sc;  p.a2 = a2*sc;  p.a3 = a3*sc;
p.g1 = gg(1)*sc;  p.g2 = gg(2)*sc;
Bv = M0*B2g*sc;  p.b1 = Bv(1);  p.b2 = Bv(2);
Aex = 8; wex = 4.5; kx = 30; kv = 15;
dt = 0.001; T = 35; ts = (0:dt:T)';  n = length(ts);
s = zeros(n,4);  s(1,:) = [pi-0.02, pi-0.02, 0.02, 0.02];
xpos = 0;  xd = 0;  xs = zeros(n,1);  u2 = zeros(n,1);
inlqr = false;  t_sw = NaN;

for k = 1:n-1
    th1 = s(k,1); th2 = s(k,2);
    w1 = atan2(sin(th1),cos(th1));  w2 = atan2(sin(th2),cos(th2));
    if (inlqr == false) && abs(w1) < 10*pi/180 && abs(w2) < 10*pi/180 && ...
            abs(s(k,3)) < 3 && abs(s(k,4)) < 3
        inlqr = true;  t_sw = ts(k);
    elseif (inlqr == true) && (abs(w1) > 25*pi/180 || abs(w2) > 25*pi/180)
        inlqr = false;
    end
    if inlqr
        F = -K*[xpos; w1; w2; xd; s(k,3); s(k,4)];
        F = max(min(F,15),-15);
    else
        fac = max(0, 1 - max(0, abs(xpos)-0.25)/0.10);
        F = Aex*fac*sin(wex*ts(k)) - kx*xpos - kv*xd;
        F = max(min(F,10),-10);
    end
    u2(k) = F;
    k1 = dp(s(k,:)', F, p);
    k2 = dp(s(k,:)' + dt/2*k1, F, p);
    k3 = dp(s(k,:)' + dt/2*k2, F, p);
    k4 = dp(s(k,:)' + dt*k3, F, p);
    s(k+1,:) = (s(k,:)' + dt/6*(k1 + 2*k2 + 2*k3 + k4))';
    xpos = xpos + dt*xd + dt^2/2*F;
    xd = xd + dt*F;
    xs(k) = xpos;
end
u2(end) = u2(end-1);
xs(end) = xs(end-1);
th1d = atan2(sin(s(:,1)),cos(s(:,1)))*180/pi;
th2d = atan2(sin(s(:,2)),cos(s(:,2)))*180/pi;
E = zeros(n,1);
for k = 1:n
    E(k) = energy(s(k,:), p);
end

fig2 = figure('Color','w','Position',[100 100 900 800]);
subplot(4,1,1); plot(ts, th1d, 'r'); grid on; hold on;
plot(ts, th2d, 'm'); plot([t_sw t_sw],[-180 180],'k--');
ylabel('theta (deg)'); axis([0 T -200 200]);
title('Double pendulum swing-up (resonance) then LQR');
legend('theta1','theta2');
subplot(4,1,2); plot(ts, xs, 'b'); grid on; hold on;
plot([t_sw t_sw],[-0.5 0.5],'k--');
plot([0 T],[0.4 0.4],'r:'); plot([0 T],[-0.4 -0.4],'r:');
ylabel('x (m)'); axis([0 T -0.6 0.6]);
subplot(4,1,3); plot(ts, u2, 'k'); grid on;
ylabel('u (m/s^2)'); axis([0 T -18 18]);
subplot(4,1,4); plot(ts, E, 'm'); grid on;
ylabel('E (J)'); xlabel('t (s)');
print(fig2,'-dpng','-r150','fig_double_swingup.png');
fprintf('swing-up: t_sw = %.2f s, max|x| = %.3f m, max|u| = %.2f\n', ...
    t_sw, max(abs(xs)), max(abs(u2)));
fprintf('final: th1 = %.2f deg, th2 = %.2f deg, x = %.3f m\n', ...
    th1d(end), th2d(end), xs(end));

end

%% ---------- subfunctions ----------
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
