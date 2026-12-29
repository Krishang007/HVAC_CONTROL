rootDir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
run(fullfile(rootDir,'mathematical_model','import_sensor_data.m'))
% Nominal plant settings from the repository README.
if ~exist('R','var'), R = .01; end
if ~exist('C','var'), C = 180000; end
if ~exist('T_o','var'), T_o = 10; end
if ~exist('T_initial','var'), T_initial = 18; end
mdl = 'HVAC_closed_loop';
load_system(fullfile(rootDir,'simulink',[mdl '.slx']))
if getSimulinkBlockHandle([mdl '/Experimental_Data_Replay']) == -1
    run(fullfile(rootDir,'verification','experimental','install_replay.m'))
end
open_system(mdl)
set_param(mdl,'ZoomFactor','FitSystem')
run(fullfile(rootDir,'verification','experimental','verify_replay.m'))
