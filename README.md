# HVAC Control

This MATLAB and Simulink project models how a room warms or cools under constant heating power. It compares the room temperature with a simulated DHT11 reading so you can study sampling, rounding, noise, and sensor faults.

## Run the model

Open MATLAB with Simulink installed and set the current folder to the repository root. Earlier verification used MATLAB R2025b. Run this example in the Command Window.

```matlab
open_system('simulink/DESIGN.slx')
R = 0.01;          % Thermal resistance (K/W)
C = 180000;        % Thermal capacitance (J/K)
Qh = 1000;         % Heating power (W)
T_o = 10;          % Outdoor temperature (deg C)
T_initial = 18;    % Initial room temperature (deg C)
out = sim('DESIGN', 'StopTime', '7200');
```

Open **Scope** to compare the plant and sensor temperatures. **Error and validity** shows the measurement error and whether the sensor reading is valid.

The room approaches an equilibrium temperature of `T_o + R * Qh` with a time constant of `R * C`. In this example, the room starts at 18 °C and reaches about 19.96 °C after two hours. Set `Qh = 0` and rerun the simulation to see the room cool toward 10 °C.

## Verify the sensor

With `DESIGN` open and stopped, run the model-in-the-loop tests from the repository root.

```matlab
addpath('verification/mil')
results = verify_dht11()
```

The tests cover ideal readings, bias, noise, frozen readings, dropouts, and out-of-range values. They write results to `verification/reports/` and test vectors to `verification/test_vectors/`. The [sensor parameter function](mathematical_model/dht11_parameters.m) defines the test defaults, including a 10-second sampling interval and 1 °C resolution.

The older `verification/run_thermal_mil.m` script expects the integrator at the top level of the diagram. The current [Simulink model](simulink/DESIGN.slx) places it inside **Thermal Plant**.
