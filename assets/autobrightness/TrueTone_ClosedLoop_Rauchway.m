%% MAE 3260 Final Group Work - True Tone
%  Frequency-domain and closed-loop PI analysis (Teddy Rauchway)
%  Brightness channel, normalized by kB so the plant has unity DC gain.
%  Disturbance d = kB * (ambient lux fluctuation), in % brightness.
clear; clc; close all;
outdir = pwd;
diary(fullfile(outdir,'matlab_console_output.txt')); diary on;

tau = 2.0;            % filter time constant [s]  (shared model)
kB  = 0.08;           % brightness gain [%/lux]   (shared model)
s   = tf('s');
P   = 1/(tau*s + 1);  % smoothing filter / plant

%% 1) Open-loop Bode plot (tau = 0.5, 2, 5 s)
f4 = figure('Name','Fig 4 - Open-loop Bode','Position',[100 100 700 520]);
bode(1/(0.5*s+1), ':', P, '-', 1/(5*s+1), '--'); grid on;
legend('\tau = 0.5 s','\tau = 2.0 s','\tau = 5.0 s','Location','southwest');
title('Open-loop smoothing filter P(s) = 1/(\taus+1)');
exportgraphics(f4, fullfile(outdir,'Fig4_OpenLoop_Bode.png'), 'Resolution', 200);

w_marks = [2*pi/3, 2*pi, 2*pi*120];   % shadow ~0.33 Hz, 1 Hz flicker, 120 Hz mains
[mag, ph] = bode(P, w_marks);
mag = squeeze(mag); ph = squeeze(ph);
fprintf('Open-loop attenuation (tau = 2 s):\n');
for i = 1:3
    fprintf('  w = %7.2f rad/s : %6.1f dB, phase %6.1f deg\n', ...
        w_marks(i), 20*log10(mag(i)), ph(i));
end

%% 2) PI design by pole-zero cancellation
Kp = 4;               % sets closed-loop time constant tau/Kp = 0.5 s
Ki = Kp/tau;          % zero at -Ki/Kp = -1/tau cancels plant pole
C  = Kp + Ki/s;
L  = C*P;                                   % loop transfer function = Kp/(tau s)
T_PI = minreal(feedback(L, 1));             % r -> y
D_PI = minreal(feedback(P, C));             % d -> y
T_P  = feedback(Kp*P, 1);                   % P-only comparison
D_P  = feedback(P, Kp);

[Gm, Pm, ~, Wcp] = margin(L);
fprintf('\nPI: Kp = %g, Ki = %g\n', Kp, Ki);
fprintf('Closed-loop poles (r->y): '); disp(pole(T_PI).');
fprintf('Phase margin = %.1f deg at %.2f rad/s, gain margin = %g\n', Pm, Wcp, Gm);

%% 3) Closed-loop reference step and disturbance rejection
t = (0:0.002:12)';
f5 = figure('Name','Fig 5 - Closed-loop step & disturbance','Position',[100 100 900 360]);
subplot(1,2,1);
plot(t, 80*step(P,t), 'k--', t, 80*step(T_P,t), t, 80*step(T_PI,t)); grid on;
yline(80, ':'); xlabel('Time (s)'); ylabel('Screen brightness B_s (%)');
title('Reference step: 0 \rightarrow 80%');
legend('Open loop','P only (K_p = 4)','PI (K_p = 4, K_i = 2)','Location','southeast');

d = -60*(t >= 1);                        % 1000 -> 250 lux, times kB = -60 %
subplot(1,2,2);
plot(t, 80+lsim(P,d,t), 'k--', t, 80+lsim(D_P,d,t), t, 80+lsim(D_PI,d,t)); grid on;
xlabel('Time (s)'); ylabel('Screen brightness B_s (%)'); ylim([10 90]);
title('Step disturbance: -60% at t = 1 s');
legend('Open loop','P only','PI','Location','east');
exportgraphics(f5, fullfile(outdir,'Fig5_ClosedLoop_Step_Disturbance.png'), 'Resolution', 200);

S_PI = stepinfo(T_PI);  S_P = stepinfo(T_P);
fprintf('\nRef step: PI ts = %.2f s, OS = %.1f%%, ess = %.2f points\n', ...
    S_PI.SettlingTime, S_PI.Overshoot, 80*(1-dcgain(T_PI)));
fprintf('Ref step: P  ts = %.2f s, ess = %.1f points\n', ...
    S_P.SettlingTime, 80*(1-dcgain(T_P)));

% 1.5 s shadow pulse (same event as Junayed's Figure 2)
dp = -60*(t >= 1 & t < 2.5);
fprintf('Shadow-pulse dip: OL %.1f, P %.1f, PI %.1f points\n', ...
    -min(lsim(P,dp,t)), -min(lsim(D_P,dp,t)), -min(lsim(D_PI,dp,t)));
fprintf('Step-disturbance steady-state error: P %.1f, PI %.2f points\n', ...
    -60*dcgain(D_P), -60*dcgain(D_PI));

%% 4) Disturbance-to-output frequency response
f6 = figure('Name','Fig 6 - Disturbance Bode','Position',[100 100 700 340]);
bodemag(P,'k--', D_P, D_PI); grid on;
legend('Open loop P(s)','P only','PI','Location','northeast');
title('Disturbance-to-output magnitude |Y/D|');
exportgraphics(f6, fullfile(outdir,'Fig6_Disturbance_Bode.png'), 'Resolution', 200);

diary off;
