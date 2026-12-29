% Set hvacFile to a captured samples.csv before running this script.
if ~exist("hvacFile","var")
    hvacFile = fullfile(fileparts(mfilename("fullpath")),"baseline","samples.csv");
end
hvacTable = readtable(hvacFile,TextType="string");
t = hvacTable.Time_s - hvacTable.Time_s(1);
dt = diff(t);
assert(numel(t)>1 && all(isfinite(t)) && all(dt>0),"Check timestamps or split resets")
y = hvacTable{:,["Temperature_C","Humidity_RH"]};
valid = all(isfinite(y),2);
if ismember("Valid",hvacTable.Properties.VariableNames)
    assert(isequal(double(valid),hvacTable.Valid),"Validity flag mismatch")
    assert(all(isnan(y(~valid,:)),"all"),"Expected empty invalid pairs")
end
assert(all(y(valid,2)>=0 & y(valid,2)<=100),"Invalid RH")
y(~valid,:) = NaN;
hvacStats = table(min(y,[],1,"omitnan")',max(y,[],1,"omitnan")', ...
    mean(y,1,"omitnan")',std(y,0,1,"omitnan")', ...
    VariableNames=["Minimum","Maximum","Mean","StdDev"], ...
    RowNames=["Temperature_C","Humidity_RH"]);
disp(hvacStats)
hvacReplay = Simulink.SimulationData.Dataset;
for k = 1:3
    signals = [y double(valid)];
    names = ["Temperature_C","Humidity_RH","Valid"];
    trace = timeseries(signals(:,k),t,'Name',char(names(k)));
    hvacReplay = addElement(hvacReplay,setinterpmethod(trace,'zoh'),char(names(k)));
end
hvacFigure = figure(Visible="off");
tiledlayout(3,1)
nexttile; plot(t,y(:,1)); ylabel("Temperature (°C)"); xlabel("Elapsed (s)")
nexttile; plot(t,y(:,2)); ylabel("Humidity (%)"); xlabel("Elapsed (s)")
nexttile; histogram(dt); xlabel("Interval (s)"); ylabel("Count")
hvacDir = fileparts(hvacFile);
exportgraphics(hvacFigure,fullfile(hvacDir,"traces.png"))
save(fullfile(hvacDir,"replay.mat"),"hvacReplay","hvacStats","hvacTable","dt")
