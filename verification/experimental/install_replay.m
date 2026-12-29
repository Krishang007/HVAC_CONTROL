% One-time migration. Run after import_sensor_data.
mdl = 'HVAC_closed_loop';
modelPath = fullfile(repoRoot,'simulink',[mdl '.slx']);
backup = fullfile(repoRoot,'simulink','backups',[mdl '_before_replay.slx']);
assert(isfile(backup) && isequal(filereadBytes(modelPath),filereadBytes(backup)), ...
    'Backup does not match original, or replay already installed')
load_system(modelPath)
assert(strcmp(get_param(mdl,'Dirty'),'off'))
load_system('simulink')
sub = [mdl '/Experimental_Data_Replay'];
add_block('built-in/Subsystem',sub,'Position',[230 595 410 685])
names = {'Temperature','Humidity'};
vars = {'temperatureTS','humidityTS'};
for j=1:2
    y = 80+100*(j-1);
    add_block('simulink/Sources/From Workspace',[sub '/' names{j} ' trace'], ...
        'VariableName',vars{j},'Interpolate','off','SampleTime','replayStep', ...
        'OutputAfterFinalValue','Setting to zero','Position',[60 y 210 y+42])
    add_block('built-in/Outport',[sub '/' names{j}],'Position',[330 y+14 360 y+28])
    add_line(sub,[names{j} ' trace/1'],[names{j} '/1'])
end
sw = [mdl '/Measurement source'];
add_block('simulink/Signal Routing/Manual Switch',sw,'Position',[470 225 510 275],'sw','0')
for dest = {'Mux/2','Control error/2'}
    delete_line(mdl,'DHT11_Sensor_Model/1',dest{1})
    add_line(mdl,'Measurement source/1',dest{1},'autorouting','on')
end
add_line(mdl,'DHT11_Sensor_Model/1','Measurement source/1','autorouting','on')
add_line(mdl,'Experimental_Data_Replay/1','Measurement source/2','autorouting','on')
sources = {'Measurement source/1','Experimental_Data_Replay/2'};
for j=1:2
    y = 580+90*(j-1);
    add_block('simulink/Sinks/To Workspace',[mdl '/Log ' names{j}], ...
        'VariableName',['logged' names{j}],'SaveFormat','Timeseries', ...
        'MaxDataPoints','inf','SampleTime','replayStep','Position',[670 y 810 y+36])
    add_line(mdl,sources{j},['Log ' names{j} '/1'],'autorouting','on')
end
set_param(mdl,'StopTime','replayEnd','SimulationCommand','update')
for scope = {mdl,sub}
    lines = find_system(scope{1},'FindAll','on','SearchDepth',1,'Type','line');
    for line=lines(:)'
        assert(all(get_param(line,'DstPortHandle')~=-1),'Disconnected line')
    end
end
save_system(mdl)

function b = filereadBytes(path)
f = fopen(path,'r');
b = fread(f,Inf,'*uint8');
fclose(f);
end
