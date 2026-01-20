%% Create FIS_Car.fis 
clear; clc; close all;

% System
fis = mamfis( ...
    "Name","FIS_Car", ...
    "AndMethod","min", "OrMethod","max", ...
    "ImplicationMethod","min", "AggregationMethod","max", ...
    "DefuzzificationMethod","centroid");

%% Inputs
% Input1: dv in [0 1], 5 trimf (VS S M L VL)
fis = addInput(fis,[0 1],"Name","dv");
fis = addMF(fis,"dv","trimf",[-0.25 0 0.25],"Name","VS");
fis = addMF(fis,"dv","trimf",[0 0.25 0.5],"Name","S");
fis = addMF(fis,"dv","trimf",[0.25 0.5 0.75],"Name","M");
fis = addMF(fis,"dv","trimf",[0.468 0.718 0.968],"Name","L");
fis = addMF(fis,"dv","trimf",[0.75 1 1.25],"Name","VL");

% Input2: dh in [0 1]
fis = addInput(fis,[0 1],"Name","dh");
fis = addMF(fis,"dh","trimf",[-0.25 0 0.25],"Name","VS");
fis = addMF(fis,"dh","trimf",[0 0.25 0.5],"Name","S");
fis = addMF(fis,"dh","trimf",[0.25 0.5 0.75],"Name","M");
fis = addMF(fis,"dh","trimf",[0.5 0.75 1],"Name","L");
fis = addMF(fis,"dh","trimf",[0.75 1 1.25],"Name","VL");

% Input3: theta in [-1 1] (NL NS ZE PS PL)
fis = addInput(fis,[-1 1],"Name","theta");
fis = addMF(fis,"theta","trimf",[-1.5 -1 -0.5],"Name","NL");
fis = addMF(fis,"theta","trimf",[-1 -0.5 0],"Name","NS");
fis = addMF(fis,"theta","trimf",[-0.5 0 0.5],"Name","ZE");
fis = addMF(fis,"theta","trimf",[0 0.5 1],"Name","PS");
fis = addMF(fis,"theta","trimf",[0.5 1 1.5],"Name","PL");

%% Output
% Output1: dtheta in [-1 1] (NL NS ZE PS PL)
fis = addOutput(fis,[-1 1],"Name","dtheta");
fis = addMF(fis,"dtheta","trimf",[-1.5 -1 -0.5],"Name","NL");
fis = addMF(fis,"dtheta","trimf",[-1 -0.5 0],"Name","NS");
fis = addMF(fis,"dtheta","trimf",[-0.5 0 0.5],"Name","ZE");
fis = addMF(fis,"dtheta","trimf",[0 0.5 1],"Name","PS");
fis = addMF(fis,"dtheta","trimf",[0.5 1 1.5],"Name","PL");

%% Rules (numeric). Row: [dv dh theta,  dtheta,  weight, AND=1/OR=2]
ruleList = [ ...
0 5 3 3 1 1;
0 4 3 3 1 1;
0 3 3 3 1 1;
0 2 3 4 1 1;
0 1 3 5 1 1;
0 5 4 2 1 1;
0 4 4 2 1 1;
0 3 4 2 1 1;
0 2 4 3 1 1;
0 1 4 4 1 1;
0 5 5 1 1 1;
0 4 5 1 1 1;
0 3 5 1 1 1;
0 2 5 2 1 1;
0 1 5 3 1 1;
0 5 2 4 1 1;
0 4 2 4 1 1;
0 3 2 4 1 1;
0 2 2 5 1 1;
0 1 2 5 1 1;
0 5 1 5 1 1;
0 4 1 5 1 1;
0 3 1 5 1 1;
0 2 1 5 1 1;
0 1 1 5 1 1;
1 0 1 5 1 1;
1 0 2 5 1 1;
1 0 3 4 1 1;
1 0 4 4 1 1;
1 0 5 3 1 1];
fis = addRule(fis, ruleList);

%% Save as .fis 
writeFIS(fis,"FIS_Car");
disp("Saved FIS_Car.fis");
assert(numel(fis.Inputs)==3 && numel(fis.Outputs)==1);
assert(numel(fis.Rules)==30);
showrule(fis)  
