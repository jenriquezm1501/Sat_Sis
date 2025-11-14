% =========================================================================
% generate_dataset.m
% =========================================================================
% Script principal para la Fase 1: Generación del Dataset Sintético.
% Este script genera las formas de onda (limpias e interferidas), aplica
% los efectos del canal NGSO de alta fidelidad y las guarda en .mat
% para alimentar el Motor de IA (Segmento Terrestre).
%
% Basado en la Metodología de la Sección 3.3.1 [cite: 962] y los parámetros
% de las Tablas A.1, A.2, A.3 [cite: 1556-1605].
% =========================================================================

clear; close all; clc;

% --- 1. Parámetros Globales de Simulación ---
% addpath('Interference'); % Añadir el paquete de interferencias

% Parámetros de la señal
Fs = 20e6;                 % Tasa de muestreo (ej. 20 MHz)
samples_per_frame = 4096;  % Longitud de cada muestra (buen tamaño para FFT/espectrograma)
M = 4;                     % Orden de modulación (QPSK) [cite: 1557, 1589]
pulse_shape_rolloff = 0.25;% Rolloff del filtro RRC (típico de DVB-S2X)

% Parámetros del Dataset
output_dir = 'dataset_v1'; % Directorio de salida
num_frames_per_class = 1000; % Muestras por cada clase
SNR_base_dB = 25;          % SNR del ruido térmico (n_AWGN(t)) [cite: 768]

% --- 2. Definición de Clases y Etiquetas ---
% En generate_dataset.m (aprox. línea 31)
classes_to_generate = {
    'Clean',            % Etiqueta 0
    'SweepJamming',     % Etiqueta 1
    'PulsedJamming',    % Etiqueta 2
    'CWJamming',        % Etiqueta 3
    'BroadbandJamming',  % Etiqueta 4
    'CoChannel',         % Etiqueta 5
    'AdjacentChannel',   % Etiqueta 6
    'Atmospheric'       % Etiqueta 7
};

% Crear directorio de salida
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

fprintf('Iniciando la generación del dataset...\n');

% --- 3. Bucle Principal de Generación ---
for c = 1:length(classes_to_generate)
    current_class = classes_to_generate{c};
    label_id = c - 1; % Empezamos con etiqueta 0 para 'Clean'
    
    fprintf('Generando Clase: %s (Etiqueta %d)...\n', current_class, label_id);
    
    class_dir = fullfile(output_dir, current_class);
    if ~exist(class_dir, 'dir')
        mkdir(class_dir);
    end
    
    for i = 1:num_frames_per_class
        % --- A. Aleatorización de Parámetros (¡Clave de la Tesis!) ---
        % Randomizamos los parámetros del canal para CADA muestra
        % Rangos basados en las Tablas A.1 y A.2 [cite: 1556-1567, 1589-1599]
        k_factor_rand = 8 + (15-8) * rand(); % K-Factor Rician (8 a 15 dB) [cite: 1560, 1593]
        doppler_rate_rand = 10e3 + (50e3-10e3) * rand(); % Tasa Doppler (10-50 kHz/s) [cite: 1562, 1595]
        phase_noise_rand = 0.01 + (0.05-0.01) * rand(); % Ruido de Fase (0.01-0.05 rad) [cite: 1561, 1594]
        
        % --- B. Generar Señal Base (QPSK) ---
        signal_tx = create_qpsk_signal(samples_per_frame, M, pulse_shape_rolloff, Fs);
        
        % --- C. Aplicar Canal NGSO (h_ch(t) * s(t)) ---
        signal_ch = apply_ngso_channel(signal_tx, Fs, doppler_rate_rand, k_factor_rand, phase_noise_rand);
        
        % --- D. Aplicar Interferencia (J_i(t)) ---
        switch current_class
            case 'Clean'
                % No se añade interferencia, la señal solo tiene los efectos del canal
                signal_jammed = signal_ch;
                
            case 'SweepJamming'
                % Aleatorizar parámetros de interferencia (Tabla A.2) [cite: 1567, 1599]
                J_S_rand = -10 + (30 - (-10)) * rand(); % J/S (-10 a +30 dB) [cite: 1564, 1596]
                k_rand = 1e6 + (20e6 - 1e6) * rand(); % Tasa de barrido (1-20 MHz/s)
                f_start_rand = (Fs/4) * (2*rand() - 1); % Frecuencia inicial (-Fs/4 a +Fs/4)
                
                signal_jammed = Interference.add_sweep_jamming(signal_ch, Fs, J_S_rand, k_rand, f_start_rand);
            
            case 'PulsedJamming'
            % Aleatorizar parámetros de interferencia (Tabla A.2) [cite: 1599]
                J_S_rand = -10 + (30 - (-10)) * rand(); % J/S (-10 a +30 dB)
                f_J_rand = (Fs/4) * (2*rand() - 1);  % Frecuencia del jammer (-Fs/4 a +Fs/4)
                duty_cycle_rand = 0.1 + (0.75 - 0.1) * rand(); % Ciclo de trabajo (10% a 75%)
                pulse_freq_rand = 100 + (1000 - 100) * rand(); % Frecuencia del pulso (100 Hz a 1 kHz)

                signal_jammed = Interference.add_pulsed_jamming(signal_ch, Fs, J_S_rand, f_J_rand, duty_cycle_rand, pulse_freq_rand);% ... (Aquí añadiremos 'case 'PulsedJamming'', 'case 'CWJamming'', etc.)
    % ... (después del 'case 'PulsedJamming'')
    
            case 'CWJamming'
                % Aleatorizar parámetros de interferencia (Tabla A.2)
                J_S_rand = -10 + (30 - (-10)) * rand(); % J/S (-10 a +30 dB)
                f_J_rand = (Fs/4) * (2*rand() - 1);  % Frecuencia del jammer (-Fs/4 a +Fs/4)
    
                signal_jammed = Interference.add_cw_jamming(signal_ch, Fs, J_S_rand, f_J_rand);
    
            case 'BroadbandJamming'
                % Aleatorizar parámetros de interferencia (Tabla A.2)
                J_S_rand = -10 + (30 - (-10)) * rand(); % J/S (-10 a +30 dB)
    
                signal_jammed = Interference.add_broadband_jamming(signal_ch, J_S_rand);

          % ... (después del 'case 'BroadbandJamming'')

            case 'CoChannel'
                % Aleatorizar parámetros de interferencia (Tabla A.3) [cite: 1604]
                I_S_rand = -10 + (5 - (-10)) * rand(); % I/S (-10 a +5 dB) [cite: 1565, 1597]
                delta_f_rand = 100 + (1000 - 100) * rand(); % Offset frec. (100-1000 Hz)
                delay_tau_rand = (1e-6) + (10e-6 - 1e-6) * rand(); % Retardo (1-10 us)
    
                signal_jammed = Interference.add_cochannel_interference(signal_ch, Fs, ...
                    I_S_rand, delta_f_rand, delay_tau_rand, M, pulse_shape_rolloff);


        % ... (después del 'case 'CoChannel'')
    
            case 'AdjacentChannel'
                % Aleatorizar parámetros de interferencia (Tabla A.3)
                I_S_rand = -10 + (5 - (-10)) * rand(); % I/S (-10 a +5 dB)
    
                % Espaciado del canal (ej. 1.5x la tasa de símbolos)
                symbol_rate = 4e6; % (Definido en create_qpsk_signal)
                channel_spacing_rand = (symbol_rate * 1.5) * (0.9 + (1.1-0.9)*rand()); 
                % Aleatoriza el signo (canal adyacente superior o inferior)
                if rand() > 0.5
                    channel_spacing_rand = -channel_spacing_rand;
                end
    
                signal_jammed = Interference.add_adjacent_channel_interference(signal_ch, Fs, ...
                    I_S_rand, channel_spacing_rand, M, pulse_shape_rolloff);
 % ... (después del 'case 'AdjacentChannel'')

            case 'Atmospheric'
                % Aleatorizar parámetros de interferencia (Tabla A.3) [cite: 1766]
                I_S_rand = -10 + (5 - (-10)) * rand(); % I/S (-10 a +5 dB)
                alpha_rand = 0.5 + (1.5 - 0.5) * rand(); % Exponente alfa (0.5 a 1.5)
    
                signal_jammed = Interference.add_atmospheric_interference(signal_ch, Fs, ...
                    I_S_rand, alpha_rand);
            
            otherwise
                error('Clase de interferencia no definida: %s', current_class);
        end
        
        % --- E. Aplicar Ruido Térmico de Fondo (n_AWGN(t)) ---
        % Este es el paso final (Eq. 2.5)[cite: 766], simula el ruido
        % del receptor (LNB).
        signal_rx = awgn(signal_jammed, SNR_base_dB, 'measured');
        
        % --- F. Guardar Muestra y Etiqueta ---
        % Guardamos la señal final (compleja) y su etiqueta
        filename = fullfile(class_dir, sprintf('%s_%04d.mat', current_class, i));
        save(filename, 'signal_rx', 'label_id', 'Fs');
        
        if mod(i, 100) == 0
            fprintf('  ... %d/%d muestras generadas.\n', i, num_frames_per_class);
        end
    end
end

fprintf('¡Generación del dataset completada!\n');