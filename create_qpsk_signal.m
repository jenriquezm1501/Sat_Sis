% Guardar como: create_qpsk_signal.m

function [signal_tx] = create_qpsk_signal(num_samples, M, rolloff, Fs)
% create_qpsk_signal: Genera una señal QPSK de banda base con pulso RRC.
%
% Args:
%   num_samples (int): Muestras de la señal de salida final.
%   M (int): Orden de modulación (ej. 4 para QPSK).
%   rolloff (double): Factor de rolloff del filtro RRC.
%   Fs (double): Tasa de muestreo.
%
% Returns:
%   signal_tx (vector): Señal QPSK compleja de banda base.

    % 1. Parámetros de la señal (ej. 4 Mbaud)
    symbol_rate = 4e6; 
    samples_per_symbol = Fs / symbol_rate;
    
    % 2. Número de símbolos necesarios
    num_symbols_needed = ceil(num_samples / samples_per_symbol);
    
    % 3. Generar datos binarios aleatorios
    data_in = randi([0 M-1], num_symbols_needed, 1);
    
    % 4. Modular QPSK
    mod_signal = pskmod(data_in, M, pi/4); % QPSK con offset de fase
    
    % 5. Crear filtro de conformación RRC (DVB-S2X)
    rrc_filter = rcosdesign(rolloff, ...
                            10, ... % 10 símbolos de span
                            samples_per_symbol, ...
                            'sqrt');
    
    % 6. Aplicar filtro (upsampling y conformado)
    signal_tx_unshaped = upfirdn(mod_signal, rrc_filter, samples_per_symbol);
    
    % 7. Asegurar la longitud de salida correcta
    signal_tx = signal_tx_unshaped(1:num_samples);
    
    % 8. Normalizar potencia (opcional pero buena práctica)
    signal_tx = signal_tx / sqrt(mean(abs(signal_tx).^2));

end