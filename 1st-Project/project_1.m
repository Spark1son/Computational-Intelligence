clear; clc;

%% --- Αναλογικός (γραμμικός) PI Ελεγκτής ---
K_P = 200/150;
mu_val = 19;
K_I = K_P * mu_val;

G_sys = tf(18.69, [1 12.064]);
PI_ctrl = tf([K_P K_I], [1 0]);
CL_sys = minreal(G_sys * PI_ctrl / (1 + G_sys * PI_ctrl));
info_lin = stepinfo(CL_sys);

%% --- Αρχική ρύθμιση Fuzzy-PI ---
alpha = 1 / mu_val;
K_e = 1;
K_d = alpha * K_e;
K_1 = K_P / (alpha * K_e);

mdlName = "fuzzy_control_simu";
load_system("simulink/control_simu");

% Εξαγωγή εικόνων Simulink μοντέλου
print('-scontrol_simu', '-dpng', '-r200', '../images/model_overview');
print('-scontrol_simu/Fuzzy PI Controller', '-dpng', '-r200', '../images/fuzzy_block');

% Προετοιμασία για προσομοίωση
simInit = Simulink.SimulationInput(mdlName);
simInit = setBlockParameter(simInit, "control_simu/Signal Editor", "ActiveScenario", "Step");
simInit = setModelParameter(simInit, "StartTime", "-0.05", "StopTime", "0.5", ...
    "SolverType", "Variable-step", "MaxStep", "0.001");
simInit.UserString = "Initial";

out_init = sim(simInit);

%% --- Τελική ρύθμιση Fuzzy-PI (με συντονισμό) ---
alpha_tuned = alpha * 0.4;
K_e_tuned = K_e * 1.5;
K_d_tuned = alpha_tuned * K_e_tuned;
K_1_tuned = 3.4 * K_1;

simTuned = setVariable(simInit, 'a', alpha_tuned);
simTuned = setVariable(simTuned, 'Ke', K_e_tuned);
simTuned = setVariable(simTuned, 'Kd', K_d_tuned);
simTuned = setVariable(simTuned, 'K1', K_1_tuned);
simTuned.UserString = "Final";

out_tuned = sim(simTuned);

% Ανάλυση βηματικής απόκρισης
info_init = stepinfo(out_init.logsout{1}.Values.Data, out_init.logsout{1}.Values.Time, 150, 0);
info_tuned = stepinfo(out_tuned.logsout{1}.Values.Data, out_tuned.logsout{1}.Values.Time, 150, 0);

fprintf("Analog PI: Rise=%.2fms, Overshoot=%.2f%%, Settling=%.2fms\n", ...
    info_lin.RiseTime*1000, info_lin.Overshoot, info_lin.SettlingTime*1000);
fprintf("Before tuning: Rise=%.2fms, Overshoot=%.2f%%, Settling=%.2fms\n", ...
    info_init.RiseTime*1000, info_init.Overshoot, info_init.SettlingTime*1000);
fprintf("After tuning:  Rise=%.2fms, Overshoot=%.2f%%, Settling=%.2fms\n", ...
    info_tuned.RiseTime*1000, info_tuned.Overshoot, info_tuned.SettlingTime*1000);

createfigure("Fuzzy-PI Comparison", ["Initial" "Tuned" "Step"], ...
    [out_init.logsout{1}, out_tuned.logsout{1}, out_tuned.logsout{2}]);

%% --- Σενάριο 1 ---
scnName = "Scenario1";
simInit = setBlockParameter(simInit, "control_simu/Signal Editor", "ActiveScenario", scnName);
simInit = setModelParameter(simInit, "StartTime", "0", "StopTime", "30");
out_scn1_init = sim(simInit);

simTuned = setBlockParameter(simTuned, "control_simu/Signal Editor", "ActiveScenario", scnName);
out_scn1_tuned = sim(simTuned);

createfigure("Scenario 1", ["Initial" "Tuned" "Linear" "Pulse"], ...
    [out_scn1_init.logsout{1}, out_scn1_tuned.logsout{1}, out_scn1_tuned.logsout{2}, out_scn1_tuned.logsout{3}], ...
    [[9.98 10.25]; [19.98 20.25]]);

%% --- Σάρωση Παραμέτρων ---
scale_factors = [0.5 1.0 2];
Ke_set = K_e * scale_factors;
a_set = alpha * scale_factors;
K1_set = K_1 * scale_factors;

simArr = repmat(Simulink.SimulationInput(mdlName), 1, 9);
for i = 1:3
    simArr(i) = setVariable(simArr(i), 'Ke', Ke_set(i));
    simArr(i+3) = setVariable(simArr(i+3), 'Kd', a_set(i)*K_e);
    simArr(i+6) = setVariable(simArr(i+6), 'K1', K1_set(i));
end
simArr = setBlockParameter(simArr, "control_simu/Signal Editor", "ActiveScenario", "Step");
simArr = setModelParameter(simArr, "StartTime", "-0.05", "StopTime", "0.3", ...
    "SolverType", "Variable-step", "MaxStep", "0.0005");

out_sweep = sim(simArr);

createfigure("Sweep Ke", compose("Ke=%.1f", Ke_set), [out_sweep(1).logsout{1}, out_sweep(2).logsout{1}, out_sweep(3).logsout{1}]);
createfigure("Sweep a", compose("a=%.3f", a_set), [out_sweep(4).logsout{1}, out_sweep(5).logsout{1}, out_sweep(6).logsout{1}]);
createfigure("Sweep K1", compose("K1=%.2f", K1_set), [out_sweep(7).logsout{1}, out_sweep(8).logsout{1}, out_sweep(9).logsout{1}]);

%% --- Επιφάνεια FIS ---
fis_model = readfis("flb.fis");
[X, Y, Z] = gensurf(fis_model, gensurfOptions("NumGridPoints", [9, 9]));
fig = figure('visible','off');
surf(X, Y, Z);
xlabel("Error (E)"); ylabel("ΔError"); zlabel("ΔU"); view(3);
exportgraphics(fig, "../images/fis_surface.png");
close(fig);

% Παράδειγμα αξιολόγησης FIS
evalfis(fis_model, [-0.25, 0.25]);

%% --- Σενάριο 2 ---
simInit = setBlockParameter(simInit, "control_simu/Signal Editor", "ActiveScenario", "Scenario2");
out_scn2_init = sim(simInit);

simTuned = setBlockParameter(simTuned, "control_simu/Signal Editor", "ActiveScenario", "Scenario2");
out_scn2_tuned = sim(simTuned);

createfigure("Scenario 2", ["Initial" "Tuned" "Linear" "Trapezoid"], ...
    [out_scn2_init.logsout{1}, out_scn2_tuned.logsout{1}, out_scn2_tuned.logsout{2}, out_scn2_tuned.logsout{3}], ...
    [[9.98 10.2]; [19.98 20.2]]);

%% --- Σενάριο 3 με Διαταραχή ---
mdlDist = "control_simu_disturbance";
load_system("simulink/control_simu_disturbance");
print('-scontrol_simu_disturbance', '-dpng', '-r200', '../images/model_disturbance');

simDist_init = Simulink.SimulationInput(mdlDist);
simDist_init = setBlockParameter(simDist_init, "control_simu_disturbance/Signal Editor", "ActiveScenario", "Step");
simDist_init = setModelParameter(simDist_init, "StartTime", "0", "StopTime", "30", ...
    "SolverType", "Variable-step", "MaxStep", "0.001");
simDist_init.UserString = "Scenario 3";

out_dist_init = sim(simDist_init);

simDist_tuned = setVariable(simDist_init, 'a', alpha_tuned);
simDist_tuned = setVariable(simDist_tuned, 'Ke', K_e_tuned);
simDist_tuned = setVariable(simDist_tuned, 'Kd', K_d_tuned);
simDist_tuned = setVariable(simDist_tuned, 'K1', K_1_tuned);
out_dist_tuned = sim(simDist_tuned);

createfigure("Scenario 3", ["Initial" "Tuned" "Reference" "Step"], ...
    [out_dist_init.logsout{3}, out_dist_tuned.logsout{3}, out_dist_tuned.logsout{4}, out_dist_tuned.logsout{2}], ...
    [[9.98 10.2]; [19.98 20.2]]);

createfigure("Scenario 3 - Disturbance", ["Output" "Disturbance"], ...
    [out_dist_tuned.logsout{3}, out_dist_tuned.logsout{1}]);
