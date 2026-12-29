# Experimental replay

From the repository root in MATLAB run

```matlab
run('verification/experimental/run_check.m')
```

This imports the newest data/hvac_*.csv by modification time, supplies missing nominal plant variables, opens HVAC_closed_loop and tests its recorded temperature path and recorded humidity output. Run the import script alone for analysis without simulation. Keep the resulting workspace variables available when running the model. The one-time installer only edits a model matching the saved backup.

The upper Manual Switch input is simulated temperature. The lower input is recorded temperature. Both feed the original scope and control error. Humidity is recorded only. The original simulated validity and error diagnostics remain connected to the simulated sensor. Neither diagnostic describes the CSV. No hardware is driven.

The model stops at replayEnd. The sample clock is the greatest common divisor of measured intervals in milliseconds. Repeated held outputs between samples are clock ticks, not additional observations. The check compares both timestamps and values directly at each recorded tick without interpolating simulation results. comparison.csv preserves the normalized input rows and their corresponding outputs. If recording continues, a later run can include more rows and will refresh the derived files.

statistics.csv uses sample variance and standard deviation. Rates are backward differences in °C/s. Jitter is relative to the median interval. Variation includes environmental change and measurement effects. Replay checks data transport through the model only.
