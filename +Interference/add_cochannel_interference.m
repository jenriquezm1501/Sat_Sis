% Guardar como: +Interference/add_cochannel_interference.m

function [jammed_signal] = add_cochannel_interference(input_signal, Fs, I_S_dB, delta_f, delay_tau, M, rolloff)
% add_cochannel_interference: Añade Interferencia Co-canal (CCI).
%
% Implementa la Ecuación 2.4 de la Tesis.
%
% Args:
%   input_signal (vector): Señal de interés (ya afectada por el canal).
%   Fs (double): Tasa de muestreo.
%   I_S_dB (double): Relación Interferencia-a-Señal (I/S) en dB.
%   delta_f (double): Pequeño desfase de frecuencia (Hz).
%   delay_tau (double): Retardo de la señal interferente (segundos).
%   M (int): Orden de modulación (ej. 4 para QPSK).
%   rolloff (double): Rolloff del filtro RRC.
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia CCI.
%

    % 1. Generar la señal interferente s_I(t)
    % Usamos la misma función que para la señal de interés.
    signal_interferer = create_qpsk_signal(length(input_signal), M, rolloff, Fs);
    
    % 2. Aplicar retardo (delay_tau)
    % Convertimos el retardo en segundos a muestras
    delay_samples = round(delay_tau * Fs);
    % Aplicamos el retardo (simple shift)
    signal_interferer = circshift(signal_interferer, delay_samples);

    % 3. Aplicar desfase de frecuencia (delta_f) y fase (phi_I)
    t = (0:length(input_signal)-1)' / Fs;
    phi_I = 2 * pi * rand(); % Fase aleatoria independiente
    freq_phase_offset = exp(1j * (2 * pi * delta_f .* t + phi_I));
    signal_interferer = signal_interferer .* freq_phase_offset;

    % 4. Ajustar la potencia del interferente (A_I)
    % Medimos la potencia de la señal de interés
    signal_power_watts = mean(abs(input_signal).^2);
    
    % Calculamos la potencia deseada del interferente
    interferer_power_watts = signal_power_watts * (10^(I_S_dB / 10));
    
    % Medimos la potencia actual del interferente y escalamos
    current_interferer_power = mean(abs(signal_interferer).^2);
    scaling_factor = sqrt(interferer_power_watts / current_interferer_power);
    
    signal_interferer_scaled = signal_interferer * scaling_factor;

    % 5. Superponer la interferencia a la señal
    jammed_signal = input_signal + signal_interferer_scaled;

end