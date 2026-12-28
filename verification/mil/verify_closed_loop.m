function results = verify_closed_loop()
% Closed-loop tests. Run build_closed_loop first.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root,'mathematical_model'))
mdl = 'HVAC_closed_loop';
load_system(fullfile(root,'simulink',[mdl '.slx']))
names  = ["healthy";"cold_day";"frozen";"dropout";"out_of_range"];
faults = [0 0 1 2 3];
outdoor = [10 5 10 10 10];
results = table;
for k = 1:numel(names)
    s = dht11_parameters();
    s.fault_mode = faults(k);
    s.fault_start = 3600; s.fault_end = 4200;
    c = controller_parameters();
    in = Simulink.SimulationInput(mdl);
    for key = fieldnames(s)'
        in = in.setVariable(key{1},s.(key{1}),'Workspace',mdl);
    end
    for key = fieldnames(c)'
        in = in.setVariable(key{1},c.(key{1}),'Workspace',mdl);
    end
    in = in.setVariable('R',.01).setVariable('C',180000) ...
           .setVariable('T_o',outdoor(k)).setVariable('T_initial',18);
    in = in.setModelParameter('StopTime','7200');
    out = sim(in);
    T = out.logsout.get('T_actual').Values;
    Q = out.logsout.get('heater_W').Values;
    V = out.logsout.get('sensor_valid').Values;
    t = (0:s.Ts_sensor:7200)';
    y = interp1(T.Time,T.Data(:),t);
    q = interp1(Q.Time,double(Q.Data(:)),t,'previous');
    v = interp1(V.Time,double(V.Data(:)),t,'previous') > 0.5;
    steady = t >= 1800 & (faults(k)==0 | t < s.fault_start);
    lo = min(y(steady)); hi = max(y(steady));
    on = q > 0;
    switches = sum(diff(on) ~= 0);
    pass = lo >= c.T_set-1.5 && hi <= c.T_set+1.5 && all(q(~v)==0);
    status = "FAIL"; if pass, status = "PASS"; end
    results = [results; table(names(k),lo,hi,max(y),switches,mean(on),status, ...
        'VariableNames',{'Case','SteadyMin_C','SteadyMax_C','Peak_C','Switches','Duty','Status'})]; %#ok<AGROW>
end
writetable(results,fullfile(root,'verification','reports','closed_loop_results.csv'))
disp(results)
assert(all(results.Status=="PASS"),'Closed-loop test failed.')
end
