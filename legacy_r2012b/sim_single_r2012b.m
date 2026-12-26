function sim_single_r2012b()
%SIM_SINGLE_R2012B  Single inverted pendulum: LQR + swing-up.
%   Compatible with MATLAB R2012b: no tiledlayout / exportgraphics / string /
%   xline / yline / table, no local functions in scripts.
%   Usage:  >> sim_single_r2012b
%   Output: fig_single_lqr.png, fig_single_swingup.png in the current folder.

clc; close all;
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultAxesFontSize',11);
set(0,'DefaultLineLineWidth',1.5);
set(0,'DefaultAxesColor','w');
set(0,'DefaultAxesXColor','k');
set(0,'DefaultAxesYColor','k');
set(0,'DefaultTextColor','k');

%% ---------- 1. Model ----------
M = 1.096;  m = 0.109;  b = 0.1;  I = 0.00223;  g = 9.8;  l = 0.25;
p = I*(M+m) + M*m*l^2;

A = [0, 1,                 0,                 0;
     0, -(I+m*l^2)*b/p,    (m^2*g*l^2)/p,     0;
     0, 0,                 0,                 1;
     0, -(m*l*b)/p,        m*g*l*(M+m)/p,     0];
B = [0; (I+m*l^2)/p; 0; m*l/p];
C = [1 0 0 0; 0 0 1 0];
D = [0; 0];

sys = ss(A,B,C,D);
fprintf('rank(ctrb) = %d, rank(obsv) = %d  (n = 4)\n', rank(ctrb(A,B)), rank(obsv(A,C)));
fprintf('open-loop poles: %s\n', mat2str(eig(A)',4));

%% ---------- 2. LQR ----------
Q = diag([5000 0 100 0]);
R = 1;
K = lqr(A,B,Q,R);
Nbar = -1/([1 0 0 0]*((A-B*K)\B));
fprintf('K = [%.4f %.4f %.4f %.4f]\n', K(1),K(2),K(3),K(4));
fprintf('Nbar = %.4f\n', Nbar);
fprintf('closed-loop poles: %s\n', mat2str(sort(eig(A-B*K))',4));

%% ---------- 3. Step response 0.2 m ----------
t = (0:0.01:5)';
Acl = A - B*K;  Bcl = B*Nbar;
[yy, tt, x] = lsim(ss(Acl,Bcl,C,0), 0.2*ones(size(t)), t, zeros(4,1));
u = Nbar*0.2 - x*K';

fig1 = figure('Color','w','Position',[100 100 900 700]);
subplot(3,1,1); plot(t, x(:,1), 'b'); grid on;
ylabel('x (m)'); title('Single pendulum LQR: cart position step 0.2 m');
subplot(3,1,2); plot(t, x(:,3)*180/pi, 'r'); grid on;
ylabel('phi (deg)');
subplot(3,1,3); plot(t, u, 'k'); grid on;
ylabel('u (N)'); xlabel('t (s)');
print(fig1,'-dpng','-r150','fig_single_lqr.png');
fprintf('step: max|phi| = %.2f deg, max|u| = %.2f N\n', ...
    max(abs(x(:,3)))*180/pi, max(abs(u)));

%% ---------- 4. Swing-up (energy method) + LQR ----------
kE = 8; kx = 4; kv = 2; Fb = 2;
dt = 0.001; T = 15; ts = (0:dt:T)';  n = length(ts);
s = zeros(n,4);  s(1,:) = [0, 0, pi-0.03, 0.1];
u2 = zeros(n,1);  inlqr = false;  t_sw = NaN;

for k = 1:n-1
    xk = s(k,1); xd = s(k,2); ph = s(k,3); phd = s(k,4);
    phw = atan2(sin(ph),cos(ph));
    E = 0.5*(I+m*l^2)*phd^2 + m*g*l*cos(ph) - m*g*l;
    if (inlqr == false) && abs(phw) < 10*pi/180 && abs(phd) < 2.5
        inlqr = true;  t_sw = ts(k);
    elseif (inlqr == true) && abs(phw) > 22*pi/180
        inlqr = false;
    end
    if inlqr
        F = -K*[xk; xd; phw; phd];
        F = max(min(F,15),-15);
    else
        F = kE*(0-E)*sign(phd*cos(ph)) - kx*xk - kv*xd;
        if abs(E) < 0.06
            F = F + Fb*sign(phd*cos(ph));
        end
        F = max(min(F,10),-10);
    end
    u2(k) = F;
    k1 = cp(s(k,:)', F, M, m, l, I, b, g);
    k2 = cp(s(k,:)' + dt/2*k1, F, M, m, l, I, b, g);
    k3 = cp(s(k,:)' + dt/2*k2, F, M, m, l, I, b, g);
    k4 = cp(s(k,:)' + dt*k3, F, M, m, l, I, b, g);
    s(k+1,:) = (s(k,:)' + dt/6*(k1 + 2*k2 + 2*k3 + k4))';
end
u2(end) = u2(end-1);
phi = atan2(sin(s(:,3)),cos(s(:,3)))*180/pi;
E = 0.5*(I+m*l^2)*s(:,4).^2 + m*g*l*cos(s(:,3)) - m*g*l;

fig2 = figure('Color','w','Position',[100 100 900 800]);
subplot(4,1,1); plot(ts, phi, 'b'); grid on; hold on;
plot([t_sw t_sw],[-180 180],'r--');
ylabel('phi (deg)'); axis([0 T -190 190]);
title('Single pendulum swing-up (energy method) then LQR');
subplot(4,1,2); plot(ts, s(:,1), 'b'); grid on; hold on;
plot([t_sw t_sw],[-0.5 0.5],'r--');
plot([0 T],[0.4 0.4],'r:'); plot([0 T],[-0.4 -0.4],'r:');
ylabel('x (m)'); axis([0 T -0.5 0.5]);
subplot(4,1,3); plot(ts, u2, 'k'); grid on;
ylabel('u (N)'); axis([0 T -18 18]);
subplot(4,1,4); plot(ts, E, 'm'); grid on;
ylabel('E (J)'); xlabel('t (s)');
print(fig2,'-dpng','-r150','fig_single_swingup.png');
fprintf('swing-up: t_sw = %.2f s, max|x| = %.3f m, max|u| = %.2f N\n', ...
    t_sw, max(abs(s(:,1))), max(abs(u2)));

end

%% ---------- subfunction ----------
function ds = cp(s, F, M, m, l, I, b, g)
    x = s(1); xd = s(2); ph = s(3); phd = s(4);
    A11 = M+m;      A12 = -m*l*cos(ph);
    A21 = A12;      A22 = I + m*l^2;
    b1 = F - b*xd - m*l*phd^2*sin(ph);
    b2 = m*g*l*sin(ph);
    sol = [A11 A12; A21 A22]\[b1; b2];
    ds = [xd; sol(1); phd; sol(2)];
end
