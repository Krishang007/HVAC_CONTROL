function results = verify_stage1_plant()
% Verify the loaded DESIGN plant against the nominal Stage 1 reference.
assert(bdIsLoaded('DESIGN'),'Open DESIGN.slx first.')
plant = 'DESIGN/Thermal Plant';
p = {'R','C','Qh','T_o','T_initial'};
values = cellfun(@(name) slResolve(name,plant),p);
assert(isequal(values,[0.01 180000 1000 10 18]),'Unexpected Stage 1 parameters.')
tau = values(1)*values(2);
eq = values(4)+values(1)*values(3);
limit = 0.01;
out = sim('DESIGN','ReturnWorkspaceOutputs','on');
actual = out.logsout.get('T_actual').Values;
t = actual.Time(:);
y = actual.Data(:);
assert(t(1)==0 && t(end)==7200 && all(diff(t)>0) && all(isfinite(y)))
ref = eq+(values(5)-eq)*exp(-t/tau);
err = y-ref;
results = table(t,y,ref,err,'VariableNames',{'Time_s','Actual_degC','Analytical_degC','Error_degC'});
folder = fullfile(fileparts(fileparts(mfilename('fullpath'))),'reports');
writetable(results,fullfile(folder,'stage1_response.csv'))
fprintf('N=%d initial=%.15g final=%.15g reference=%.15g max=%.9g RMSE=%.9g\n',...
    numel(t),y(1),y(end),ref(end),max(abs(err)),sqrt(mean(err.^2)))
disp(results(ismember(t,[0 1800 3600 5400 7200]),:))
assert(max(abs(err))<=limit,'Stage 1 failed the 0.01 degC limit.')
disp('PASS')
end
