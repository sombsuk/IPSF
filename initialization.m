function X = initialization(N, Dim, UB, LB)
rng('shuffle'); % ทำให้การสุ่มเปลี่ยนแปลงทุกครั้ง

X = zeros(N, Dim);

% สุ่มค่าตามช่วงที่กำหนด แต่ไม่มีทศนิยมที่ละเอียดเกินไป
X(:,1) = randi([(LB(1)/5), (UB(1)/5)], N, 1) * 5;  % Temperature: ปรับทีละ 5°C
X(:,2) = randi([(LB(2)*10), (UB(2)*10)], N, 1) / 10;  % Residence Time: ปรับทีละ 0.1 s
X(:,3) = randi([(LB(3)/50), (UB(3)/50)], N, 1) * 50;  % N2 Flow: ปรับทีละ 50 kg/hr
X(:,4) = randi([(LB(4)*10), (UB(4)*10)], N, 1) / 10;  % F1 Pressure: ปรับทีละ 0.1 bar
X(:,5) = randi([(LB(5)/5), (UB(5)/5)], N, 1) * 5;     % F1 Temperature: ปรับทีละ 5°C

X = min(max(X, LB), UB); % ป้องกันค่าหลุดขอบ
end
