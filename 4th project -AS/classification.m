function classification(trnData, chkData, tstData)
% TSK_classify: Εκτυπώνει τη συχνότητα εμφάνισης κάθε κλάσης σε κάθε υποσύνολο δεδομένων
%
% Inputs:
%   trnData - Training set
%   chkData - Validation set
%   tstData - Test set

    %% Training set
    trn_id = trnData(:, end);
    trn_id1 = sum(trn_id == 1);
    trn_id2 = sum(trn_id == 2);
    total_trn = numel(trn_id);
    fprintf('Percentage of training data in class 1: %.2f%%\n', (trn_id1 / total_trn) * 100); 
    fprintf('Percentage of training data in class 2: %.2f%%\n', (trn_id2 / total_trn) * 100);

    %% Validation set
    chk_id = chkData(:, end);
    chk_id1 = sum(chk_id == 1);
    chk_id2 = sum(chk_id == 2);
    total_chk = numel(chk_id);
    fprintf('Percentage of validation data in class 1: %.2f%%\n', (chk_id1 / total_chk) * 100);
    fprintf('Percentage of validation data in class 2: %.2f%%\n', (chk_id2 / total_chk) * 100);

    %% Test set
    tst_id = tstData(:, end);
    tst_id1 = sum(tst_id == 1);
    tst_id2 = sum(tst_id == 2);
    total_tst = numel(tst_id);
    fprintf('Percentage of test data in class 1: %.2f%%\n', (tst_id1 / total_tst) * 100);
    fprintf('Percentage of test data in class 2: %.2f%%\n', (tst_id2 / total_tst) * 100);
end
