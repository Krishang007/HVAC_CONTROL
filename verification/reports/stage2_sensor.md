# Stage 2 | DHT11 temperature measurement

MATLAB R2025b Update 4, DESIGN.slx. The pre-edit backup is simulink/DESIGN_before_stage2.slx. All five Stage 1 cases passed before and after the change. No unresolved thermal defect was found. The thermal branch still drives the first Scope channel. Only the sensor branch and its test instruments changed.

## Interface and mathematics

DHT11_Sensor_Model takes T_actual (°C), fault_mode (integer code) and bias (°C). The test harness supplies the latter two on the sensor clock. At sample k, the hold captures s = T_actual(k Ts). The sensor computes q = Δ round((s + b + n)/Δ). Healthy output is q, or s in ideal mode. Fault injection overrides that result. The diagnostic measurement_error = T_measured − s goes only to logging and Scope. A future controller may read T_measured and sensor_valid. It must never use actual temperature, diagnostic error or fault codes.

The model workspace stores Ts_sensor = 10 s (0.1 Hz), sensor_resolution = 1 °C, sensor_accuracy = 2 °C, sensor_bias = 0 °C, noise_variance = 0.04 °C² and noise_seed = 42. These are simulation assumptions. Accuracy describes total agreement with truth, resolution is the output increment, precision describes repeatability at fixed input, bias is a systematic shift and noise is trial-to-trial variation. The assumed pre-rounding noise standard deviation is sqrt(0.04) = 0.2 °C. The measured error spread during a changing thermal trajectory does not establish physical repeatability.

Normal mode uses an unbounded Gaussian source. Accuracy is never added as another random term. In bounded_test = 1 the combined offset is clipped to ±(sensor_accuracy − sensor_resolution/2) before rounding. The triangle inequality then limits total error to 2 °C for the defaults. Use a positive resolution and an accuracy budget at least half the resolution. Clipping changes the distribution and is only for envelope tests. Faults bypass this limit.

## Executed test conditions and expectations

Each run contains 721 samples from 0 through 7200 s. The nominal plant starts at 18 °C with R = 0.01 K/W, C = 180000 J/K, Qh = 1000 W and T_o = 10 °C. The suite checks sample times, the exact rounded response using the logged noise, diagnostic error, validity and a 0.01 °C analytical plant tolerance.

| Case | Expected behaviour | Observed | Result |
|---|---|---|---|
| SEN-001 | Ideal sample equals truth | Zero error | PASS |
| SEN-002 | Uniform 10 s sampling | 721 aligned timestamps | PASS |
| SEN-003 | Integer rounding within 0.5 °C | Max 0.498704 °C | PASS |
| SEN-004 | Round after +1 °C bias | Mean error +1.072712 °C | PASS |
| SEN-005 | Round after −1 °C bias | Mean error −0.927288 °C | PASS |
| SEN-006 | Noise mean within ±0.03 °C and sample SD within 0.2 ± 0.03 °C | Mean 0.001519, SD 0.197511 °C | PASS |
| SEN-007 | Code 2 produces NaN and invalid | 60 invalid samples, 0 s latency | PASS |
| SEN-008 | Code 1 forces plausible 17 °C | 60 frozen samples, no validity flag | PASS |
| SEN-009 | Code 3 forces 65 °C above limit | 60 invalid samples, 0 s latency | PASS |
| SEN-010 | Return to valid reading when dropout ends | Valid at 1800 s | PASS |
| SEN-011 | Preserve analytical response and reproduce seeded noise | Max plant error 2.132e−14 °C, identical noise | PASS |
| BOUND-1 | +2 °C stress bias plus noise, bounded | Max 2.000000 °C | PASS |
| BOUND-2 | −2 °C stress bias plus noise, bounded | Max 1.995733 °C | PASS |

The configurable range check accepts 0–50 °C inclusive. It rejects NaN and infinities. Faults run from 1200 s inclusive to 1800 s exclusive. Zero latency applies to sample-aligned injections only. An asynchronous fault can wait until the next sample. A plausible frozen value cannot be reliably diagnosed from repeated readings alone. SEN-008 tests injection, not detection. No timeouts, communication protocol or hardware behaviour are modelled.

## Measurement metrics

All error metrics are in °C and use finite readings, including numeric injected faults. NaN dropouts are excluded from error statistics and counted separately. Std uses N−1. MaxRound describes the internal quantizer before bypass or fault substitution. Noise statistics are a single-seed sanity check. The deterministic reference reuses the recorded noise realization.

| Case | Max absolute | Mean | MAE | RMSE | Std | MaxRound |
|---|---:|---:|---:|---:|---:|---:|
| SEN-001 | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.498704 |
| SEN-002 | 0.498704 | 0.072712 | 0.206341 | 0.249162 | 0.238482 | 0.498704 |
| SEN-003 | 0.498704 | 0.072712 | 0.206341 | 0.249162 | 0.238482 | 0.498704 |
| SEN-004 | 1.498704 | 1.072712 | 1.072712 | 1.098866 | 0.238482 | 0.498704 |
| SEN-005 | 1.498517 | -0.927288 | 0.927288 | 0.957422 | 0.238482 | 0.498704 |
| SEN-006 | 0.948877 | 0.053295 | 0.235219 | 0.301596 | 0.297056 | 0.499625 |
| SEN-007 | 0.498704 | 0.090600 | 0.213549 | 0.256262 | 0.239894 | 0.498704 |
| SEN-008 | 2.260142 | -0.093723 | 0.372561 | 0.660563 | 0.654335 | 0.498704 |
| SEN-009 | 46.026834 | 3.900729 | 4.013447 | 13.236270 | 12.657226 | 0.498704 |
| SEN-010 | 0.498704 | 0.090600 | 0.213549 | 0.256262 | 0.239894 | 0.498704 |
| SEN-011 | 0.948877 | 0.053295 | 0.235219 | 0.301596 | 0.297056 | 0.499625 |
| BOUND-1 | 2.000000 | 1.318205 | 1.318205 | 1.345494 | 0.269800 | 0.500000 |
| BOUND-2 | 1.995733 | -1.681795 | 1.681795 | 1.703269 | 0.269800 | 0.500000 |

![Temperature, error and fault comparisons](sensor_comparison.png)

## Reproduction

Open DESIGN with the Stage 1 workspace initialized. Run verify_dht11 and verify_thermal_cases from verification/mil. The sensor suite calls mathematical_model/dht11_parameters.m and overrides model variables per run. Edit the model workspace for interactive runs. To apply the parameter file from the project root for one simulation, use the following code.

~~~matlab
addpath('mathematical_model')
p = dht11_parameters();
in = Simulink.SimulationInput('DESIGN');
for key = fieldnames(p)'
    in = in.setVariable(key{1},p.(key{1}),'Workspace','DESIGN');
end
out = sim(in);
~~~

The top Scope compares actual and measured temperature. Sampled and quantized is inside the sensor. Error and validity has two axes at the top level. Use fault_mode 0 for healthy readings.

[Metrics](sensor_results.csv) · [Vectors](../test_vectors/sensor_vectors.csv) · [Thermal regression](thermal_cases.csv)
