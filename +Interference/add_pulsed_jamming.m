% Guardar como: +Interference/add_pulsed_jamming.m

function [jammed_signal] = add_pulsed_jamming(input_signal, Fs, J_S_dB, f_J, duty_cycle, pulse_freq)
% add_pulsed_jamming: Añade Jamming Pulsado (CW intermitente) a una señal.
%
% Implementa la Ecuación 2.2 de la Tesis: J_P(t) = J_CW(t) * p(t)
%
% Args:
%   input_signal (vector): Señal de entrada (ya afectada por el canal).
%   Fs (double): Tasa de muestreo.
%   J_S_dB (double): Relación Jammer-a-Señal (J/S) en dB.
%   f_J (double): Frecuencia del jammer de tono (Hz).
%   duty_cycle (double): Ciclo de trabajo (D) del pulso (0.1 a 0.75).
%   pulse_freq (double): Frecuencia del tren de pulsos (Hz).
%
% Returns:
%   jammed_signal (vector): Señal + Interferencia Pulsada.
%

    % 1. Calcular Amplitud del Jammer (A_J)
    % Nota: La potencia del jammer debe ajustarse por el ciclo de trabajo,
    % ya que solo está "encendido" una fracción del tiempo.
    signal_power_watts = mean(abs(input_signal).^2);
    jammer_power_watts_avg = signal_power_watts * (10^(J_S_dB / 10));
    
    % La potencia PICO (cuando está encendido) es Potencia_Avg / Duty_Cycle
    jammer_power_watts_peak = jammer_power_watts_avg / duty_cycle;
    A_J = sqrt(2 * jammer_power_watts_peak); % Amplitud pico de la sinusoide

    % 2. Generar vector de tiempo
    t = (0:length(input_signal)-1)' / Fs;

    % 3. Generar Jammer de Tono Continuo (J_CW(t))
    phi_J = 2 * pi * rand(); % Fase aleatoria
    jammer_cw = A_J * cos(2 * pi * f_J .* t + phi_J);

    % 4. Generar Tren de Pulsos Rectangular (p(t))
    % Usamos la función 'square' de MATLAB.
    % 'square(2*pi*f*t, D)' genera una onda cuadrada con ciclo de trabajo D.
    % La normalizamos de 0 a 1 (en lugar de -1 a 1).
    p_t_unipolar = 0.5 * (square(2 * pi * pulse_freq .* t, duty_cycle * 100) + 1);

    % 5. Modular el Jammer (Eq. 2.2)
    jammer_signal = jammer_cw .* p_t_unipolar;

    % 6. Superponer la interferencia a la señal
    jammed_signal = input_signal + jammer_signal;

end