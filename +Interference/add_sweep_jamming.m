% Guardar como: +Interference/add_sweep_jamming.m

function [jammed_signal] = add_sweep_jamming(input_signal, Fs, J_S_dB, sweep_rate, f_start)
% add_sweep_jamming: Añade Jamming de Barrido (LFM) a una señal.
%
% Implementa la Ecuación 2.3 de la Tesis (Jamming LFM) 
%
% Args:
%   input_signal (vector): Señal de entrada (ya afectada por el canal).
%   Fs (double): Tasa de muestreo.
%   J_S_dB (double): Relación Jammer-a-Señal (J/S) en dB.
%   sweep_rate (double): Tasa de barrido 'k' (Hz/s)[cite: 746].
%   f_start (double): Frecuencia inicial del barrido (Hz).
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia LFM.
%

    % 1. Calcular Amplitud del Jammer (A_J) desde J/S
    signal_power_watts = mean(abs(input_signal).^2);
    jammer_power_watts = signal_power_watts * (10^(J_S_dB / 10));
    A_J = sqrt(2 * jammer_power_watts); % Amplitud para una sinusoide

    % 2. Generar vector de tiempo
    t = (0:length(input_signal)-1)' / Fs;

    % 3. Implementar Ecuación 2.3 (LFM)
    % J_LFM(t) = A_J * cos(2*pi*(f_c + 0.5*k*t)*t + phi_J)
    % f_c aquí es f_start
    phi_J = 2 * pi * rand(); % Fase aleatoria
    
    % Argumento de la fase: 2*pi * (f_start*t + 0.5*k*t^2)
    phase_argument = 2 * pi * (f_start .* t + 0.5 * sweep_rate .* (t.^2));
    
    jammer_signal = A_J * cos(phase_argument + phi_J);

    % 4. Superponer la interferencia a la señal (Eq. 2.5)
    jammed_signal = input_signal + jammer_signal;

end