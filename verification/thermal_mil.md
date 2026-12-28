# DESIGN thermal verification

MATLAB R2025b Update 4, live DESIGN in process 79157. Simulink warned on every run that the file changed on disk and the root diagram could not reload automatically. Results cover the in-memory version only. The reported path moved from mathematical_model to simulink during inspection. No diagram edits, saves or reloads were performed by the verifier.

## Inspection

The toolkit found no dangling lines or unconnected ports. Constant (Qh, W) feeds Sum (+). Integrator (T, °C) feeds Scope and Sum1 (+). Constant1 (T_o, °C) feeds Sum1 (−). Gain1 multiplies Sum1 by 1/R = 100 W/K and feeds Sum (−). Gain multiplies Sum by 1/C = 1/180000 K/J and feeds Integrator (K/s input, T_initial = 18 °C, no reset or limits). Both constants have infinite sample time and both gains inherit sample time. No external initial state. The five workspace variables must resolve before simulation.

## Reference

One uniform temperature, constant R and C, fixed heat input and outdoor temperature per case. No other heat flows. Multiplication by R gives RC dT/dt + T = R Qh + T_o. With zero initial deviations the transfer row from [Qh, T_o] is [0.01, 1]/(1800s + 1). Neither channel has finite zeros. The pole −1/1800 per second gives exponential stability. Setting the derivative to zero gives E = T_o + R Qh. The deviation from E decays as T(t) − E = (18 − E) exp(−t/1800).

## Executed results

Run run_thermal_mil.m with DESIGN loaded. SimulationInput temporarily overrides inputs, initial temperature and state capture. VariableStepAuto, relative tolerance 1e−3, automatic absolute tolerance and maximum step. All 51 logged samples per run from 0 through 7200 s were compared at their own times. Errors are simulated minus analytical, in °C. RMSE weights samples equally. Provisional acceptance requires maximum absolute error ≤ 0.001 °C for numerical agreement. This threshold does not represent sensor accuracy.

| ID | W | Outdoor °C | E °C | Simulated end | Reference end | Max absolute | RMSE | Signed end error | Result |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| MIL-001 |1000|10|20|19.963368722070|19.963368722223|7.65933e-10|5.12438e-10|−1.52657e-10|Pass|
| MIL-002 |0|10|10|10.146525111720|10.146525111110|3.06372e-9|2.04974e-9|+6.10607e-10|Pass|
| MIL-003 |2000|10|30|29.780212332419|29.780212333335|4.59558e-9|3.07461e-9|−9.15914e-10|Pass|
| MIL-004 |1000|0|10|10.146525111720|10.146525111110|3.06372e-9|2.04974e-9|+6.10607e-10|Pass|
| MIL-005 |800|10|18|18|18|0|0|0|Pass|

At four time constants 1.83156% of the initial deviation remains. These results verify implementation under provisional assumptions only.
