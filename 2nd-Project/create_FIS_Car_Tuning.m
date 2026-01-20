%% Create FIS_Car_Tuning.fis 
clear; clc;

fis = mamfis("Name","FIS_Car_Tuning", ...
    "AndMethod","min","OrMethod","max", ...
    "ImplicationMethod","min","AggregationMethod","max", ...
    "DefuzzificationMethod","centroid");

% Input1: dv [0 1]  (VS,S,M,L: trimf; VL: trapmf)
fis = addInput(fis,[0 1],"Name","dv");
fis = addMF(fis,"dv","trimf",[-0.2 0 0.2],"Name","VS");
fis = addMF(fis,"dv","trimf",[0 0.2 0.4],"Name","S");
fis = addMF(fis,"dv","trimf",[0.2 0.4 0.6],"Name","M");
fis = addMF(fis,"dv","trimf",[0.4 0.6 0.8],"Name","L");
fis = addMF(fis,"dv","trapmf",[0.6 0.8 1 1.2],"Name","VL");

% Input2: dh [0 1]
fis = addInput(fis,[0 1],"Name","dh");
fis = addMF(fis,"dh","trimf",[-0.25 0 0.25],"Name","VS");
fis = addMF(fis,"dh","trimf",[0 0.25 0.5],"Name","S");
fis = addMF(fis,"dh","trimf",[0.25 0.5 0.75],"Name","M");
fis = addMF(fis,"dh","trimf",[0.5 0.75 1],"Name","L");
fis = addMF(fis,"dh","trimf",[0.75 1 1.25],"Name","VL");

% Input3: theta [-1 1]
fis = addInput(fis,[-1 1],"Name","theta");
fis = addMF(fis,"theta","trimf",[-1.5 -1 -0.5],"Name","NL");
fis = addMF(fis,"theta","trimf",[-1 -0.5 0],"Name","NS");
fis = addMF(fis,"theta","trimf",[-0.5 0 0.5],"Name","ZE");
fis = addMF(fis,"theta","trimf",[0 0.5 1],"Name","PS");
fis = addMF(fis,"theta","trimf",[0.5 1 1.5],"Name","PL");

% Output: dtheta [-1 1]
fis = addOutput(fis,[-1 1],"Name","dtheta");
fis = addMF(fis,"dtheta","trimf",[-1.5 -1 -0.5],"Name","NL");
fis = addMF(fis,"dtheta","trimf",[-1 -0.5 0],"Name","NS");
fis = addMF(fis,"dtheta","trimf",[-0.5 0 0.5],"Name","ZE");
fis = addMF(fis,"dtheta","trimf",[0 0.5 1],"Name","PS");
fis = addMF(fis,"dtheta","trimf",[0.5 1 1.5],"Name","PL");

% Rules: [dv dh theta  dtheta  weight  AND(1)]
ruleList = [ ...
0 5 3 3 1 1; 0 4 3 3 1 1; 0 3 3 3 1 1; 0 2 3 4 1 1; 0 1 3 5 1 1;
0 5 4 2 1 1; 0 4 4 2 1 1; 0 3 4 2 1 1; 0 2 4 3 1 1; 0 1 4 4 1 1;
0 5 5 1 1 1; 0 4 5 1 1 1; 0 3 5 1 1 1; 0 2 5 2 1 1; 0 1 5 3 1 1;
0 5 2 4 1 1; 0 4 2 4 1 1; 0 3 2 4 1 1; 0 2 2 5 1 1; 0 1 2 5 1 1;
0 5 1 5 1 1; 0 4 1 5 1 1; 0 3 1 5 1 1; 0 2 1 5 1 1; 0 1 1 5 1 1;
1 0 1 5 1 1; 1 0 2 5 1 1; 1 0 3 4 1 1; 1 0 4 4 1 1; 1 0 5 3 1 1];
fis = addRule(fis, ruleList);

writeFIS(fis,"FIS_Car_Tuning");
disp("Saved FIS_Car_Tuning.fis");
showrule(fis)  
