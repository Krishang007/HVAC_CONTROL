% Run against the currently loaded diagram only. Leave solver settings intact.
thermalMilChecks()

function thermalMilChecks()
mdl = 'DESIGN';
assert(bdIsLoaded(mdl) && strcmp(get_param(mdl,'SimulationStatus'),'stopped'))
disp(get_param(mdl,'FileName'))
names = {'R','C','Qh','T_o','T_initial'};
for k = 1:numel(names)
    fprintf('%s = %.12g\n',names{k},slResolve(names{k},[mdl '/Constant']));
end
assert(slResolve('R','DESIGN/Gain1') == .01 && slResolve('C','DESIGN/Gain') == 180000)
cases = [1000 10 20; 0 10 10; 2000 10 30; 1000 0 10; 800 10 18];
for k = 1:size(cases,1)
    in = Simulink.SimulationInput(mdl);
    in = in.setVariable('Qh',cases(k,1)).setVariable('T_o',cases(k,2)).setVariable('T_initial',18);
    in = in.setModelParameter('SaveState','on','StateSaveName','xMil','SaveFormat','Dataset');
    out = sim(in);
    assert(out.xMil.numElements == 1)
    state = out.xMil.getElement(1);
    assert(strcmp(state.BlockPath.getBlock(1),'DESIGN/Integrator'))
    t = state.Values.Time(:);
    y = state.Values.Data(:);
    assert(t(1)==0 && t(end)==7200 && all(isfinite(y)) && y(1)==18)
    eq = cases(k,3);
    ref = eq + (18-eq)*exp(-t/1800);
    err = y-ref;
    fprintf('MIL-%03d N=%d final=%.12f ref=%.12f max=%.9g RMSE=%.9g endError=%+.9g within_0.001=%d\n',...
        k,numel(t),y(end),ref(end),max(abs(err)),sqrt(mean(err.^2)),err(end),all(abs(err)<=.001));
end
disp(get_param(mdl,'Dirty'))
end
