% Import the newest recording. Keep a stable prefix if logging continues.
repoRoot = fileparts(fileparts(mfilename('fullpath')));
files = dir(fullfile(repoRoot,'data','hvac_*.csv'));
assert(~isempty(files),'No data/hvac_*.csv found')
[~,idx] = max([files.datenum]);
sensorFile = fullfile(files(idx).folder,files(idx).name);
sensorData = readtable(sensorFile,TextType="string",VariableNamingRule="preserve");
fields = ["Time_s","Temperature_C","Humidity_RH"];
assert(isequal(string(sensorData.Properties.VariableNames),fields),'Unexpected CSV header')
assert(height(sensorData)>=2 && all(varfun(@isnumeric,sensorData,OutputFormat="uniform")), ...
    'Need at least two numeric rows')
raw = sensorData{:,:};
missingCount = nnz(~isfinite(raw));
duplicates = height(sensorData)-numel(unique(raw(:,1)));
nonIncreasing = nnz(diff(raw(:,1))<=0);
fprintf('File %s | rows %d | missing/nonfinite %d | duplicate times %d | non-increasing %d\n', ...
    sensorFile,height(sensorData),missingCount,duplicates,nonIncreasing)
assert(~(missingCount || duplicates || nonIncreasing),'Invalid recording. No rows repaired.')
t = raw(:,1)-raw(1,1);
% Logger timestamps have millisecond resolution. Remove subtraction roundoff only.
assert(max(abs(t-round(t,3)))<1e-9,'Higher precision timestamps require a finer replay clock')
t = round(t,3);
assert(all(diff(t)>0),'Collapsed timestamps')
dt = round(diff(t),3);
samplingHz = 1/mean(dt);
jitter = dt-median(dt);
fprintf('Period %.9g s [%.9g, %.9g], %.9g Hz, jitter std %.9g s, peak %.9g s\n', ...
    mean(dt),min(dt),max(dt),samplingHz,std(jitter),max(abs(jitter)))
if any(abs(dt-2.025)>0.001001)
    warning('Interval differs from initial 2.025 s by over 1 ms. Inspect gaps.')
end
temperatureRate = diff(raw(:,2))./dt; % degC/s at t(2:end)
sensorStats = array2table([describeTrace(raw(:,2)); describeTrace(raw(:,3)); ...
    describeTrace(temperatureRate); describeTrace(dt)], ...
    RowNames=["Temperature_C","Humidity_RH","Rate_C_per_s","Interval_s"], ...
    VariableNames=["Mean","Median","StdDev","Variance","Minimum","Maximum","PeakToPeak"]);
disp(sensorStats)
temperatureTS = timeseries(raw(:,2),t,'Name','Temperature_C');
humidityTS = timeseries(raw(:,3),t,'Name','Humidity_RH');
temperatureTS = setinterpmethod(temperatureTS,'zoh');
humidityTS = setinterpmethod(humidityTS,'zoh');
replayEnd = t(end);
ticks = round(dt*1000);
stepTicks = ticks(1);
for k = 2:numel(ticks)
    stepTicks = gcd(stepTicks,ticks(k));
end
replayStep = stepTicks/1000;
sensorFigure = figure('Name','Experimental measurements','Position',[100 100 1000 650]);
tiledlayout(2,2)
nexttile; plot(t,raw(:,2)); ylabel('Temperature (°C)'); xlabel('Elapsed time (s)'); grid on
nexttile; plot(t,raw(:,3)); ylabel('Humidity (% RH)'); xlabel('Elapsed time (s)'); grid on
nexttile; histogram(raw(:,2),'BinWidth',0.1); xlabel('Temperature (°C)'); ylabel('Samples')
nexttile; histogram(dt,'BinWidth',0.001); xlabel('Interval (s)'); ylabel('Intervals')

function v = describeTrace(x)
v = [mean(x) median(x) std(x) var(x) min(x) max(x) max(x)-min(x)];
end
