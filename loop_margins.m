function R = loop_margins(A,B,K)
%LOOP_MARGINS  回路 L(s)=K(sI-A)^(-1)B 的稳定裕度与灵敏度峰值
%   R.PM   : 相位裕度 (deg)，在幅值穿越频率处
%   R.wc   : 幅值穿越频率 (rad/s)
%   R.GMup : 向上幅值裕度 (dB)，回路增益放大多少倍后失稳（LQR 理论上为 Inf）
%   R.GMdn : 向下幅值裕度 (dB)，回路增益缩小多少倍后失稳
%   R.Ms   : 灵敏度函数峰值 max|1/(1+L(jw))|
%   注：对象含不稳定极点，Nyquist 判据不能简单用“负实轴穿越”读增益裕度，
%       故此处用闭环特征值随回路增益 k 变化的扫描确定 k 的稳定区间。

%% 频响：相位裕度与灵敏度峰值
w = logspace(-2,3,8000);
n = size(A,1);
L = zeros(1,numel(w));
for i = 1:numel(w)
    L(i) = K*(((1j*w(i))*eye(n) - A)\B);
end
mag = abs(L);

R.PM = NaN; R.wc = NaN;
idx = find(mag(1:end-1) >= 1 & mag(2:end) < 1, 1);
if ~isempty(idx)
    m1 = log(mag(idx)); m2 = log(mag(idx+1));
    R.wc = exp(log(w(idx)) + (0-m1)*(log(w(idx+1))-log(w(idx)))/(m2-m1));
    phc = interp1(w(idx:idx+1), unwrap(angle(L(idx:idx+1)))*180/pi, R.wc);
    pm  = mod(180 + phc, 360);
    if pm > 180, pm = pm - 360; end
    R.PM = pm;
end
R.Ms = max(1./abs(1+L));

%% 幅值裕度：扫描回路增益 k，闭环 A - k*B*K 的稳定性
ks = logspace(-1.5,3,700);
st = false(size(ks));
for i = 1:numel(ks)
    st(i) = all(real(eig(A - ks(i)*B*K)) < 0);
end
R.GMup = Inf; R.GMdn = Inf;

iUp = find(ks >= 1);
if any(~st(iUp))
    j = iUp(find(~st(iUp),1));
    a = ks(j-1); b = ks(j);           % a 稳定，b 不稳定
    for it = 1:40
        c = (a+b)/2;
        if all(real(eig(A - c*B*K)) < 0), a = c; else, b = c; end
    end
    R.GMup = 20*log10(a);
end

iDn = find(ks <= 1);
if any(~st(iDn))
    j = iDn(find(~st(iDn),1,'last'));
    a = ks(j); b = ks(j+1);           % a 不稳定，b 稳定
    for it = 1:40
        c = (a+b)/2;
        if all(real(eig(A - c*B*K)) < 0), b = c; else, a = c; end
    end
    R.GMdn = 20*log10(b);
end
end
