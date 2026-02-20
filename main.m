clear all; 
clc;

% เชื่อมต่อ Aspen Plus
initAspen();

Solution_no = 10;  % จำนวนประชากร (Population Size)
M_Iter = 10;    % จำนวนรอบ Iteration ของ AO

% กำหนดค่าขอบเขตพารามิเตอร์ของ Aspen
LB = [450, 0.5, 500, 0.5, 100]; % เพิ่มค่า Lower Bound 
UB = [600, 2, 2000, 2, 150];  % เพิ่มค่า Upper Bound
Dim = 5;  % จำนวนตัวแปรที่ใช้ (Temperature, Residence Time, Pressure, N2 Flow)

% ใช้ฟังก์ชัน Aspen Plus เป็นฟังก์ชันเป้าหมาย
F_obj = @AO_Objective;

% รัน AO Algorithm
[Best_FF, Best_P, conv] = AO(Solution_no, M_Iter, LB, UB, Dim, F_obj);

% พล็อตกราฟการลู่เข้า
if isempty(conv)
    error('❌ ค่าของ conv ว่าง! ตรวจสอบว่า AO อัปเดตค่าหรือไม่');
end

figure;
plot(-conv, 'r', 'LineWidth', 2);  % กลับค่า D ให้แสดงบวก
title('Convergence of AO with Aspen');
xlabel('Iteration');
ylabel('Best Desirability (D)');
grid on;

% 📌 อ่านค่าที่บันทึกจาก Excel
result_file = fullfile(pwd, 'AO_Results.xlsx');
if exist(result_file, 'file') == 2
    data = readmatrix(result_file);

    % ดึงค่าของ Bio-Oil, CO2e และ Ele_Cost
    BioOil = data(2:end, 7); % คอลัมน์ 7 คือ Bio-Oil Mass Flow (kg/s)
    CO2e = data(2:end, 10);   % คอลัมน์ 10 คือ CO2e (Tonne/yr)
    Ele_Cost = data(2:end, 11); % คอลัมน์ 11 คือ Elec Cost (USD/year)

    % 📊 พล็อตกราฟ Pareto Front (Bio-Oil vs CO2e)
    figure;
    scatter(CO2e, BioOil, 80, 'filled');
    xlabel('CO2 Emission (Tonne/yr)');
    ylabel('Bio-Oil Mass Flow (kg/s)');
    title('Pareto Front: Bio-Oil vs CO2e');
    drawnow;
    grid on;

    % 📊 พล็อตกราฟ Pareto Front (Bio-Oil vs Ele_Cost)
    figure;
    scatter(Ele_Cost, BioOil, 80, 'filled');
    xlabel('Electricity Cost (USD/year)');
    ylabel('Bio-Oil Mass Flow (kg/s)');
    title('Pareto Front: Bio-Oil vs Electricity Cost');
    drawnow;
    grid on;

    % 📊 พล็อตกราฟ Pareto Front 3D (Bio-Oil vs CO2e vs Electricity Cost)
    figure;
    scatter3(CO2e, Ele_Cost, BioOil, 80, 'filled');
    xlabel('CO2 Emission (Tonne/yr)');
    ylabel('Electricity Cost (USD/year)');
    zlabel('Bio-Oil Mass Flow (kg/s)');
    title('Pareto Front: Bio-Oil vs CO2e vs Electricity Cost');
    grid on;
    drawnow;
    view(135, 30);
    set(gcf, 'Visible', 'on');
end

% 📌 ตรวจสอบว่ามีค่าการลู่เข้าหรือไม่
if exist('conv', 'var') && ~isempty(conv)
    num_iterations = length(conv);
    iterations = 1:num_iterations;

    figure;
    plot(iterations, -conv, 'r', 'LineWidth', 2);
    xlabel('Iteration');
    ylabel('Best Desirability (D)');
    title('Convergence of AO with Aspen');
    grid on;
    drawnow;
end
