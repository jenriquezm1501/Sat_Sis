% Guardar como: +Interference/add_adjacent_channel_interference.m

function [jammed_signal] = add_adjacent_channel_interference(input_signal, Fs, I_S_dB, channel_spacing, M, rolloff)
% add_adjacent_channel_interference: Añade Interferencia de Canal Adyacente (ACI).
%
% Modela la interferencia de los lóbulos laterales (spill-over) de un canal
% adyacente, basado en la Sección 2.2.2.
%
% Args:
%   input_signal (vector): Señal de interés (ya afectada por el canal).
%   Fs (double): Tasa de muestreo.
%   I_S_dB (double): Relación Interferencia-a-Señal (I/S) en dB.
%   channel_spacing (double): Desfase de frecuencia del canal adyacente (Hz).
%   M (int): Orden de modulación (ej. 4 para QPSK).
%   rolloff (double): Rolloff del filtro RRC.
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia ACI.
%

    % 1. Generar la señal interferente s_I(t)
    % Usamos la misma función. Nota: La tasa de símbolos debe ser la misma
    % para que el filtro RRC coincida.
    signal_interferer_base = create_qpsk_signal(length(input_signal), M, rolloff, Fs);
    
    % 2. Aplicar el desfase de frecuencia (mover al canal adyacente)
    t = (0:length(input_signal)-1)' / Fs;
    phi_I = 2 * pi * rand(); % Fase aleatoria
    freq_offset_component = exp(1j * (2 * pi * channel_spacing .* t + phi_I));
    
    signal_interferer_shifted = signal_interferer_base .* freq_offset_component;

    % 3. Aplicar el filtro del canal adyacente (H_adj(f))
    % Esto simula la conformación de pulsos en el *otro* canal.
    % Es el "spill-over" de este filtro el que causa la ACI.
    % NOTA: En un modelo real, el filtro ya estaría aplicado antes del shift.
    % Lo aplicamos aquí para simular el efecto de banda limitada.
    
    % Para simplificar, asumimos que el filtro RRC ya está incluido
    % en 'create_qpsk_signal'. Así que 'signal_interferer_shifted'
    % ya contiene los lóbulos laterales correctos.
    
    signal_interferer = signal_interferer_shifted;
    
    % 4. Ajustar la potencia del interferente (A_I)
    signal_power_watts = mean(abs(input_signal).^2);
    interferer_power_watts = signal_power_watts * (10^(I_S_dB / 10));
    
    current_interferer_power = mean(abs(signal_interferer).^2);
    scaling_factor = sqrt(interferer_power_watts / current_interferer_power);
    
    signal_interferer_scaled = signal_interferer * scaling_factor;

    % 5. Superponer la interferencia a la señal
    jammed_signal = input_signal + signal_interferer_scaled;

end