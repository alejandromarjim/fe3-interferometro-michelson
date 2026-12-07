function control_camera_fast()
    % --- CONFIGURACIÓN DE HARDWARE ---
    imaqreset;
    adaptador = 'winvideo';
    id = 2;
    
    try
        vid = videoinput(adaptador, id);
        src = getselectedsource(vid);
        vid.ReturnedColorSpace = 'grayscale';
        if isprop(src, 'ExposureMode'), src.ExposureMode = 'manual'; end
    catch ME
        errordlg(['Error de hardware: ' ME.message]);
        return;
    end

    % --- VARIABLES PARA LA GRÁFICA DE INTENSIDAD Y OVERLAY ---
    intensityBuffer = [];
    hLine = [];                    % Línea animada para intensidad puntual
    hMarker = [];                  % Marcador sobre la imagen
    hImage = [];                   % Objeto de imagen para el preview
    sampleCounter = 0;
    UPDATE_FREQ = 5;               % Actualizar gráfica cada 5 muestras
    
    % --- VARIABLES PARA GRABACIÓN ---
    isRecording = false;           % Estado de grabación
    recordingTimer = [];           % Timer para grabación por tiempo
    recordedFrames = {};           % Almacenar frames grabados
    folderName = '';               % Nombre de la carpeta para guardar
    normalPeriod = 0.1;            % Período normal (10 FPS)
    
    tmr = timer('ExecutionMode', 'fixedRate', 'Period', normalPeriod, ...
                'TimerFcn', @plotIntensityCallback);
    assignin('base', 'tmr', tmr);

    % --- INTERFAZ GRÁFICA ---
    fig = figure('Name', 'Michelson Control V4 - Preview Fluido', ...
                 'NumberTitle', 'off', 'MenuBar', 'none', ...
                 'Units', 'normalized', 'Position', [0.1 0.1 0.8 0.8]);

    % Ejes para el vídeo
    ax = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.05 0.45 0.6 0.5]);
    hold(ax, 'on');
    axis(ax, 'off');

    % Ejes para la gráfica de intensidad puntual
    plotAx = axes('Parent', fig, 'Units', 'normalized', 'Position', [0.05 0.25 0.6 0.17]);
    xlabel(plotAx, 'Muestra'); ylabel(plotAx, 'Intensidad');
    title(plotAx, 'Evolución temporal de intensidad');
    grid(plotAx, 'on');
    hold(plotAx, 'on');

    % --- PANEL DE PROPIEDADES DE LA CÁMARA ---
    pnlDev = uipanel('Parent', fig, 'Title', 'Device Properties', ...
                     'Units', 'normalized', 'Position', [0.68 0.65 0.28 0.3]);

    uicontrol('Parent', pnlDev, 'Style', 'text', 'String', 'Brightness:', ...
              'Units', 'normalized', 'Position', [0.1 0.8 0.8 0.1]);
    editBright = uicontrol('Parent', pnlDev, 'Style', 'edit', 'String', num2str(src.Brightness), ...
                           'Units', 'normalized', 'Position', [0.1 0.7 0.8 0.12], 'BackgroundColor', 'white');

    uicontrol('Parent', pnlDev, 'Style', 'text', 'String', 'Exposure:', ...
              'Units', 'normalized', 'Position', [0.1 0.55 0.8 0.1]);
    editExp = uicontrol('Parent', pnlDev, 'Style', 'edit', 'String', num2str(src.Exposure), ...
                        'Units', 'normalized', 'Position', [0.1 0.45 0.8 0.12], 'BackgroundColor', 'white');

    uicontrol('Parent', pnlDev, 'Style', 'text', 'String', 'Gain:', ...
              'Units', 'normalized', 'Position', [0.1 0.3 0.8 0.1]);
    editGain = uicontrol('Parent', pnlDev, 'Style', 'edit', 'String', num2str(src.Gain), ...
                         'Units', 'normalized', 'Position', [0.1 0.2 0.8 0.12], 'BackgroundColor', 'white');

    btnStart = uicontrol('Parent', pnlDev, 'Style', 'pushbutton', 'String', 'START', ...
                         'Units', 'normalized', 'Position', [0.1 0.02 0.8 0.15], ...
                         'BackgroundColor', [0.4 0.8 0.4], 'FontWeight', 'bold', 'Callback', @startCallback);

    % --- PANEL DE GRABACIÓN DE VIDEO (REORGANIZADO) ---
    pnlRecord = uipanel('Parent', fig, 'Title', 'Video Recording', ...
                        'Units', 'normalized', 'Position', [0.68 0.4 0.28 0.22]);

    % Título modo de grabación
    uicontrol('Parent', pnlRecord, 'Style', 'text', 'String', 'Modo de grabación:', ...
              'Units', 'normalized', 'Position', [0.1 0.82 0.8 0.1], 'FontWeight', 'bold');
    
    % Botones de radio
    rbTime = uicontrol('Parent', pnlRecord, 'Style', 'radiobutton', 'String', 'Por tiempo', ...
                       'Units', 'normalized', 'Position', [0.1 0.68 0.35 0.1], ...
                       'Value', 1, 'Callback', @toggleRecordMode);
    rbFrames = uicontrol('Parent', pnlRecord, 'Style', 'radiobutton', 'String', 'Por frames', ...
                         'Units', 'normalized', 'Position', [0.55 0.68 0.35 0.1], ...
                         'Value', 0, 'Callback', @toggleRecordMode);
    
    % Campo para segundos
    uicontrol('Parent', pnlRecord, 'Style', 'text', 'String', 'Segundos:', ...
              'Units', 'normalized', 'Position', [0.1 0.54 0.35 0.1]);
    editSeconds = uicontrol('Parent', pnlRecord, 'Style', 'edit', 'String', '5', ...
                            'Units', 'normalized', 'Position', [0.55 0.54 0.35 0.1], ...
                            'BackgroundColor', 'white', 'Enable', 'on');
    
    % Campo para frames
    uicontrol('Parent', pnlRecord, 'Style', 'text', 'String', 'Frames:', ...
              'Units', 'normalized', 'Position', [0.1 0.42 0.35 0.1]);
    editFrames = uicontrol('Parent', pnlRecord, 'Style', 'edit', 'String', '100', ...
                           'Units', 'normalized', 'Position', [0.55 0.42 0.35 0.1], ...
                           'BackgroundColor', 'white', 'Enable', 'off');
    
    % Selector de FPS
    uicontrol('Parent', pnlRecord, 'Style', 'text', 'String', 'FPS grabación:', ...
              'Units', 'normalized', 'Position', [0.1 0.28 0.4 0.1]);
    popupFPS = uicontrol('Parent', pnlRecord, 'Style', 'popupmenu', ...
                         'String', {'15 FPS', '30 FPS', '60 FPS', 'Máximo'}, ...
                         'Units', 'normalized', 'Position', [0.55 0.28 0.35 0.12], ...
                         'BackgroundColor', 'white', 'Value', 2);
    
    % Botón de grabación
    btnRecord = uicontrol('Parent', pnlRecord, 'Style', 'pushbutton', 'String', 'START RECORDING', ...
                          'Units', 'normalized', 'Position', [0.1 0.08 0.8 0.16], ...
                          'BackgroundColor', [0.8 0.2 0.2], 'ForegroundColor', 'white', ...
                          'FontWeight', 'bold', 'Enable', 'off', 'Callback', @startRecording);

    % --- PANEL DE PUNTO INTENSIDAD ---
    pnlPoint = uipanel('Parent', fig, 'Title', 'Point Intensity Plot', ...
                       'Units', 'normalized', 'Position', [0.68 0.15 0.28 0.22]);

    uicontrol('Parent', pnlPoint, 'Style', 'text', 'String', 'X:', ...
              'Units', 'normalized', 'Position', [0.05 0.7 0.2 0.2]);
    editX = uicontrol('Parent', pnlPoint, 'Style', 'edit', 'String', '320', ...
                      'Units', 'normalized', 'Position', [0.25 0.7 0.2 0.25], 'BackgroundColor', 'white');
    uicontrol('Parent', pnlPoint, 'Style', 'text', 'String', 'Y:', ...
              'Units', 'normalized', 'Position', [0.5 0.7 0.2 0.2]);
    editY = uicontrol('Parent', pnlPoint, 'Style', 'edit', 'String', '240', ...
                      'Units', 'normalized', 'Position', [0.7 0.7 0.2 0.25], 'BackgroundColor', 'white');

    uicontrol('Parent', pnlPoint, 'Style', 'text', 'String', 'Máx. puntos:', ...
              'Units', 'normalized', 'Position', [0.05 0.4 0.5 0.2]);
    editMaxPoints = uicontrol('Parent', pnlPoint, 'Style', 'edit', 'String', '100', ...
                              'Units', 'normalized', 'Position', [0.6 0.4 0.3 0.25], 'BackgroundColor', 'white');
    
    uicontrol('Parent', pnlPoint, 'Style', 'text', 'String', 'Stop:', ...
              'Units', 'normalized', 'Position', [0.05 0.1 0.2 0.2]);
    btnStop = uicontrol('Parent', pnlPoint, 'Style', 'pushbutton', 'String', 'STOP', ...
                        'Units', 'normalized', 'Position', [0.3 0.1 0.6 0.25], ...
                        'BackgroundColor', [0.8 0.3 0.3], 'ForegroundColor', 'white', ...
                        'Enable', 'off', 'Callback', @stopCallback);

    % --- PANEL DE CAPTURA DE IMÁGENES ---
    pnlCap = uipanel('Parent', fig, 'Title', 'Image Capture', ...
                     'Units', 'normalized', 'Position', [0.05 0.05 0.6 0.17]);

    uicontrol('Parent', pnlCap, 'Style', 'text', 'String', 'Nº imágenes:', ...
              'Units', 'normalized', 'Position', [0.05 0.6 0.3 0.3]);
    editNumImgs = uicontrol('Parent', pnlCap, 'Style', 'edit', 'String', '10', ...
                            'Units', 'normalized', 'Position', [0.4 0.6 0.25 0.3], 'BackgroundColor', 'white');

    btnCapture = uicontrol('Parent', pnlCap, 'Style', 'pushbutton', 'String', 'CAPTURE BATCH', ...
                           'Units', 'normalized', 'Position', [0.7 0.6 0.25 0.3], 'BackgroundColor', [0.2 0.6 1], ...
                           'Enable', 'off', 'Callback', @captureCallback);

    % --- CALLBACKS ---

    function startCallback(~, ~)
        try
            src.Brightness = str2double(editBright.String);
            src.Exposure = str2double(editExp.String);
            src.Gain = str2double(editGain.String);
            
            vid.FramesPerTrigger = Inf;
            vid.TriggerRepeat = Inf;
            
            if isprop(vid, 'FrameGrabInterval')
                vid.FrameGrabInterval = 1;
            end
            
            start(vid);
            
            set([editBright, editExp, editGain, btnStart], 'Enable', 'off');
            set([btnStop, btnCapture, btnRecord], 'Enable', 'on');
            set([editX, editY, editMaxPoints], 'Enable', 'off');
            
            img0 = getsnapshot(vid);
            [h, w] = size(img0);
            
            hImage = imshow(zeros(h, w), 'Parent', ax, 'DisplayRange', []);
            set(hImage, 'Interpolation', 'bilinear');
            axis(ax, 'image');
            
            preview(vid, hImage);
            
            x0 = str2double(editX.String);
            y0 = str2double(editY.String);
            hMarker = plot(ax, x0, y0, 'r+', 'MarkerSize', 15, 'LineWidth', 2);
            uistack(hMarker, 'top');
            
            cla(plotAx);
            hLine = animatedline(plotAx, 'Color', 'b', 'LineStyle', '-', 'Marker', '.');
            xlabel(plotAx, 'Muestra'); ylabel(plotAx, 'Intensidad');
            grid(plotAx, 'on');
            
            intensityBuffer = [];
            sampleCounter = 0;
            
            stop(tmr);
            tmr.Period = normalPeriod;
            start(tmr);
            disp(['Timer iniciado con ' num2str(1/normalPeriod) ' FPS']);
            drawnow;
            
        catch ME
            errordlg(['Error en Start: ' ME.message]);
            stopCallback();
        end
    end

    function stopCallback(~, ~)
        if isRecording
            stopRecording();
        end
        
        if strcmp(tmr.Running, 'on')
            stop(tmr);
            disp('Timer detenido');
        end
        stoppreview(vid);
        stop(vid);
        
        if ~isempty(hImage) && isvalid(hImage)
            delete(hImage);
            hImage = [];
        end
        if ~isempty(hMarker) && isvalid(hMarker)
            delete(hMarker);
            hMarker = [];
        end
        
        set([editBright, editExp, editGain, btnStart], 'Enable', 'on');
        set([btnStop, btnCapture, btnRecord], 'Enable', 'off');
        set([editX, editY, editMaxPoints], 'Enable', 'on');
        fprintf('Vista previa detenida.\n');
    end

    function toggleRecordMode(~, ~)
        if get(rbTime, 'Value') == 1
            set(rbFrames, 'Value', 0);
            set(editSeconds, 'Enable', 'on');
            set(editFrames, 'Enable', 'off');
        else
            set(rbTime, 'Value', 0);
            set(editFrames, 'Enable', 'on');
            set(editSeconds, 'Enable', 'off');
        end
    end

    function startRecording(~, ~)
        if isRecording
            stopRecording();
            return;
        end
        
        if get(rbTime, 'Value') == 1
            valor = str2double(editSeconds.String);
            modo = 'tiempo';
        else
            valor = str2double(editFrames.String);
            modo = 'frames';
        end
        
        if isnan(valor) || valor <= 0
            errordlg(['Ingrese un valor válido mayor que 0 para ' modo]);
            return;
        end
        
        fpsOptions = {'15', '30', '60', 'max'};
        selectedFPS = fpsOptions{get(popupFPS, 'Value')};
        
        if strcmp(selectedFPS, 'max')
            recordingPeriod = 0.001;
            recordingFPS = 'máxima';
        else
            recordingFPS = str2double(selectedFPS);
            recordingPeriod = 1/recordingFPS;
        end
        
        if get(rbTime, 'Value') == 1
            folderName = ['Recording_' datestr(now, 'yyyy-mm-dd_HHMMSS') '_' num2str(valor) 's_' num2str(recordingFPS) 'fps'];
        else
            folderName = ['Recording_' datestr(now, 'yyyy-mm-dd_HHMMSS') '_' num2str(valor) 'frames_' num2str(recordingFPS) 'fps'];
        end
        mkdir(folderName);
        
        isRecording = true;
        recordedFrames = {};
        
        stop(tmr);
        tmr.Period = recordingPeriod;
        start(tmr);
        
        disp(['Grabación iniciada a ' num2str(1/recordingPeriod) ' FPS']);
        
        if get(rbTime, 'Value') == 1
            set(btnRecord, 'String', sprintf('RECORDING... (%.1fs)', valor), 'BackgroundColor', [1 0 0]);
            recordingTimer = timer('ExecutionMode', 'singleShot', 'StartDelay', valor, ...
                                   'TimerFcn', @stopRecordingCallback);
            start(recordingTimer);
        else
            set(btnRecord, 'String', sprintf('RECORDING... (0/%d)', valor), 'BackgroundColor', [1 0 0]);
        end
    end

    function stopRecordingCallback(~, ~)
        stopRecording();
    end

    function stopRecording()
        if ~isRecording
            return;
        end
        
        isRecording = false;
        
        if ~isempty(recordingTimer) && isvalid(recordingTimer)
            stop(recordingTimer);
            delete(recordingTimer);
            recordingTimer = [];
        end
        
        stop(tmr);
        tmr.Period = normalPeriod;
        start(tmr);
        disp(['Timer restaurado a ' num2str(1/normalPeriod) ' FPS']);
        
        numFrames = length(recordedFrames);
        if numFrames > 0
            h = waitbar(0, sprintf('Guardando %d frames...', numFrames));
            for i = 1:numFrames
                imwrite(recordedFrames{i}, fullfile(folderName, sprintf('Frame_%04d.png', i)));
                if mod(i, 50) == 0
                    waitbar(i/numFrames, h, sprintf('Guardando frame %d/%d', i, numFrames));
                end
            end
            close(h);
            
            if get(rbTime, 'Value') == 1
                tiempoTotal = str2double(editSeconds.String);
                fpsEfectivos = numFrames / tiempoTotal;
                msgbox(['Grabación completada. ' num2str(numFrames) ' frames guardados.' char(10) ...
                        'FPS efectivos: ' num2str(fpsEfectivos, '%.1f')], 'Grabación Finalizada');
            else
                msgbox(['Grabación completada. ' num2str(numFrames) ' frames guardados.'], 'Grabación Finalizada');
            end
        else
            rmdir(folderName);
        end
        
        recordedFrames = {};
        set(btnRecord, 'String', 'START RECORDING', 'BackgroundColor', [0.8 0.2 0.2]);
    end

    function plotIntensityCallback(~, ~)
        if ~isvalid(vid)
            return;
        end
        
        try
            img = getsnapshot(vid);
            
            if isRecording
                recordedFrames{end+1} = img;
                
                if get(rbFrames, 'Value') == 1
                    maxFrames = str2double(editFrames.String);
                    currentFrames = length(recordedFrames);
                    set(btnRecord, 'String', sprintf('RECORDING... (%d/%d)', currentFrames, maxFrames));
                    
                    if currentFrames >= maxFrames
                        stopRecording();
                    end
                end
            end
            
            x = round(str2double(editX.String));
            y = round(str2double(editY.String));
            maxP = round(str2double(editMaxPoints.String));
            
            if isnan(x) || isnan(y) || isnan(maxP) || maxP < 1
                return;
            end
            
            [h, w] = size(img);
            if x < 1 || x > w || y < 1 || y > h
                return;
            end
            
            if ~isempty(hMarker) && isvalid(hMarker)
                set(hMarker, 'XData', x, 'YData', y);
                uistack(hMarker, 'top');
            end
            
            intensidad = double(img(y, x));
            intensityBuffer = [intensityBuffer; intensidad];
            sampleCounter = sampleCounter + 1;
            
            updateFreq = UPDATE_FREQ;
            if isRecording
                updateFreq = UPDATE_FREQ * 3;
            end
            
            addpoints(hLine, length(intensityBuffer), intensidad);
            
            if sampleCounter >= updateFreq || length(intensityBuffer) >= maxP
                xlim(plotAx, [0, maxP+1]);
                title(plotAx, sprintf('(%d,%d) - %d/%d', x, y, length(intensityBuffer), maxP));
                drawnow;
                sampleCounter = 0;
            end
            
            if length(intensityBuffer) >= maxP
                intensityBuffer = [];
                clearpoints(hLine);
                title(plotAx, sprintf('(%d,%d) - Reiniciando', x, y));
                drawnow;
                sampleCounter = 0;
            end
            
        catch ME
        end
    end

    function captureCallback(~, ~)
        numToSave = round(str2double(editNumImgs.String));
        if isnan(numToSave) || numToSave <= 0, return; end
        
        set(btnCapture, 'Enable', 'off', 'String', 'Saving...');
        
        folderName = ['Image_' datestr(now, 'yyyy-mm-dd_HHMMSS')];
        mkdir(folderName);
        
        try
            for i = 1:numToSave
                img = getsnapshot(vid);
                imwrite(img, fullfile(folderName, sprintf('Image_%03d.png', i)));
                pause(0.05);
            end
            msgbox(['Guardado con éxito en ' folderName], 'Finalizado');
        catch ME
            errordlg(['Error al guardar: ' ME.message]);
        end
        
        set(btnCapture, 'Enable', 'on', 'String', 'CAPTURE BATCH');
    end

    set(fig, 'CloseRequestFcn', @(f,e) cleanup(f));
    function cleanup(f)
        if isRecording
            stopRecording();
        end
        if strcmp(tmr.Running, 'on')
            stop(tmr);
        end
        delete(tmr);
        if isvalid(vid)
            stoppreview(vid);
            stop(vid);
            delete(vid);
        end
        delete(f);
    end
end