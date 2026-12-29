% Run after import_sensor_data. Compare with original rows, even for a growing file.
mdl = 'HVAC_closed_loop';
load_system(fullfile(repoRoot,'simulink',[mdl '.slx']))
ref = readmatrix(sensorFile,'NumHeaderLines',1);
assert(size(ref,1)>=height(sensorData),'Recording truncated')
ref = ref(1:height(sensorData),:);
ref(:,1) = ref(:,1)-ref(1,1);
tol = 1e-6;
in = Simulink.SimulationInput(mdl);
in = in.setBlockParameter([mdl '/Measurement source'],'sw','0');
out = sim(in);
a = out.loggedTemperature;
b = out.loggedHumidity;
n = size(ref,1);
counts = [numel(a.Time),numel(b.Time)];
gridIdx = round(ref(:,1)/replayStep)+1;
ok = all(counts==gridIdx(end)) && all(diff(gridIdx)>0);
peak = inf(1,4); rmsError = peak;
if ok
    actual = [a.Time(gridIdx), b.Time(gridIdx),a.Data(gridIdx),b.Data(gridIdx)];
    errors = actual-ref(:,[1 1 2 3]);
    peak = max(abs(errors),[],1);
    rmsError = sqrt(mean(errors.^2,1));
    ok = all(isfinite(errors),'all') && all(peak<=tol) && all(rmsError<=tol);
end
status = "FAIL";
if ok, status = "PASS"; end
folder = fullfile(repoRoot,'verification','experimental');
report = sprintf(['%s | %s | tolerance %.1e\nCSV rows %d | logged T %d RH %d | expected grid %d | duration %.9f s\n' ...
    'Columns: T time (s), RH time (s), temperature (C), humidity (%% RH)\n' ...
    'Max absolute error: %.12g %.12g %.12g %.12g\nRMSE: %.12g %.12g %.12g %.12g\n'], ...
    status,files(idx).name,tol,n,counts,gridIdx(end),ref(end,1),peak,rmsError);
disp(report)
if all(isfinite(peak))
    comparison = array2table([ref actual],VariableNames=["Time_s","Temperature_C","Humidity_RH","TemperatureTime_s","HumidityTime_s","Replay_C","Replay_RH"]);
    writetable(comparison,fullfile(folder,"comparison.csv"))
end
writelines(string(report),fullfile(folder,'report.txt'))
writetable(sensorStats,fullfile(folder,'statistics.csv'),WriteRowNames=true)
exportgraphics(sensorFigure,fullfile(folder,'measurements.png'))
assert(ok,'Replay mismatch')
