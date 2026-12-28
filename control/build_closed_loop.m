function build_closed_loop()
% Create simulink/HVAC_closed_loop.slx from DESIGN.slx. DESIGN.slx is not changed.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'mathematical_model'))
mdl = 'HVAC_closed_loop';
file = fullfile(root,'simulink',[mdl '.slx']);
assert(~bdIsLoaded('DESIGN') && ~bdIsLoaded(mdl),'Close DESIGN and HVAC_closed_loop first.')
copyfile(fullfile(root,'simulink','DESIGN.slx'),file)
load_system(file)

% Turn the constant heating power inside the plant into an input.
plant = [mdl '/Thermal Plant'];
pos = get_param([plant '/Constant'],'Position');
replace_block(plant,'SearchDepth',1,'Name','Constant','built-in/Inport','noprompt')
set_param([plant '/Constant'],'Position',pos,'Name','Qh')

add = @(lib,name,pos,varargin) add_block(lib,[mdl '/' name],'Position',pos,varargin{:});
add('simulink/Sources/Constant','Setpoint',[120 360 170 390],'Value','T_set','SampleTime','Ts_sensor')
add('simulink/Math Operations/Sum','Control error',[220 370 250 400],'Inputs','+-')
add('simulink/Discontinuities/Relay','Thermostat',[290 370 330 400], ...
    'OnSwitchValue','hysteresis/2','OffSwitchValue','-hysteresis/2', ...
    'OnOutputValue','1','OffOutputValue','0')
add('simulink/Signal Attributes/Data Type Conversion','Valid as double',[290 430 350 460], ...
    'OutDataTypeStr','double')
add('simulink/Math Operations/Product','Safety gate',[390 385 420 445],'Inputs','2')
add('simulink/Math Operations/Gain','Heater power',[460 400 520 430],'Gain','Q_max')
add('simulink/Sinks/Scope','Heater',[580 400 610 430])

wire = @(a,b) add_line(mdl,a,b,'autorouting','on');
wire('Setpoint/1','Control error/1');
wire('DHT11_Sensor_Model/1','Control error/2');
wire('Control error/1','Thermostat/1');
wire('Thermostat/1','Safety gate/1');
wire('DHT11_Sensor_Model/2','Valid as double/1');
wire('Valid as double/1','Safety gate/2');
wire('Safety gate/1','Heater power/1');
wire('Heater power/1','Heater/1');
wire('Heater power/1','Thermal Plant/1');

ports = get_param([mdl '/Heater power'],'PortHandles');
set_param(ports.Outport,'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName','heater_W')

ws = get_param(mdl,'ModelWorkspace');
p = controller_parameters();
for key = fieldnames(p)'
    assignin(ws,key{1},p.(key{1}))
end
save_system(mdl)
open_system(mdl)
end
