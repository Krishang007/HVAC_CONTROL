# HVAC Control
## Project overview

This project is a MATLAB/Simulink HVAC control simulation that studies room thermal behavior, DHT11 temperature measurements, and closed-loop heating control.

It models:

- Room temperature dynamics using thermal resistance and capacitance
- 10-second sensor sampling and 1 °C quantization
- Sensor bias, seeded noise, range checks, and fault injection
- A 21 °C on/off thermostat with 1 °C hysteresis
- Heater shutdown when sensor readings are invalid
- MIL verification of the thermal plant, sensor, and closed-loop controller
- CSV results and plots for repeatable test evidence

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

## Closed-loop thermostat

An on/off controller with hysteresis switches a heater using only the DHT11 reading. The heater is forced off when the reading is invalid.

```mermaid
flowchart LR
  S[Setpoint] --> H[Hysteresis thermostat] --> G[Validity gate] --> P[Thermal plant]
  P --> D[DHT11 model]
  D -->|reading| H
  D -->|valid flag| G
```

Close `DESIGN`, then run these from the repository root. The first command creates `simulink/HVAC_closed_loop.slx`.

```matlab
addpath('control','verification/mil')
build_closed_loop
results = verify_closed_loop()
```

To simulate interactively, set `R`, `C`, `T_o` and `T_initial` as above and press Run. Controller defaults are in [controller_parameters.m](mathematical_model/controller_parameters.m).

**Limitation:** a frozen but plausible reading is not detected. A real system needs an independent over-temperature cutoff.
