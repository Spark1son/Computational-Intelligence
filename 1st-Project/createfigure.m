function createfigure(Name, labels, signals, zoomparams)


    fig = figure('Visible','off', 'Units','points', 'Position',[10 10 800 500]);
    axMain = axes('Parent',fig); %#ok<LAXES>
    hold(axMain,'on');
    axMain.FontSize = 12;
    axMain.TickDir  = 'out';
    axMain.XGrid    = 'on';
    axMain.YGrid    = 'on';
    xlabel(axMain,'Time (seconds)');
    title(axMain, Name);


    nSig = numel(signals);
    for k = 1:nSig
        ts = signals(k).Values;        
      
        lbl = string(labels(k)) + " " + string(signals(k).Name);
        
        plot(axMain, ts.Time, ts.Data, 'LineWidth', 1, 'DisplayName', lbl);
    end

    
    lgd = legend(axMain, 'Location','southeast');

  
    if exist('zoomparams','var') && ~isempty(zoomparams)
        
        drawnow; 
        axPos  = axMain.Position;
        lgdPos = lgd.Position;

      
        Nz = size(zoomparams,1);
        Nz = min(Nz, 2);   
       
        insetW = 0.26 * axPos(3);
        insetH = 0.22 * axPos(4);

       
        baseX = min(axPos(1) + axPos(3) - insetW - 0.01, lgdPos(1) - insetW - 0.02);
        baseY = min(axPos(2) + axPos(4) - insetH - 0.01, lgdPos(2) + lgdPos(4) - insetH);

       
        dx = 0.015 + 0.02*rand(); 
        for z = 1:Nz
            
            posZ = [baseX - (z-1)*(insetW + dx), baseY, insetW, insetH];
            axZ = axes('Parent',fig, ...
                'Position', posZ, ...
                'Box','on', 'XLimitMethod','tight', 'YLimitMethod','padded');
            hold(axZ,'on');

            t0 = zoomparams(z,1);
            t1 = zoomparams(z,2);

          
            for k = 1:nSig
                ts = signals(k).Values;
                idx = (ts.Time > t0 & ts.Time < t1);
                if any(idx)
                    plot(axZ, ts.Time(idx), ts.Data(idx), 'LineWidth', 0.9);
                end
            end

            pbaspect(axZ, [16 9 1]);
            hold(axZ,'off');
        end
    end

    hold(axMain,'off');

    
    safeName = regexprep(string(Name), '\s+', '_'); 
    outPath  = "../images/" + safeName + ".png";
    exportgraphics(fig, outPath);

    close(fig);
end
