function Obj = AO_Objective(X)
    global Aspen
    format shortG
    persistent sim_count Solution_no M_Iter
    if isempty(sim_count)
        sim_count = 0;
    end
    sim_count = sim_count + 1;

    % คำนวณรอบที่เท่าไรในแต่ละ iteration
    if isempty(Solution_no), Solution_no = 10; end
    if isempty(M_Iter), M_Iter = 10; end
    iter = ceil(sim_count / Solution_no);
    run_in_iter = mod(sim_count - 1, Solution_no) + 1;

    % ตรวจสอบ Aspen
    if isempty(Aspen) || ~isvalid(Aspen)
        fprintf('⚠️ Aspen Plus ถูกปิด! กำลังรีสตาร์ท...\n');
        initAspen();
        pause(60);

        retry_count = 0;
        max_retries = 5;
        while (isempty(Aspen) || ~isvalid(Aspen)) && retry_count < max_retries
            fprintf('🔄 กำลังรอ Aspen Plus พร้อมทำงาน... (รอบที่ %d)\n', retry_count + 1);
            pause(5);
            retry_count = retry_count + 1;
        end

        if isempty(Aspen) || ~isvalid(Aspen)
            error('❌ ไม่สามารถเชื่อมต่อกับ Aspen Plus ได้หลังจากพยายามหลายครั้ง! กรุณาเปิด Aspen Plus ด้วยตนเอง');
        end
    end

    % ตัวแปรต้น
    PYR_Temp = X(1);
    PYR_Time = X(2);
    N2_Flow  = X(3);
    F1_Pres  = X(4);
    F1_Temp  = X(5);

    % Noise
    PYR_Time = min(max(PYR_Time + randn() * 0.05, 0.5), 2);
    PYR_Temp = min(max(PYR_Temp + randn() * 5, 450), 600);
    N2_Flow  = min(max(N2_Flow + randn() * 50, 500), 2000);
    F1_Pres  = min(max(F1_Pres + randn() * 0.25, 0.5), 2);
    F1_Temp  = min(max(F1_Temp + randn() * 25, 100), 150);

    % ส่งเข้า Aspen
    Aspen.Tree.FindNode('\Data\Blocks\PYR\Data\Blocks\PYR1\Input\TEMP').Value = PYR_Temp;
    Aspen.Tree.FindNode('\Data\Blocks\PYR\Data\Blocks\PYR2\Input\TEMP').Value = PYR_Temp;
    Aspen.Tree.FindNode('\Data\Blocks\PYR\Data\Blocks\PYR3\Input\TEMP').Value = PYR_Temp;
    Aspen.Tree.FindNode('\Data\Blocks\PYR\Data\Blocks\PYR2\Input\RES_TIME').Value = PYR_Time;
    Aspen.Tree.FindNode('\Data\Streams\N2\Input\TOTFLOW\MIXED').Value = N2_Flow;
    Aspen.Tree.FindNode('\Data\Blocks\SEP2\Input\PRES').Value = F1_Pres;
    Aspen.Tree.FindNode('\Data\Blocks\SEP2\Input\TEMP').Value = F1_Temp;

    % Run
    Aspen.Reinit;
    Aspen.Engine.Run2(1);
    while Aspen.Engine.IsRunning == 1
        pause(5);
    end

    % ดึงผลลัพธ์
    Mass_BioOil = Aspen.Tree.FindNode('\Data\Streams\BIO-OIL\Output\RES_MASSFLOW').Value;
    Mass_Char   = Aspen.Tree.FindNode('\Data\Streams\CHAR\Output\RES_MASSFLOW').Value;
    Mass_Gas    = Aspen.Tree.FindNode('\Data\Streams\GAS\Output\RES_MASSFLOW').Value - 1.05;
    CO2Plant    = Aspen.Tree.FindNode('\Data\Results Summary\Utility-Sum\Output\HTOTCO2E\PLANT').Value;
    CO2PYR      = Aspen.Tree.FindNode('\Data\Results Summary\Utility-Sum\Output\HTOTCO2E\PYR').Value;
    Ele_Cost    = Aspen.Tree.FindNode('\Data\Utilities\ELECTRIC\Output\UTL_TCOST').Value * 60;
    CO2e = ((CO2Plant + CO2PYR) * 360 * 24 * 365 / 1000) / 1000;

    % Normalized Desirability
    BioOil_min = 0.8; BioOil_max = 2;
    CO2e_min = 5; CO2e_max = 8.8;
    Ele_Cost_min = 3; Ele_Cost_max = 5.5;

    d1 = max(0, min(1, (Mass_BioOil - BioOil_min) / (BioOil_max - BioOil_min)));
    d2 = max(0, min(1, (CO2e_max - CO2e) / (CO2e_max - CO2e_min)));
    d3 = max(0, min(1, (Ele_Cost_max - Ele_Cost) / (Ele_Cost_max - Ele_Cost_min)));

    D = (d1 * d2 * d3)^(1/3);
    Obj = -D;

    % บันทึกผล
    result_file = fullfile(pwd, 'AO_Results.xlsx');
    new_data = {iter, run_in_iter, PYR_Temp, PYR_Time, N2_Flow, F1_Pres, F1_Temp, Mass_BioOil, Mass_Char, Mass_Gas, CO2e, Ele_Cost, D};

    if exist(result_file, 'file') == 2
        try
            old_data = readcell(result_file);
            all_data = [old_data; new_data];
        catch
            warning('เกิดข้อผิดพลาดในการอ่านไฟล์ Excel');
            return;
        end
    else
        headers = {'Iteration', 'Run in Iteration', 'Temperature (°C)', 'Residence Time (s)', 'N2 Flow (kg/hr)', 'F1 Pressure (bar)', 'F1 Temp (°C)', 'Bio-Oil Mass Flow (kg/s)', 'Char Mass Flow (kg/s)', 'Gas Mass Flow (kg/s)', 'CO2e (Tonne/yr)', 'Elec Cost (USD/year)', 'Desirability (D)'};
        all_data = [headers; new_data];
    end

    if exist(result_file, 'file') == 2
        delete(result_file);
    end
    writecell(all_data, result_file);

    % แสดงผลลัพธ์พร้อมระบุรอบ
    fprintf('\n🔄 รันครั้งที่ %d ของ Iteration %d\n', run_in_iter, iter);
    fprintf('\x1b[36m📊 Bio-Oil: %.6f kg/s\x1b[0m\n', Mass_BioOil);
    fprintf('\x1b[32m🌱 CO2e: %.2f ktCO₂e/yr\x1b[0m\n', CO2e);
    fprintf('\x1b[35m⚡ Elec Cost: %.2f USD/min\x1b[0m\n', Ele_Cost);
    fprintf('\x1b[33m🎯 Desirability (D): %.6f\x1b[0m\n', D);
end
