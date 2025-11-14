% Guardar como: +Interference/add_atmospheric_interference.m (CORREGIDO)

function [jammed_signal] = add_atmospheric_interference(input_signal, Fs, I_S_dB, alpha)
% add_atmospheric_interference: Añade Interferencia Atmosférica (Ruido Coloreado).
%
% Modela ruido n_atm(t) con un perfil de DEP 1/f^alpha, simulando
% turbulencia y centelleo, como se describe en la Sección 2.2.2
% y la Tabla A.3. [cite: 1570, 1603]
%
% Args:
%   input_signal (vector): Señal de interés (ya afectada por el canal).
%   Fs (double): Tasa de muestreo (No usado por dsp.ColoredNoise, pero bueno para contexto).
%   I_S_dB (double): Relación Interferencia-a-Señal (I/S) en dB.
%   alpha (double): Exponente del perfil 1/f^alpha (0.5 a 1.5).
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia Atmosférica.
%

    % 1. Calcular la potencia de la interferencia deseada
    signal_power_watts = mean(abs(input_signal).^2);
    interferer_power_watts = signal_power_watts * (10^(I_S_dB / 10));

    % 2. Crear el objeto de Ruido Coloreado (requiere DSP System Toolbox)
    % *** CORRECCIÓN ***: 'SampleRate' no es una propiedad válida.
    c_noise = dsp.ColoredNoise( ...
        'InverseFrequencyPower', alpha, ...
        'SamplesPerFrame', length(input_signal));
        
    % 3. Generar el vector de ruido
    noise_vec = c_noise();
    
    % 4. Escalar el ruido a la potencia correcta
    current_noise_power = mean(abs(noise_vec).^2);
    scaling_factor = sqrt(interferer_power_watts / current_noise_power);
    
    jammer_signal = noise_vec * scaling_factor;

    % 5. Superponer la interferencia a la señal
    jammed_signal = input_signal + jammer_signal;

end