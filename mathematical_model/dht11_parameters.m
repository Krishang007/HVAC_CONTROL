function p = dht11_parameters()
% DHT11 model defaults. Apply with model workspace assignin or SimulationInput.
p.Ts_sensor = 10;          % s
p.sensor_resolution = 1;  % degC
p.sensor_accuracy = 2;    % degC, total budget in bounded tests
p.sensor_bias = 0;        % degC
p.noise_variance = 0.04;  % degC^2 before rounding
p.noise_seed = 42;
p.bounded_test = 0;       % 1 limits combined offset before rounding
p.ideal_sensor = 0;       % 1 bypasses offset and quantization
p.fault_mode = 0;         % 0 healthy, 1 frozen, 2 dropout, 3 out of range
p.fault_start = 1200;     % s, inclusive
p.fault_end = 1800;       % s, exclusive
p.stuck_value = 17;
p.invalid_value = 65;
p.valid_min = 0;
p.valid_max = 50;
end
