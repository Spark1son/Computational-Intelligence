clc; clear; close all;
warning('off','all');
rng(42);

fprintf(">>> script start\n");

%% --- Load dataset ---
dataTbl = readtable('epileptic_seizure_data.csv');
numMask = varfun(@isnumeric,dataTbl,'OutputFormat','uniform');
numTbl = dataTbl(:,numMask);
features = numTbl{:,1:end-1};
labelsRaw = numTbl{:,end};

fprintf(">>> loaded: %d samples × %d features\n", size(features,1), size(features,2));

%% --- Split: 60% train, 20% validation, 20% test ---
yCat = categorical(labelsRaw);
c = cvpartition(yCat,'Holdout',0.40); % 60% train, 40% rest
trIdx = training(c); restIdx = test(c);

Xtr = features(trIdx,:); ytrCat = yCat(trIdx);
Xrest = features(restIdx,:); yrestCat = yCat(restIdx);

c2 = cvpartition(yrestCat,'Holdout',0.50); % 50% val, 50% test of remaining 40%
valIdx = training(c2); chkIdx = test(c2);

Xval = Xrest(valIdx,:); yvalCat = yrestCat(valIdx);
Xchk = Xrest(chkIdx,:); ychkCat = yrestCat(chkIdx);

names = categories(yCat);
map = containers.Map(names,1:numel(names));
toNum = @(yc) cellfun(@(c) map(c), cellstr(yc));
ytr = toNum(ytrCat); yval = toNum(yvalCat); ychk = toNum(ychkCat);

fprintf(">>> split sizes: Train=%d | Val=%d | Test=%d\n", size(Xtr,1), size(Xval,1), size(Xchk,1));

%% --- Normalize ---
Xmin = min(Xtr,[],1); Xmax = max(Xtr,[],1);
normalize = @(A) (A - Xmin) ./ (Xmax - Xmin + eps);
Xtr_n = normalize(Xtr); Xval_n = normalize(Xval); Xchk_n = normalize(Xchk);
Dtrn = [Xtr_n ytr]; Dval = [Xval_n yval]; Dchk = [Xchk_n ychk];

%% --- Grid search parameters ---
featOptions = [5,10,15,20,25];
raOptions = [0.5,0.7,0.8];
nF = numel(featOptions); nR = numel(raOptions);
meanErrs = zeros(nF,nR); rulesCount = zeros(nF,nR);

Xtr_full = Dtrn(:,1:end-1); ytr_full = Dtrn(:,end);

%% --- Grid search with 5-fold CV ---
cv5 = cvpartition(categorical(ytr_full),'KFold',5);
fprintf(">>> grid: %d feature choices × %d ra choices × %d folds\n", nF, nR, cv5.NumTestSets);

for fi=1:nF
    kf = featOptions(fi);
    fprintf(">> selecting %d features (ReliefF)...\n", kf);
    idxF = relieff(Xtr_full,ytr_full,kf);
    Xsel = Xtr_full(:,idxF);
    for ri=1:nR
        ra = raOptions(ri);
        fprintf(">> grid point: feats=%d, ra=%.2f\n", kf, ra);
        foldErrs = zeros(cv5.NumTestSets,1);
        for f=1:cv5.NumTestSets
            trFoldIdx = training(cv5,f); valFoldIdx = test(cv5,f);

            % 80%-20% split within training fold
            Xtr_fold = Xsel(trFoldIdx,:); ytr_fold = ytr_full(trFoldIdx);
            cSplit = cvpartition(ytr_fold,'Holdout',0.20);
            Xtr_f = Xtr_fold(training(cSplit),:); ytr_f = ytr_fold(training(cSplit));
            Xval_f = Xtr_fold(test(cSplit),:); yval_f = ytr_fold(test(cSplit));

            % Build FIS with Subtractive Clustering per class
            initF = assembleFIS(Xtr_f,ytr_f,ra,false,10);

            % ANFIS options
            dataTrain = [Xtr_f ytr_f]; dataVal = [Xval_f yval_f];
            opt = anfisOptions('InitialFIS',initF,'EpochNumber',20,'ValidationData',dataVal,...
                'DisplayANFISInformation',0,'DisplayErrorValues',0,'DisplayFinalResults',0);
            [~,~,~,~,valErr] = anfis(dataTrain,opt);
            foldErrs(f) = valErr(end);
            fprintf("   fold %d done — valErr=%.4f\n", f, foldErrs(f));
        end
        meanErrs(fi,ri) = mean(foldErrs);

        % Number of rules
        initFfull = assembleFIS(Xsel,ytr_full,ra,false,10);
        rulesCount(fi,ri) = numel(initFfull.rule);

        fprintf(">> feats=%d ra=%.2f -> meanValErr=%.4f #rules=%d\n", kf,ra,meanErrs(fi,ri),rulesCount(fi,ri));
    end
end

%% --- Plot grid results ---
figure; imagesc(raOptions,featOptions,meanErrs); set(gca,'YDir','normal'); colorbar;
xlabel('ra'); ylabel('#features'); title('Mean Val Error (5-fold)');

figure; scatter(rulesCount(:), meanErrs(:),70,'filled'); grid on;
xlabel('#Rules'); ylabel('Mean Val Error'); title('Error vs #Rules');

%% --- Select best hyperparameters ---
[minErr,linIdx] = min(meanErrs(:));
[fi,ri] = ind2sub(size(meanErrs),linIdx);
bestK = featOptions(fi); bestRa = raOptions(ri);
fprintf(">>> best: features=%d, ra=%.2f (meanErr=%.4f)\n",bestK,bestRa,minErr);

idxBest = relieff(Dtrn(:,1:end-1), Dtrn(:,end), bestK);
Xtr_b = Dtrn(:,1:end-1); Xtr_b = Xtr_b(:, idxBest);
Xva_b = Dval(:,1:end-1); Xva_b = Xva_b(:, idxBest); yva_b = Dval(:,end);
Xte_b = Dchk(:,1:end-1); Xte_b = Xte_b(:, idxBest); yte_b = Dchk(:,end);

%% --- Final TSK model ---
initFinal = assembleFIS(Xtr_b, Dtrn(:,end), bestRa,false,10);
for o=1:length(initFinal.output.mf)
    initFinal.output.mf(o).type = 'constant';
end

optFinal = anfisOptions('InitialFIS',initFinal,'EpochNumber',100,'ValidationData',[Xva_b yva_b],...
    'DisplayANFISInformation',0,'DisplayErrorValues',0,'DisplayFinalResults',0);

[finalFIS, trErr, ~, ~, valErr] = anfis([Xtr_b Dtrn(:,end)], optFinal);

%% --- Learning curves ---
figure; plot(trErr,'LineWidth',1.4); hold on; plot(valErr,'LineWidth',1.4); grid on;
xlabel('Epoch'); ylabel('RMSE'); legend('Train','Val'); title('Learning Curves (Final)');

%% --- Predictions ---
clipfun = @(z) max(1, min(numel(names), round(z)));
yva_hat = arrayfun(clipfun, evalfis(finalFIS, Xva_b));
yte_hat = arrayfun(clipfun, evalfis(finalFIS, Xte_b));

figure; plot(Dval(:,end),'o'); hold on; plot(yva_hat,'.'); grid on; title('Val: true vs pred'); xlabel('sample'); ylabel('class');
figure; plot(Dchk(:,end),'o'); hold on; plot(yte_hat,'.'); grid on; title('Test: true vs pred'); xlabel('sample'); ylabel('class');

%% --- Confusion matrices & metrics ---
K = numel(names);
confVal = confusionmat(Dval(:,end), yva_hat, 'Order', 1:K);
confTe  = confusionmat(Dchk(:,end), yte_hat, 'Order', 1:K);

figure; confusionchart(confVal, names); title('Validation Confusion');
figure; confusionchart(confTe,  names); title('Test Confusion');

mVal = computeMetrics(confVal);
mTe = computeMetrics(confTe);
fprintf("\n>>> Validation: OA=%.3f Kappa=%.3f\n", mVal.OA, mVal.Kappa);
fprintf(">>> Test:       OA=%.3f Kappa=%.3f\n", mTe.OA, mTe.Kappa);
for c=1:K
    fprintf("   Class %s: PA=%.3f UA=%.3f\n", names{c}, mTe.PA(c), mTe.UA(c));
end

%% --- Number of rules comparisons ---
numRules_SC = numel(finalFIS.rule);
grid_rules_2 = 2^bestK;
grid_rules_3 = 3^bestK;
fprintf("\n#Rules SC: %d | Grid(2^f): %g | Grid(3^f): %g\n", numRules_SC, grid_rules_2, grid_rules_3);

%% --- Plot some fuzzy sets ---
numShow = min(3, size(Xtr_b,2));
for i=1:numShow
    figure;
    subplot(2,1,1); [x0,mf0] = plotmf(initFinal, 'input', i); plot(x0,mf0); title(['Initial MFs - input ' num2str(i)]);
    subplot(2,1,2); [x1,mf1] = plotmf(finalFIS, 'input', i); plot(x1,mf1); title(['Final MFs - input ' num2str(i)]);
end

%% --- Functions ---
function [centers,sigmas] = localSubclust(X,ra)
    if isempty(X), centers = []; sigmas = []; return; end
    n = size(X,1); d = size(X,2);
    alpha = 4/ra^2;
    P = zeros(n,1);
    for i=1:n
        dif2 = sum((X - X(i,:)).^2,2);
        P(i) = sum(exp(-alpha*dif2));
    end
    centers = [];
    Pmax = max(P); Pth = 0.5*Pmax;
    while Pmax > Pth
        [~,idx] = max(P);
        c = X(idx,:);
        centers = [centers; c];
        beta = 4/(1.5*ra)^2;
        for i=1:n
            dif2 = sum((X(i,:) - c).^2);
            P(i) = P(i) - P(idx)*exp(-beta*dif2);
        end
        Pmax = max(P);
    end
    sigmas = repmat(ra/sqrt(2),1,d);
end

function fisOut = assembleFIS(X,y,ra,capFlag,maxC)
    classesLocal = unique(y);
    fisOut = newfis('CD_SC','sugeno');
    for ii=1:size(X,2)
        fisOut = addvar(fisOut,'input',sprintf('in%d',ii),[0 1]);
    end
    fisOut = addvar(fisOut,'output','out',[0 1]);
    ruleList = [];
    rcount = 0;
    for c = classesLocal'
        Xc = X(y==c,:);
        [centers,sigmas] = localSubclust(Xc,ra);
        if capFlag && size(centers,1) > maxC
            centers = centers(1:maxC,:);
        end
        for j=1:size(centers,1)
            rcount = rcount + 1;
            for ii=1:size(X,2)
                fisOut = addmf(fisOut,'input',ii,sprintf('c%d_%d_in%d',c,j,ii),'gaussmf',[sigmas(ii) centers(j,ii)]);
            end
            fisOut = addmf(fisOut,'output',1,sprintf('out_c%d_%d',c,j),'constant',c);
            ruleList = [ruleList; repmat(rcount,1,size(X,2)) rcount 1 1];
        end
    end
    fisOut = addrule(fisOut,ruleList);
end

function m = computeMetrics(C)
    N = sum(C(:)); K = size(C,1);
    corr = trace(C);
    m.OA = corr / N;
    colS = sum(C,1); rowS = sum(C,2);
    m.PA = zeros(K,1); m.UA = zeros(K,1);
    for i=1:K
        if rowS(i)>0, m.PA(i) = C(i,i)/rowS(i); else m.PA(i)=NaN; end
        if colS(i)>0, m.UA(i) = C(i,i)/colS(i); else m.UA(i)=NaN; end
    end
    expected = (rowS * colS) / N;
    m.Kappa = (corr*N - sum(expected)) / (N^2 - sum(expected));
end
