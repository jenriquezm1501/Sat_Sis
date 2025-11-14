% Guardar como: +Interference/add_broadband_jamming.m

function [jammed_signal] = add_broadband_jamming(input_signal, J_S_dB)
% add_broadband_jamming: Añade Jamming de Ruido de Banda Ancha (BBNJ).
%
% Modela un proceso de ruido J_BBA(t) con potencia P_J >> P_N.
%
% Args:
%   input_signal (vector): Señal de entrada (ya afectada por el canal).
%   J_S_dB (double): Relación Jammer-a-Señal (J/S) en dB.
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia BBNJ.
%

    % 1. Calcular la potencia de la señal
    signal_power_watts = mean(abs(input_signal).^2);
    signal_power_dBm = 10 * log10(signal_power_watts / 1e-3); % Convertir a dBm
    
    % 2. Calcular la potencia del jammer (ruido)
    % J/S = P_J_dBm - P_S_dBm  =>  P_J_dBm = J/S_dB + P_S_dBm
    jammer_power_dBm = J_S_dB + signal_power_dBm;
    
    % 3. Usar la función 'awgn' de MATLAB para añadir el ruido
    % 'awgn' toma la potencia de la *señal* y la SNR.
    % Aquí, la "SNR" es la Señal-a-Jammer (S/J), que es -J/S.
    S_J_dB = -J_S_dB;
    
    % Añadimos el ruido (jammer) a la señal de entrada
    jammed_signal = awgn(input_signal, S_J_dB, 'measured');

end