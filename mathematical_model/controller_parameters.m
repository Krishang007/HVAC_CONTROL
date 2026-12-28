function p = controller_parameters()
% Thermostat defaults (on/off control with hysteresis).
p.T_set = 21;       % degC
p.hysteresis = 1;   % degC, total width centred on T_set
p.Q_max = 2000;     % W, heater power when on
end
