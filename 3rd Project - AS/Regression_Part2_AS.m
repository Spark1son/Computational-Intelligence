%% Assignment 3 - Part 2 
clear; clc; close all;
rng(0);  

%% Load data
dataFile = 'superconduct.csv';
if ~isfile(dataFile)
    error('File "%s" not found.', dataFile);
end
dataset = importdata(dataFile);

% Split 60/20/20 & scale via split_scale 
[trainData, validationData, testData] = split_scale(dataset, 1);
trainY = trainData(:, end);
valY   = validationData(:, end);
testY  = testData(:, end);

%% Feature selection (ReliefF) 
numNN = 10;
[featIdx, ~] = relieff(trainData(:,1:end-1), trainY, numNN, 'method','regression');

%% Grid (Nfeat × ra) & 5-fold CV
numFeaturesGrid   = [5 10 15 20 25];
clusterRadiusGrid = [0.3 0.4 0.5 0.6];
folds     = 5;
cvEpochs  = 30;  

nF = numel(numFeaturesGrid);
nR = numel(clusterRadiusGrid);

MSE_grid   = nan(nF, nR);
RMSE_grid  = nan(nF, nR);
NMSE_grid  = nan(nF, nR);
NDEI_grid  = nan(nF, nR);
R2_grid    = nan(nF, nR);
rules_grid = nan(nF, nR);

for iF = 1:nF
    nf  = numFeaturesGrid(iF);
    sel = featIdx(1:nf);

    % Subset train/val/test with top-N features
    trainSub = [trainData(:, sel) trainY];

    for iR = 1:nR
        ra = clusterRadiusGrid(iR);

        % 5-fold CV on trainSub
        cv = cvpartition(size(trainSub,1), 'KFold', folds);
        cvMSE = zeros(folds,1);
        cvRMSE= zeros(folds,1);
        cvR2  = zeros(folds,1);
        cvNMSE= zeros(folds,1);
        cvNDEI= zeros(folds,1);
        cvRules = zeros(folds,1);

        for k = 1:folds
            trIdx = training(cv,k);
            vaIdx = test(cv,k);

            Dtr = trainSub(trIdx, :);
            Dva = trainSub(vaIdx, :);

            % Initial FIS via Subtractive Clustering
            gfOpt = genfisOptions('SubtractiveClustering','ClusterInfluenceRange', ra);
            fis0  = genfis(Dtr(:,1:end-1), Dtr(:,end), gfOpt);

            % ANFIS options 
            anOpt = anfisOptions('InitialFIS', fis0, ...
                                 'EpochNumber', cvEpochs, ...
                                 'DisplayANFISInformation', 0, ...
                                 'DisplayErrorValues', 0, ...
                                 'DisplayStepSize', 0);
            anOpt.ValidationData = Dva;

            [~, ~, ~, chkFIS, ~] = anfis(Dtr, anOpt);

            % Evaluate on validation fold 
            yhat = evalfis(chkFIS, Dva(:,1:end-1));

            % Metrics per fold
            [mse_k, rmse_k, nmse_k, ndei_k, r2_k] = compute_metrics(yhat, Dva(:,end));
            cvMSE(k)   = mse_k;
            cvRMSE(k)  = rmse_k;
            cvNMSE(k)  = nmse_k;
            cvNDEI(k)  = ndei_k;
            cvR2(k)    = r2_k;
            cvRules(k) = numel(chkFIS.Rules);
        end

        % Mean across folds
        MSE_grid(iF,iR)   = mean(cvMSE);
        RMSE_grid(iF,iR)  = mean(cvRMSE);
        NMSE_grid(iF,iR)  = mean(cvNMSE);
        NDEI_grid(iF,iR)  = mean(cvNDEI);
        R2_grid(iF,iR)    = mean(cvR2);
        rules_grid(iF,iR) = mean(cvRules);

        fprintf('[CV] nf=%d, ra=%.2f | RMSE=%.4f, rules=%.1f\n', ...
                 nf, ra, RMSE_grid(iF,iR), rules_grid(iF,iR));
    end
end

%% Best hyperparams (min RMSE over grid)
[bestRMSE, bestIdx] = min(RMSE_grid(:));
[bestIF, bestIR] = ind2sub(size(RMSE_grid), bestIdx);
bestNF = numFeaturesGrid(bestIF);
bestRA = clusterRadiusGrid(bestIR);

fprintf('\n=== Best hyperparams (CV) ===\n');
fprintf('Features: %d | ClusterInfluenceRange: %.2f | mean RMSE: %.4f\n', bestNF, bestRA, bestRMSE);

%% Final retrain with best params 
selBest  = featIdx(1:bestNF);
trainBest= [trainData(:, selBest) trainY];
valBest  = [validationData(:, selBest) valY];
testBest = [testData(:, selBest) testY];

gfOptFinal = genfisOptions('SubtractiveClustering','ClusterInfluenceRange', bestRA);
fis0_final = genfis(trainBest(:,1:end-1), trainBest(:,end), gfOptFinal);   

anOptFinal = anfisOptions('InitialFIS', fis0_final, ...
                          'EpochNumber', 100, ...  
                          'DisplayANFISInformation', 0, ...
                          'DisplayErrorValues', 0, ...
                          'DisplayStepSize', 0);
anOptFinal.ValidationData = valBest;

[~, trErr, ~, bestFIS, vaErr] = anfis(trainBest, anOptFinal);

% Test evaluation 
yTest = evalfis(bestFIS, testBest(:,1:end-1));
[finalMSE, finalRMSE, finalNMSE, finalNDEI, finalR2] = compute_metrics(yTest, testBest(:,end));

fprintf('\n=== Final Test Metrics ===\n');
fprintf('RMSE=%.4f | MSE=%.4f | R2=%.4f | NMSE=%.4f | NDEI=%.4f\n', ...
        finalRMSE, finalMSE, finalR2, finalNMSE, finalNDEI);

% Table of final metrics 
Tfinal = table(finalRMSE, finalMSE, finalNMSE, finalNDEI, finalR2, ...
               'VariableNames', {'RMSE','MSE','NMSE','NDEI','R2'});
disp(Tfinal);

%% Plots 

% (A) RMSE vs Number of Rules 
figure; grid on; box on;
scatter(rules_grid(:), RMSE_grid(:), 36, 'filled');
[rmseMin, idxMin] = min(RMSE_grid(:));
[minIF, minIR] = ind2sub(size(RMSE_grid), idxMin);
xline(rules_grid(minIF,minIR), '--', sprintf('rules=%.1f', rules_grid(minIF,minIR)));
yline(rmseMin, '--', sprintf('min RMSE=%.4f', rmseMin));
xlabel('Mean #Rules (per CV fold)'); ylabel('Mean RMSE (CV)');
title('RMSE vs Number of Rules (Grid Search)');

% (B) Surface: RMSE as f(Nfeatures, ra)
[F, R] = meshgrid(numFeaturesGrid, clusterRadiusGrid);
figure; surf(F, R, RMSE_grid'); grid on; box on;
xlabel('Number of Features'); ylabel('Cluster Influence Range (ra)'); zlabel('Mean RMSE (CV)');
title('Grid Search Surface: RMSE vs (Features, ra)');

% (C) 2D curve: RMSE vs #features (min over ra)
RMSE_vs_feat = min(RMSE_grid, [], 2);   % for each #features, best ra
figure; plot(numFeaturesGrid, RMSE_vs_feat, '-o', 'LineWidth',1.2); grid on; box on;
xlabel('Num features'); ylabel('Mean RMSE (CV)');
title('RMSE vs #features (best ra)');

% (D) 2D curve: RMSE vs ra (min over #features)
RMSE_vs_ra = min(RMSE_grid, [], 1);     % for each ra, best #features
figure; plot(clusterRadiusGrid, RMSE_vs_ra, '-o', 'LineWidth',1.2); grid on; box on;
xlabel('Cluster Influence Range (ra)'); ylabel('Mean RMSE (CV)');
title('RMSE vs ra (best #features)');

% (E) Predicted vs True (Test set)
figure; grid on; box on; hold on;
plot(testBest(:,end), yTest, '.');
mi = min([testBest(:,end); yTest]); ma = max([testBest(:,end); yTest]);
plot([mi ma],[mi ma],'k--','LineWidth',1);
xlabel('True'); ylabel('Predicted');
title(sprintf('Predicted vs True (Test) — nf=%d, ra=%.2f', bestNF, bestRA));

% (F) Learning curves (train/validation) for final model
figure; grid on; box on;
plot(trErr, 'LineWidth',1); hold on;
plot(vaErr, 'LineWidth',1);
xlabel('Epoch'); ylabel('Error (RMSE proxy)');
legend('Training Error','Validation Error');
title('Learning Curves — Final Model');

% (G) Initial vs Final MFs 
for inIdx = 1:min(2, size(trainBest,2)-1)
    figure; plotmf(fis0_final, 'input', inIdx); title(sprintf('Initial MFs — Input %d', inIdx));
    figure; plotmf(bestFIS,    'input', inIdx); title(sprintf('Final MFs — Input %d',   inIdx));
end

%% Rule-count comparison: Subtractive vs Grid Partitioning (for the chosen #features)
sc_rules_mean = rules_grid(bestIF, bestIR);     
grid_rules_2  = 2.^bestNF;                      
grid_rules_3  = 3.^bestNF;                      
fprintf('\nRules comparison (best nf=%d): SC≈%.1f | Grid(2MF)=%d | Grid(3MF)=%d\n', ...
        bestNF, sc_rules_mean, grid_rules_2, grid_rules_3);

%% Local Functions
function [mse_v, rmse_v, nmse_v, ndei_v, r2_v] = compute_metrics(yhat, y)
    e = y - yhat;
    mse_v  = mean(e.^2);
    rmse_v = sqrt(mse_v);
    r2_v   = 1 - sum((y - yhat).^2) / sum((y - mean(y)).^2);
    nmse_v = 1 - r2_v;
    ndei_v = sqrt(nmse_v);
end
