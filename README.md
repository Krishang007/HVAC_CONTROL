# HVAC Control

This project combines a MATLAB/Simulink HVAC control simulation with ESP32 firmware for reading a DHT11 temperature and humidity sensor.

The simulation models room thermal behavior, sensor effects, and closed-loop heating control. The basic ESP32 firmware reads a physical DHT11 and streams readings over USB serial; it does not control a heater.

## Project overview

The simulation includes:

- Room temperature dynamics using thermal resistance and capacitance
- 10-second simulated sensor sampling and 1 °C quantization
- Sensor bias, seeded noise, range checks, and fault injection
- A 21 °C on/off thermostat with 1 °C hysteresis
- Heater shutdown when simulated sensor readings are invalid
- Model-in-the-loop (MIL) verification of the thermal plant, sensor, and closed-loop controller
- CSV results and plots for repeatable test evidence

## Run the Simulink model

Open MATLAB with Simulink installed and set the current folder to the repository root. Earlier verification used MATLAB R2025b. Run this in the Command Window:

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

## Verify the simulated sensor

With `DESIGN` open and stopped, run the model-in-the-loop tests from the repository root:

```matlab
addpath('verification/mil')
results = verify_dht11()
```

The tests cover ideal readings, bias, noise, frozen readings, dropouts, and out-of-range values. They write results to `verification/reports/` and test vectors to `verification/test_vectors/`. The [sensor parameter function](mathematical_model/dht11_parameters.m) defines the test defaults, including a 10-second sampling interval and 1 °C resolution.

## Closed-loop thermostat simulation

An on/off controller with hysteresis switches a simulated heater using only the simulated DHT11 reading. The heater is forced off when that reading is invalid.

```mermaid
flowchart LR
  S[Setpoint] --> H[Hysteresis thermostat] --> G[Validity gate] --> P[Thermal plant]
  P --> D[DHT11 model]
  D -->|reading| H
  D -->|valid flag| G
```

Close `DESIGN`, then run these commands from the repository root. The first command creates `simulink/HVAC_closed_loop.slx`.

```matlab
addpath('control','verification/mil')
build_closed_loop
results = verify_closed_loop()
```

To simulate interactively, set `R`, `C`, `T_o`, and `T_initial` as above and press **Run**. Controller defaults are in [controller_parameters.m](mathematical_model/controller_parameters.m).

**Simulation limitation:** a frozen but plausible sensor reading is not detected. A real system needs an independent over-temperature cutoff.

## ESP32 DHT11 firmware

The basic PlatformIO project in `firmware/` targets an ESP32 Dev Module and reads a DHT11 connected to GPIO 4 every two seconds. It prints each successful reading to the serial port as a CSV row:

```text
milliseconds_since_boot,temperature_C,humidity_percent
```

The sketch omits a CSV header and skips a row if either sensor reading is invalid. The configured PlatformIO dependencies install the Adafruit DHT Sensor Library and Adafruit Unified Sensor Library.

### Wiring

- DHT11 DATA → ESP32 GPIO 4
- DHT11 VCC → ESP32 3.3 V
- DHT11 GND → ESP32 GND

Check the pin order for your particular sensor or module. A bare DHT11 may require a pull-up resistor between DATA and VCC; many modules include one.

### Build, upload, and monitor

Install PlatformIO, connect the ESP32 to your computer by USB, and run:

```sh
cd firmware
pio run -t upload
pio device monitor -b 115200
```

If PlatformIO cannot identify the serial port, list available devices:

```sh
pio device list
```

Then specify the correct port for both upload and monitor:

```sh
pio run -t upload --upload-port /dev/cu.usbserial-0001
pio device monitor -b 115200 --port /dev/cu.usbserial-0001
```

Replace the example port with the one reported on your computer. The firmware only reads and reports sensor values; it does not actuate or provide safety control for a heater.

For the separate hardware capture and validation workflow, see [verification/hardware/bringup/README.md](verification/hardware/bringup/README.md).