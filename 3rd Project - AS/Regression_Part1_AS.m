%% Assignment 3 Part 1 
clear; clc; close all;
rng(0);

set(groot,'defaultTextInterpreter','none');
set(groot,'defaultAxesTickLabelInterpreter','none');
set(groot,'defaultLegendInterpreter','none');

% Import dataset from the specified path
dataFile = 'airfoil_self_noise.dat';
if ~isfile(dataFile)
    error('File "%s" not found in the current folder.', dataFile);
end
dataset = importdata(dataFile);

% Dataset split into 60% training, 20% validation, and 20% testing sets
[trainData, validationData, testData] = split_scale(dataset, 1);
trainTargetData      = trainData(:, end);
validationTargetData = validationData(:, end);
testTargetData       = testData(:, end);

%% TSK Models 1-4
modelNames = {'TSK_Model_1','TSK_Model_2','TSK_Model_3','TSK_Model_4'};

FISoptions(1) = genfisOptions('GridPartition', ...
    'InputMembershipFunctionType','gbellmf', ...
    'NumMembershipFunctions',2, ...
    'OutputMembershipFunctionType','constant');

FISoptions(2) = genfisOptions('GridPartition', ...
    'InputMembershipFunctionType','gbellmf', ...
    'NumMembershipFunctions',3, ...
    'OutputMembershipFunctionType','constant');

FISoptions(3) = genfisOptions('GridPartition', ...
    'InputMembershipFunctionType','gbellmf', ...
    'NumMembershipFunctions',2, ...
    'OutputMembershipFunctionType','linear');

FISoptions(4) = genfisOptions('GridPartition', ...
    'InputMembershipFunctionType','gbellmf', ...
    'NumMembershipFunctions',3, ...
    'OutputMembershipFunctionType','linear');

initialFIS(1) = genfis(trainData(:,1:end-1), trainTargetData, FISoptions(1));
for i = 2:4
    initialFIS(i) = genfis(trainData(:,1:end-1), trainTargetData, FISoptions(i));
end

numModels = length(initialFIS);

% Metrics
metricsNames  = {'MSE','RMSE','NMSE','NDEI','R2'};
metricsValues = nan(length(metricsNames), numModels);

% ANFIS options
ANFISoptions = anfisOptions;
ANFISoptions.ValidationData = validationData;
ANFISoptions.EpochNumber    = 100;

% Preallocations
nInputs = size(trainData,2) - 1;
yPred   = nan(size(testData,1), numModels);

for i = 1:numModels
    % Train
    ANFISoptions.InitialFIS = initialFIS(i);
    [~, trainError(:, i), ~, validationFIS(i), validationError(:, i)] = anfis(trainData, ANFISoptions);

    figure('Name',sprintf('TSK_model_%d - MFs', i));
    tl = tiledlayout(3,2,'TileSpacing','compact','Padding','compact'); 
    for j = 1:nInputs
        nexttile;
        plotmf(validationFIS(i), 'input', j);
        title(sprintf('Input %d', j));
        xlabel(sprintf('in%d', j));
        ylabel('Degree of Membership');
        grid on;
    end
    sgtitle(sprintf('TSK\\_model\\_%d — Membership Functions (all inputs)', i));

    % Learning curve
    figure('Name',sprintf('Learning Curve - TSK_model_%d', i));
    plot([trainError(:, i) validationError(:, i)], 'LineWidth',1.1);
    grid on;
    xlabel('Number of Iterations');
    ylabel('Error');
    legend('Training Error','Validation Error','Location','best');
    title('Learning Curve');

    % Test predictions & error
    yPred(:, i) = evalfis(validationFIS(i), testData(:,1:end-1));
    predictionError(:, i) = yPred(:, i) - testTargetData;

    % Prediction error plot
    figure('Name',sprintf('Prediction Error - TSK_model_%d', i));
    plot(predictionError(:, i), 'LineWidth',1.0);
    grid on;
    xlabel('Sample');
    ylabel('Error');
    title('Prediction Error');

    % Metrics
    metricsValues(1, i) = mse(yPred(:, i), testTargetData);     % MSE
    metricsValues(2, i) = RMSE(yPred(:, i), testTargetData);    % RMSE
    metricsValues(3, i) = NMSE(yPred(:, i), testTargetData);    % NMSE
    metricsValues(4, i) = NDEI(yPred(:, i), testTargetData);    % NDEI
    metricsValues(5, i) = R2(yPred(:, i), testTargetData);      % R^2
end

disp(array2table(metricsValues, 'VariableNames', modelNames, 'Rownames', metricsNames));

%% Local Functions
function NDEIvalue = NDEI(yPred, y)
    NDEIvalue = sqrt(NMSE(yPred, y));
end

function NMSE_ans = NMSE(y_hat, y)
    NMSE_ans = 1 - R2(y_hat, y);
end

function R2value = R2(yPred, y)
    R2value = 1 - sum((y - yPred).^2) / sum((y - mean(y)).^2);
end

function RMSEvalue = RMSE(yPred, y)
    RMSEvalue = sqrt(mse(yPred, y));
end
