clear;
clc;
rng(42);  % For reproducibility

%% Load and sort dataset
dataset = load('haberman.data');
dataset_sorted = sortrows(dataset, size(dataset,2));

%% Split into training, validation, and testing subsets
normalizeFlag = 1;
[trainSet,valSet,testSet] = split_scale(dataset_sorted, normalizeFlag);

%% ---------------------------------------------------------------
%% PART 1: CLASS-INDEPENDENT SMALL VS LARGE RADIUS
%% ---------------------------------------------------------------

% Define clustering options for two models
scOpts(1) = genfisOptions('SubtractiveClustering', ...
                          'ClusterInfluenceRange', 0.2);  % Fine granularity
scOpts(2) = genfisOptions('SubtractiveClustering', ...
                          'ClusterInfluenceRange', 0.8);  % Coarse granularity

for m = 1:2
    % Generate initial fuzzy system from data
    initFIS = genfis(trainSet(:,1:end-1), trainSet(:,end), scOpts(m));

    % --- Convert linear outputs to singleton (constant) type ---
    for out_idx = 1:length(initFIS.output.mf)
        initFIS.output.mf(out_idx).type = 'constant';
    end
    
    % Train the ANFIS model
    [trainedFIS, trainErr, ~, validFIS, valErr] = ...
        anfis(trainSet, initFIS, [100 0 0.01 0.9 1.1], [], valSet);
    
    % Evaluate on test data
    predictedLabels = round(evalfis(testSet(:,1:end-1), validFIS));
    
    %% Plot learned membership functions
    figure;
    sgtitle(sprintf('Learned MFs after Training - TSK Model %d (Class-Independent, radius=%.2f)', m, scOpts(m).ClusterInfluenceRange));
    for inp = 1:3
        [xGrid, mfVals] = plotmf(trainedFIS,'input',inp);
        subplot(3,3,inp);
        plot(xGrid,mfVals);
        xlabel(sprintf('Input %d Memberships', inp));
    end
    
    %% Plot learning curves
    figure;
    plot([trainErr valErr],'LineWidth',2); grid on;
    xlabel('Epochs');
    ylabel('Error Value');
    legend('Training','Validation');
    title(sprintf('Learning Curve - Model %d (Class-Independent, radius=%.2f)', m, scOpts(m).ClusterInfluenceRange));
    
    %% Compute confusion matrix
    classLabels = unique(dataset(:, end));
    confMat = zeros(length(classLabels));
    
    for idx = 1:size(testSet,1)
        row = find(classLabels == predictedLabels(idx));
        col = find(classLabels == testSet(idx, end));
        confMat(row, col) = confMat(row, col) + 1;
    end
    
    % Overall Accuracy
    OA(m) = trace(confMat)/size(testSet,1);
    
    % Producer’s and User’s Accuracies
    colSum = sum(confMat,1);
    for c = 1:length(colSum)
        prodAcc(c) = confMat(c,c)/colSum(c);
    end
    rowSum = sum(confMat,2);
    for r = 1:length(rowSum)
        userAcc(r) = confMat(r,r)/rowSum(r);
    end
    
    % Kappa Coefficient
    expectedAgreement = sum(rowSum.*colSum') / (size(testSet,1)^2);
    kappa(m) = (OA(m) - expectedAgreement) / (1 - expectedAgreement);
    
    %% Display results
    fprintf('\n===================================================\n');
    fprintf('CLASS-INDEPENDENT RESULTS (Model %d, radius=%.2f)\n', m, scOpts(m).ClusterInfluenceRange);
    fprintf('\nConfusion Matrix:\n');
    disp(confMat);
    fprintf('Overall Accuracy (OA): %.3f\n', OA(m));
    fprintf('Producer Accuracy (PA): '); fprintf('%.3f ', prodAcc); fprintf('\n');
    fprintf('User Accuracy (UA): '); fprintf('%.3f ', userAcc); fprintf('\n');
    fprintf('Kappa Coefficient: %.3f\n', kappa(m));
    fprintf('===================================================\n');
end

%% ---------------------------------------------------------------
%% PART 2: CLASS-DEPENDENT SMALL VS LARGE RADIUS
%% ---------------------------------------------------------------

radiusVals = [0.2 0.8];

for l = 1:2
    % Subtractive clustering for each class separately
    [c1, sig1] = subclust(trainSet(trainSet(:,end) == 1,:), radiusVals(l));
    [c2, sig2] = subclust(trainSet(trainSet(:,end) == 2,:), radiusVals(l));
    
    % Number of fuzzy rules
    numRules = size(c1,1) + size(c2,1);
    
    % Create Sugeno-type FIS
    fis_cd = newfis('TSK_ClassDependent','sugeno');
    
    % Define inputs and output
    input_names = {'in1','in2','in3'};
    for i = 1:(size(trainSet,2)-1)
        fis_cd = addvar(fis_cd,'input',input_names{i},[0 1]);
    end
    fis_cd = addvar(fis_cd,'output','out1',[1 2]);
    
    % Add Gaussian MFs per input for each class
    for i = 1:(size(trainSet,2)-1)
        for j = 1:size(c1,1)
            name = sprintf('A1_%d', j);
            fis_cd = addmf(fis_cd,'input',i,name,'gaussmf',[sig1(i) c1(j,i)]);
        end
        for j = 1:size(c2,1)
            name = sprintf('A2_%d', j);
            fis_cd = addmf(fis_cd,'input',i,name,'gaussmf',[sig2(i) c2(j,i)]);
        end
    end
    
    % Output MFs (constants)
    params = [ones(1,size(c1,1)) 2*ones(1,size(c2,1))];
    for i = 1:numRules
        outName = sprintf('out%d', i);
        fis_cd = addmf(fis_cd,'output',1,outName,'constant',params(i));
    end
    
    % Rule base creation
    ruleList = zeros(numRules,size(trainSet,2));
    for i = 1:numRules
        ruleList(i,:) = i;
    end
    ruleList = [ruleList ones(numRules,2)];
    fis_cd = addrule(fis_cd,ruleList);
    
    % --- Ensure singleton outputs ---
    for out_idx = 1:length(fis_cd.output.mf)
        fis_cd.output.mf(out_idx).type = 'constant';
    end

    %% Train using ANFIS
    [trnFIS_cd,trnErr_cd,~,valFIS_cd,valErr_cd] = ...
        anfis(trainSet,fis_cd,[100 0 0.01 0.9 1.1],[],valSet);
    
    %% Evaluate on test set
    pred_cd = round(evalfis(testSet(:,1:end-1), valFIS_cd));
    
    %% Plot learned membership functions (Class-Dependent)
    figure;
    sgtitle(sprintf('Learned MFs after Training - TSK Model %d (Class-Dependent, radius=%.2f)', l, radiusVals(l)));
    for inp = 1:3
        [xGrid, mfVals] = plotmf(trnFIS_cd,'input',inp);
        subplot(3,3,inp);
        plot(xGrid,mfVals);
        xlabel(sprintf('Input %d Memberships', inp));
    end
    
    %% Plot learning curves (Class-Dependent)
    figure;
    plot([trnErr_cd valErr_cd],'LineWidth',2); grid on;
    xlabel('Epochs');
    ylabel('Error Value');
    legend('Training','Validation');
    title(sprintf('Learning Curve - Model %d (Class-Dependent, radius=%.2f)', l, radiusVals(l)));
    
    %% Confusion Matrix
    cls = unique(dataset(:, end));
    confMat_cd = zeros(length(cls));
    
    for j = 1:size(testSet,1)
        x = find(cls == pred_cd(j));
        y = find(cls == testSet(j,end));
        confMat_cd(x,y) = confMat_cd(x,y) + 1;
    end
    
    % Accuracy metrics
    OA_cd(l) = trace(confMat_cd) / size(testSet,1);
    colSum = sum(confMat_cd,1);
    for c = 1:length(colSum)
        PA_cd(c) = confMat_cd(c,c) / colSum(c);
    end
    rowSum = sum(confMat_cd,2);
    for r = 1:length(rowSum)
        UA_cd(r) = confMat_cd(r,r) / rowSum(r);
    end
    expected = sum(rowSum .* colSum') / (size(testSet,1)^2);
    kappa_cd(l) = (OA_cd(l) - expected) / (1 - expected);
    
    %% Display Class-Dependent Results
    fprintf('\n---------------------------------------------------\n');
    fprintf('CLASS-DEPENDENT RESULTS (Model %d, radius=%.2f)\n', l, radiusVals(l));
    fprintf('\nConfusion Matrix:\n');
    disp(confMat_cd);
    fprintf('Overall Accuracy (OA): %.3f\n', OA_cd(l));
    fprintf('Producer Accuracy (PA): '); fprintf('%.3f ', PA_cd); fprintf('\n');
    fprintf('User Accuracy (UA): '); fprintf('%.3f ', UA_cd); fprintf('\n');
    fprintf('Kappa Coefficient: %.3f\n', kappa_cd(l));
    fprintf('---------------------------------------------------\n');
end

%% ---------------------------------------------------------------
%% PART 3: SUMMARY COMPARISON TABLE
%% ---------------------------------------------------------------

modelNames = ["CI_0.2"; "CI_0.8"; "CD_0.2"; "CD_0.8"];
overallAcc = [OA(1); OA(2); OA_cd(1); OA_cd(2)];
kappaVals  = [kappa(1); kappa(2); kappa_cd(1); kappa_cd(2)];

resultsTable = table(modelNames, overallAcc, kappaVals, ...
    'VariableNames', {'Model','OverallAccuracy','Kappa'});

disp(' ');
disp('================ COMPARATIVE RESULTS ================');
disp(resultsTable);
disp('=====================================================');