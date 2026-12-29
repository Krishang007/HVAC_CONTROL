# GPIO 4 bring-up

The isolated PlatformIO project in `firmware/bringup` uses the existing generic esp32dev profile (classic ESP32, 4 MB). One CP2102 appeared under both macOS serial names at location 0-1.1. Neither name proves the board model. Keep both free before a future session. Verify the module markings, chip and flash size before authorizing upload. Opening serial can reset the board.

From the repository root, build with `pio run -d firmware/bringup`. Setup starts UART and DHT11 and reports the configured period. Each elapsed slot triggers one acquisition. The Adafruit driver caches the pair and briefly blocks during the transaction. Scheduling uses unsigned millis differences. Late slots advance sequence without catch-up bursts. Failed pairs emit two nulls and the next slot retries. Change SAMPLE_MS in platformio.ini and match it with --period in milliseconds.

## Future physical session

Only after loading this firmware and closing other monitors, run from the repository root with the project virtual environment active.

```sh
python -m pip install -r verification/hardware/bringup/requirements.txt
python verification/hardware/bringup/capture.py data/nominal --plot
HVAC_REPORT=data/nominal/report.json python -m pytest verification/hardware/bringup/test_hardware.py -v -rs --junitxml=data/nominal/tests.xml
```

Choose a fresh output directory per run. If open does not trigger reset, press EN before the first sample to capture boot. Use --port for ambiguous devices. Capture lasts 630 seconds by default. Inspect wire.bin for framing errors. CSV times start at the first sample. Host_s uses a monotonic host clock. Statistics use valid pairs and sample standard deviation.

HW-001 requires boot and sequence 1. HW-002 through 004 check a successful pair and finite fields. HW-005 uses a provisional ±100 ms device tolerance per interval (--tolerance). HW-006 requires at least 600 seconds on both clocks with no faults or gaps. HW-009 checks observed stream continuity, parsing and end silence, including validly encoded sensor faults. Sequence gaps can also indicate missed firmware deadlines. Startup chatter before JSON is ignored. These checks do not establish absolute accuracy or isolate USB transport losses.

For HW-007 and 008 use a separate run with a controlled DATA switch installed while powered off. Start with valid samples, isolate DATA for several periods then restore it and observe resumed valid samples. Leave supply and ground connected. Use --seconds 100 and a fresh directory. Run pytest with HVAC_FAULT=1 and HVAC_REPORT pointing to that report and select `-k '007 or 008 or 009'`. Verify the fault window against the recorded nulls. A spontaneous invalid pair alone cannot prove the cause.

## MATLAB

Run import_hvac.m with hvacFile set to the desired CSV path. The default baseline/samples.csv is a snapshot of data/hvac_20261228_222942.csv from the previous firmware. Its 180 reported pairs span 362.475 s at 2.025 s intervals. It has no sequence or fault flags. No physical test verdicts derive from it.

The script writes traces.png and replay.mat beside the input. Map hvacReplay elements Temperature_C, Humidity_RH and Valid to corresponding Simulink input ports with interpolation disabled. Invalid values remain NaN. Inspect gaps before replay because zero-order hold extends the previous value across a missing interval. No models are edited.
