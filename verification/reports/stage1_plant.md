# Stage 1 thermal verification

MATLAB R2025b Update 4, DESIGN.slx, VariableStepAuto, RelTol 1e-3, automatic absolute tolerance and maximum step. The model was reopened from the saved file before testing. The toolkit found no disconnected lines or ports in the root diagram or Thermal Plant.

Thermal Plant feeds the existing sensor and Scope via Mux channel 1. The sensor feeds channel 2. Only T_actual is used for this test. Sum1 forms T − T_o, Gain1 divides by R, Sum subtracts this loss from Qh, Gain divides by C and Integrator starts at T_initial. The output also feeds the internal Scope.

Provisional parameters are R = 0.01 K/W, C = 180000 J/K, Qh = 1000 W, T_o = 10 °C, T_initial = 18 °C. One uniform indoor temperature and constant inputs are assumed.

Multiplying the heat balance by R gives RC dT/dt + T = R Qh + T_o. For zero initial deviations the transfer row is [0.01, 1]/(1800s + 1) for heating power and outdoor temperature. Each channel has no finite zeros. The single pole −1/1800 per second implies exponential stability. Zero derivative gives equilibrium E = T_o + R Qh = 20 °C. The initial deviation decays as T(t) = 20 − 2 exp(−t/1800) °C.

Acceptance requires maximum absolute error ≤ 0.01 °C over all logged times from 0 to 7200 s. PASS at 721 timestamps. Maximum absolute error 2.13162821e−14 °C, sample RMSE 9.9883075e−15 °C and final actual and reference 19.9633687222225 °C at displayed precision. See stage1_response.csv. Run verify_stage1_plant from verification/mil with DESIGN loaded and the nominal variables defined to reproduce.

No plant defects identified. Version the workspace initialization for reproducibility. Household identification and measurement uncertainty remain unverified. Ready for Stage 2 pending review.

## Five-case regression on the saved DESIGN model

The saved file matched DESIGN_before_setpoint.slx byte for byte after testing. MATLAB reported no unsaved model changes. Temporary SimulationInput overrides set R, C, Qh, T_o and T_initial independently of the workspace. Every run started at 18 °C, ended at 7200 s and recorded 721 points. Constant and Constant1 supply Qh and T_o with infinite sample time. The Integrator has no reset, saturation or external state loading. The existing DHT11 Sensor Model routes T_actual through a hold and quantizer to T_measured. This downstream branch does not feed back to the plant. Sensor performance is outside this test.

For zero initial deviations, taking Laplace transforms gives (1800s + 1) ΔT = 0.01 ΔQh + ΔT_o. Both channels are strictly proper and stable. At constant inputs, subtracting the equilibrium balance gives d(T−E)/dt = −(T−E)/1800, hence T(t) = E + (18−E) exp(−t/1800). At 7200 s the remaining fraction is exp(−4) ≈ 1.83156%. The test compares against the finite-time reference. For each logged time, e = simulated − analytical. The acceptance limit is max |e| ≤ 0.01 °C. RMSE is sqrt(mean(e²)) with equal sample weights.

### Executed results

Temperatures and errors in °C. Final values rounded to nine decimal places.

| Case | Qh (W) | Outdoor | E | Simulated final | Analytical final | Max absolute | RMSE | Result |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| MIL-001 |1000|10|20|19.963368722|19.963368722|2.132e−14|9.988e−15|PASS|
| MIL-002 |0|10|10|10.146525111|10.146525111|1.776e−14|8.871e−15|PASS|
| MIL-003 |2000|10|30|29.780212333|29.780212333|2.132e−14|9.325e−15|PASS|
| MIL-004 |1000|0|10|10.146525111|10.146525111|1.776e−14|8.669e−15|PASS|
| MIL-005 |800|10|18|18|18|0|0|PASS|

![Analytical responses, simulation samples and signed errors](thermal_comparison.png)

MIL-002 and MIL-004 produce equal trajectories because both have E = 10 °C. In MIL-005 the initial loss is 800 W, exactly balancing the input. No transient occurs.

### Solver and limitations

All five runs selected variable-step ode45 and reported a 10 s maximum step, 1/180 of the time constant. The smooth constant-input response and observed errors demonstrate adequate accuracy at the logged times. Relative tolerance 1e−3 alone does not guarantee an absolute global error bound. Repeat the regression if the solver, discrete sample times or input dynamics change. The error axis magnifies floating-point scale differences. Numerical agreement does not establish physical household accuracy.

No wiring, sign, initial condition or numerical defects were observed in scope. Keep the measured signal separate from the reference check. No model edits are recommended for Stage 1.

[Regression script](../mil/verify_thermal_cases.m) · [Results](thermal_cases.csv) · [All samples](thermal_samples.csv)

With DESIGN open and its normal workspace initialized, run verify_thermal_cases from verification/mil to regenerate the two CSV files and plot.
