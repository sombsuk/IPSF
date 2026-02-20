function initAspen()
    global Aspen
    Aspen = actxserver('Apwn.Document.39.0');
    [stat, mess] = fileattrib;
    Aspen.invoke('InitFromArchive2', [mess.Name '\waffia.bkp']);
    Aspen.Visible = 1;
    Aspen.SuppressDialogs = 1;
    Aspen.Engine.Run2(1);

    while Aspen.Engine.IsRunning == 1  
        pause(5);
    end
end
