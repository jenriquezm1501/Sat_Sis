% Guardar como: +Interference/add_cw_jamming.m

function [jammed_signal] = add_cw_jamming(input_signal, Fs, J_S_dB, f_J)
% add_cw_jamming: Añade Jamming de Tono Continuo (CW) a una señal.
%
% Implementa la Ecuación 2.1 de la Tesis.
%
% Args:
%   input_signal (vector): Señal de entrada (ya afectada por el canal).
%   Fs (double): Tasa de muestreo.
%   J_S_dB (double): Relación Jammer-a-Señal (J/S) en dB.
%   f_J (double): Frecuencia del jammer de tono (Hz).
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia CW.
%

    % 1. Calcular Amplitud del Jammer (A_J)
    signal_power_watts = mean(abs(input_signal).^2);
    jammer_power_watts = signal_power_watts * (10^(J_S_dB / 10));
    A_J = sqrt(2 * jammer_power_watts); % Amplitud para una sinusoide

    % 2. Generar vector de tiempo
    t = (0:length(input_signal)-1)' / Fs;

    % 3. Generar Jammer de Tono Continuo (J_CW(t)) (Eq. 2.1)
    phi_J = 2 * pi * rand(); % Fase aleatoria
    jammer_signal = A_J * cos(2 * pi * f_J .* t + phi_J);

    % 4. Superponer la interferencia a la señal
    jammed_signal = input_signal + jammer_signal;

end