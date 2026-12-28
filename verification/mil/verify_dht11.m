function results = verify_dht11()
% Test the open model with per-run overrides. Restore working directory on exit.
base = fileparts(fileparts(fileparts(mfilename('fullpath'))));
here = pwd;
restoreDir = onCleanup(@()cd(here));
cd(fullfile(base,'mathematical_model'))
p = dht11_parameters();
cd(here)
assert(bdIsLoaded('DESIGN'))
folder = fullfile(base,'verification','reports');
% Columns: ideal, bias, variance, fault, bounded. Last two stress the budget.
cases = [1 0 0 0 0;0 0 0 0 0;0 0 0 0 0;0 1 0 0 0;0 -1 0 0 0;
    0 0 .04 0 0;0 0 0 2 0;0 0 0 1 0;0 0 0 3 0;0 0 0 2 0;
    0 0 .04 0 0;0 2 .04 0 1;0 -2 .04 0 1];
results = table; vectors = table;
for k=1:size(cases,1)
    id = string(sprintf('SEN-%03d',k));
    if k>11, id = "BOUND-"+string(k-11); end
    p.ideal_sensor=cases(k,1); p.sensor_bias=cases(k,2);
    p.noise_variance=cases(k,3); p.fault_mode=cases(k,4); p.bounded_test=cases(k,5);
    in = Simulink.SimulationInput('DESIGN');
    for key=fieldnames(p)'
        in=in.setVariable(key{1},p.(key{1}),'Workspace','DESIGN');
    end
    in=in.setVariable('R',.01).setVariable('C',180000).setVariable('Qh',1000).setVariable('T_o',10).setVariable('T_initial',18);
    out=sim(in);
    logs=out.logsout;
    t=(0:p.Ts_sensor:7200)';
    read=@(name) getTrace(logs,name,t);
    a=read('T_actual'); s=read('T_sampled'); y=read('T_measured');
    q=read('T_quantized'); n=read('Noise_degC'); v=read('sensor_valid');
    e=read('measurement_error'); offset=read('Applied_offset');
    window=t>=p.fault_start & t<p.fault_end;
    expectedOffset=p.sensor_bias+n;
    if p.bounded_test
        budget=p.sensor_accuracy-p.sensor_resolution/2;
        expectedOffset=max(-budget,min(budget,expectedOffset));
    end
    expected=round((a+expectedOffset)/p.sensor_resolution)*p.sensor_resolution;
    if p.ideal_sensor, expected=a; end
    expectedValid=true(size(t));
    switch p.fault_mode
        case 1, expected(window)=p.stuck_value;
        case 2, expected(window)=NaN; expectedValid(window)=false;
        case 3, expected(window)=p.invalid_value; expectedValid(window)=false;
    end
    quantErr=q-(s+offset);
    plantErr=max(abs(a-(20-2*exp(-t/1800))));
    ok=isequaln(y,expected) && isequaln(e,y-s) && all(v==expectedValid) && ...
       all(a==s) && all(offset==expectedOffset) && max(abs(quantErr))<=.5+1e-12 && plantErr<=.01;
    if p.noise_variance==0, ok=ok && all(n==0); end
    latency=NaN;
    if ismember(k,[7 9 10])
        hit=find(~v & window,1);
        if ~isempty(hit), latency=t(hit)-p.fault_start; end
        ok=ok && latency==0 && v(t==p.fault_end);
    end
    if k==6
        seeded=n;
        ok=ok && abs(mean(n))<=.03 && abs(std(n)-.2)<=.03;
    elseif k==11
        ok=ok && isequal(n,seeded);
    elseif k>11
        ok=ok && max(abs(e))<=p.sensor_accuracy;
    end
    finite=e(isfinite(e));
    status="FAIL"; if ok, status="PASS"; end
    results=[results;table(id,status,max(abs(finite)),mean(finite),mean(abs(finite)),...
        sqrt(mean(finite.^2)),std(finite),max(abs(quantErr)),mean(n),std(n),...
        sum(~v),latency,plantErr,'VariableNames',{'Case','Status','MaxAbs','Mean','MAE','RMSE','Std','MaxRound','NoiseMean','NoiseStd','Invalid','Latency_s','PlantMax'})];
    vectors=[vectors;table(repmat(id,size(t)),t,a,s,n,offset,q,y,e,v,expected,expectedValid,...
        'VariableNames',{'Case','Time_s','Actual','Sampled','Noise','AppliedOffset','Quantized','Measured','Error','Valid','Expected','ExpectedValid'})];
end
writetable(results,fullfile(folder,'sensor_results.csv'))
writetable(vectors,fullfile(base,'verification','test_vectors','sensor_vectors.csv'))
f=figure('Visible','off','Color','w','Position',[20 20 1100 850]);
clean=onCleanup(@()close(f));
layout=tiledlayout(f,3,2,'TileSpacing','compact');
title(layout,'DHT11 model   |   10 s sampling, 1 °C resolution')
b=vectors(vectors.Case=="SEN-006",:);
c=vectors(vectors.Case=="SEN-003",:);
x=b.Time_s/60;
ax=nexttile(layout);plot(ax,x,b.Actual,'LineWidth',2);hold(ax,'on');stairs(ax,x,b.Sampled);xlim(ax,[0 2]);legend(ax,'Actual','Sampled','Location','northwest');title(ax,'First two minutes');ylabel(ax,'°C')
ax=nexttile(layout);stairs(ax,x,c.Measured,'LineWidth',2);hold(ax,'on');plot(ax,x,c.Actual);legend(ax,'Quantized','Actual','Location','southeast');title(ax,'Quantization only');ylabel(ax,'°C')
ax=nexttile(layout);stairs(ax,x,b.Measured);hold(ax,'on');plot(ax,x,b.Actual,'LineWidth',2);legend(ax,'Measured','Actual','Location','southeast');title(ax,'Seeded noise before rounding');ylabel(ax,'°C')
ax=nexttile(layout);stairs(ax,x,b.Error);title(ax,'Measured − sampled');ylabel(ax,'°C')
ax=nexttile(layout);stairs(ax,x,vectors.Valid(vectors.Case=="SEN-007"));ylim(ax,[-.1 1.1]);title(ax,'Dropout and recovery');ylabel(ax,'Valid (1 = yes)')
ax=nexttile(layout);stairs(ax,x,vectors.Measured(vectors.Case=="SEN-008"));hold(ax,'on');plot(ax,x,b.Actual);legend(ax,'Measured','Actual','Location','southeast');title(ax,'Plausible stuck reading');ylabel(ax,'°C')
for ax=findall(f,'Type','axes')', grid(ax,'on');xlabel(ax,'Time (min)');ax.Toolbar.Visible='off';end
exportgraphics(f,fullfile(folder,'sensor_comparison.png'),'Resolution',150)
assert(all(results.Status=="PASS"),'Check sensor_results.csv for failures')
end

function y=getTrace(logs,name,t)
signal=logs.get(name).Values;
assert(isequal(signal.Time(:),t),'Unexpected sample times for %s',name)
y=signal.Data(:);
end
