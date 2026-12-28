function results = verify_thermal_cases()
% Test the open DESIGN without editing its blocks or base workspace.
assert(bdIsLoaded('DESIGN'))
folder = fullfile(fileparts(fileparts(mfilename('fullpath'))),'reports');
cases = [1000 10 20;0 10 10;2000 10 30;1000 0 10;800 10 18];
names = {'R','C','Qh','T_o','T_initial'};
results = table;
samples = table;
fig = figure('Visible','off','Color','w','Position',[20 20 1080 1220]);
cleanup = onCleanup(@()close(fig));
tiles = tiledlayout(fig,5,2,'TileSpacing','compact','Padding','compact');
title(tiles,'Thermal plant verification   |   18 °C initial temperature')
subtitle(tiles,'Analytical curve in blue, simulated samples in orange every 6 min. Errors use all logged samples.')
for k=1:5
    id = string(sprintf('MIL-%03d',k));
    q = cases(k,1); outdoor = cases(k,2); eq = cases(k,3);
    vals = [0.01 180000 q outdoor 18];
    assert(eq==outdoor+q*vals(1))
    in = Simulink.SimulationInput('DESIGN');
    for j=1:numel(names)
        in = in.setVariable(names{j},vals(j));
    end
    out = sim(in);
    ts = out.logsout.get('T_actual').Values;
    t = ts.Time(:); y = ts.Data(:);
    assert(t(1)==0 && t(end)==7200 && all(diff(t)>0) && all(isfinite(y)))
    ref = eq+(18-eq)*exp(-t/1800);
    e = y-ref;
    peak = max(abs(e)); rmsErr = sqrt(mean(e.^2));
    status = "FAIL";
    if peak<=0.01 && y(1)==18
        status = "PASS";
    end
    solver = string(out.SimulationMetadata.ModelInfo.SolverInfo.Solver);
    results = [results; table(id,q,outdoor,eq,numel(t),y(end),ref(end),peak,rmsErr,status,solver,out.SimulationMetadata.ModelInfo.SolverInfo.MaxStepSize,...
        'VariableNames',{'Test','Power_W','Outdoor_C','Equilibrium_C','N','Final_C','Reference_C','MaxAbs_C','RMSE_C','Status','Solver','MaxStep_s'})];
    samples = [samples; table(repmat(id,size(t)),t,y,ref,e,...
        'VariableNames',{'Test','Time_s','Actual_C','Reference_C','Error_C'})];
    ax = nexttile(tiles);
    plot(ax,t/60,ref,'LineWidth',2,'Color',[0 .32 .55]);hold(ax,'on')
    i = find(ismember(t,0:360:7200));
    plot(ax,t(i)/60,y(i),'o','Color',[.83 .31 .03],'MarkerSize',5)
    title(ax,sprintf('%s   |   %g W, %g °C outdoors',id,q,outdoor))
    ylabel(ax,'Indoor (°C)');grid(ax,'on');xlim(ax,[0 120])
    ax = nexttile(tiles);
    plot(ax,t/60,e*1e14,'Color',[.02 .45 .38],'LineWidth',1.1)
    title(ax,'Simulated − analytical');ylabel(ax,'Error (10^{-14} °C)')
    grid(ax,'on');xlim(ax,[0 120])
end
xlabel(tiles,'Elapsed time (min)')
writetable(results,fullfile(folder,'thermal_cases.csv'))
writetable(samples,fullfile(folder,'thermal_samples.csv'))
exportgraphics(fig,fullfile(folder,'thermal_comparison.png'),'Resolution',155)
end
