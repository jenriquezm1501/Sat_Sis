% =========================================================================
% apply_ngso_channel.m (CORREGIDO)
% =========================================================================
function [channel_signal] = apply_ngso_channel(input_signal, Fs, doppler_rate, k_factor, max_phase_noise)
% apply_ngso_channel: Aplica un modelo de canal NGSO de alta fidelidad.
%
% Args:
%   input_signal (vector): Señal QPSK de entrada.
%   Fs (double): Tasa de muestreo.
%   doppler_rate (double): Tasa de cambio del Doppler (Hz/s).
%   k_factor (double): Factor K Rician (dB).
%   max_phase_noise (double): Desviación estándar del ruido de fase (radianes).
%
% Returns:
%   channel_signal (vector): Señal después de pasar por el canal.
%
% Basado en las Secciones 2.2.2 y 4.1.3 de la Tesis.

    % --- 1. Desplazamiento Doppler Variable (Efecto NGSO) ---
    t = (0:length(input_signal)-1)' / Fs;
    variable_doppler_shift = doppler_rate * t; 
    doppler_component = exp(1j * 2 * pi * variable_doppler_shift .* t);
    
    % --- 2. Desvanecimiento Rician (Enlace LOS) ---
    K_linear = 10^(k_factor / 10); % Convertir K de dB a lineal
    
    rician_chan = comm.RicianChannel(...
        'SampleRate', Fs, ...
        'KFactor', K_linear, ...
        'MaximumDopplerShift', 5, ... 
        'PathDelays', 0, ...
        'AveragePathGains', 0);
    
    faded_signal = rician_chan(input_signal);
    % ch_response = rician_chan.channelresp; % <- LÍNEA ELIMINADA (Error)

    % --- 3. Ruido de Fase (Inestabilidad del LNB) ---
    phase_noise_vec = cumsum(randn(size(faded_signal)) * sqrt(max_phase_noise));
    phase_noise_component = exp(1j * phase_noise_vec);

    % --- 4. Aplicar Efectos Combinados (Eq. 2.5) ---
    channel_signal = faded_signal .* doppler_component .* phase_noise_component;
    
end