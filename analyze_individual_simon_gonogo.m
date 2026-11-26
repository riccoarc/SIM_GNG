function report = analyze_individual_simon_gonogo(sub_id)
% ANALYZE_INDIVIDUAL_SIMON_GONOGO
% Single-subject analysis for the Simon + Go/NoGo task.

if nargin < 1
    sub_id = 1;
end

% Load column definitions
if exist('infos_columns-v2.m', 'file')
    run('infos_columns-v2.m');
elseif exist('infos_columns.m', 'file')
    run('infos_columns.m');
else
    error('Could not find infos_columns.m or infos_columns-v2.m in current folder.');
end

% Locate participant data file
data_path = fullfile(pwd, 'Data', sprintf('GoNogo_Simon_Sub%d.mat', sub_id));
if ~exist(data_path, 'file')
    data_path = fullfile(pwd, 'Data', sprintf('GoNogo_Simon_Practice_Sub%d.mat', sub_id));
    if ~exist(data_path, 'file')
        error('Data file for Subject %d not found in Data/ folder.', sub_id);
    end
    fprintf('Analyzing PRACTICE session for Subject %d\n', sub_id);
else
    fprintf('Analyzing MAIN EXPERIMENT session for Subject %d\n', sub_id);
end

data = load(data_path);
Infos = data.Infos;

% Conditions & Masks
go_trials   = (Infos(:, goNogo) == 1);
nogo_trials = (Infos(:, goNogo) == 0);

go_correct = go_trials & (Infos(:, go_outcome) == 1);
go_slow    = go_trials & (Infos(:, slow_resp) == 1);
go_wrong   = go_trials & (Infos(:, go_outcome) == 0) & (Infos(:, slow_resp) == 0);

total_go     = sum(go_trials);
n_go_correct = sum(go_correct);
n_go_wrong   = sum(go_wrong);
n_go_slow    = sum(go_slow);

go_acc       = (n_go_correct / total_go) * 100;
mean_go_rt   = mean(Infos(go_correct, rtval), 'omitnan') * 1000;
median_go_rt = median(Infos(go_correct, rtval), 'omitnan') * 1000;

% NoGo Metrics (False Alarms & Inhibitions out of total)
nogo_correct = nogo_trials & (Infos(:, nogo_outcome) == 1);
nogo_fa      = nogo_trials & (Infos(:, nogo_outcome) == 0);

total_nogo       = sum(nogo_trials);
n_nogo_correct   = sum(nogo_correct);
n_nogo_fa        = sum(nogo_fa);
nogo_acc         = (n_nogo_correct / total_nogo) * 100;
nogo_fa_rate     = (n_nogo_fa / total_nogo) * 100;

% Simon Effect (Congruent vs Incongruent counts & accuracy)
cong_mask   = go_trials & (Infos(:, congruency) == 1);
incong_mask = go_trials & (Infos(:, congruency) == 2);

total_cong   = sum(cong_mask);
total_incong = sum(incong_mask);

congruent_trials   = go_correct & (Infos(:, congruency) == 1);
incongruent_trials = go_correct & (Infos(:, congruency) == 2);

n_cong_correct   = sum(congruent_trials);
n_incong_correct = sum(incongruent_trials);

acc_cong   = (n_cong_correct / total_cong) * 100;
acc_incong = (n_incong_correct / total_incong) * 100;
simon_effect_acc = acc_cong - acc_incong;

mean_cong_rt   = mean(Infos(congruent_trials, rtval), 'omitnan') * 1000;
mean_incong_rt = mean(Infos(incongruent_trials, rtval), 'omitnan') * 1000;
simon_effect_rt = mean_incong_rt - mean_cong_rt;

% Late Response Breakdown
has_late_cols  = size(Infos, 2) >= 19;
n_slow         = sum(go_slow);
n_late_correct = 0;
n_late_wrong   = 0;
n_true_omiss   = 0;
mean_late_rt   = NaN;

if has_late_cols && n_slow > 0
    late_correct = go_slow & (Infos(:, late_outcome) == 1);
    late_wrong   = go_slow & (Infos(:, late_outcome) == 0);
    true_omiss   = go_slow & isnan(Infos(:, late_outcome));
    
    n_late_correct = sum(late_correct);
    n_late_wrong   = sum(late_wrong);
    n_true_omiss   = sum(true_omiss);
    mean_late_rt   = mean(Infos(late_correct, late_rtval), 'omitnan') * 1000;
end

% Output Destination Folder
subj_folder = fullfile(pwd, 'Data', sprintf('S%d', sub_id));
if ~exist(subj_folder, 'dir'), mkdir(subj_folder); end

% Export Individual CSV / Excel Sheet with Counts Out of Totals
report = table(sub_id, total_go, n_go_correct, go_acc, mean_go_rt, median_go_rt, ...
    n_cong_correct, total_cong, acc_cong, mean_cong_rt, ...
    n_incong_correct, total_incong, acc_incong, mean_incong_rt, ...
    simon_effect_rt, simon_effect_acc, ...
    n_nogo_fa, n_nogo_correct, total_nogo, nogo_fa_rate, nogo_acc, ...
    n_slow, n_late_correct, n_late_wrong, n_true_omiss, mean_late_rt, ...
    'VariableNames', {'SubjectID', 'TotalGo', 'GoCorrect_Count', 'GoAccuracy_pct', 'MeanGoRT_ms', 'MedianGoRT_ms', ...
    'Congruent_Correct', 'Congruent_Total', 'CongruentAcc_pct', 'CongruentRT_ms', ...
    'Incongruent_Correct', 'Incongruent_Total', 'IncongruentAcc_pct', 'IncongruentRT_ms', ...
    'SimonEffect_RT_ms', 'SimonEffect_Acc_pct', ...
    'NoGo_FalseAlarms', 'NoGo_CorrectInhibit', 'TotalNoGo', 'NoGo_FalseAlarm_pct', 'NoGoAccuracy_pct', ...
    'Timeouts_Total', 'Timeouts_LateCorrect', 'Timeouts_LateWrong', 'Timeouts_TrueOmission', 'MeanLateRT_ms'});

csv_file = fullfile(subj_folder, sprintf('Subject_%d_performance_summary.csv', sub_id));
writetable(report, csv_file);

% Create and Save 4-Panel Diagnostic Figure
fig = figure('Visible', 'off', 'Color', [1 1 1], 'Position', [100 100 900 650]);

% Subplot 1: Simon Reaction Time
subplot(2, 2, 1);
bar(1:2, [mean_cong_rt, mean_incong_rt], 0.5, 'FaceColor', [0.2 0.5 0.8]);
set(gca, 'XTick', 1:2, 'XTickLabel', {'Congruent', 'Incongruent'}, 'FontSize', 11);
ylabel('Reaction Time (ms)', 'FontWeight', 'bold');
title(sprintf('Simon RT (\\Delta = %+.1f ms)', simon_effect_rt), 'FontWeight', 'bold');
grid on;

% Subplot 2: Simon Accuracy with Exact Counts
subplot(2, 2, 2);
bar(1:2, [acc_cong, acc_incong], 0.5, 'FaceColor', [0.3 0.7 0.4]);
set(gca, 'XTick', 1:2, 'XTickLabel', {sprintf('Congruent\n(%d/%d)', n_cong_correct, total_cong), ...
                                      sprintf('Incongruent\n(%d/%d)', n_incong_correct, total_incong)}, 'FontSize', 10);
ylabel('Accuracy (%)', 'FontWeight', 'bold');
title(sprintf('Simon Accuracy (\\Delta = %+.1f%%)', simon_effect_acc), 'FontWeight', 'bold');
ylim([0 105]); grid on;

% Subplot 3: NoGo Inhibition & False Alarms
subplot(2, 2, 3);
bar(1:2, [n_nogo_correct, n_nogo_fa], 0.5, 'FaceColor', [0.75 0.3 0.3]);
set(gca, 'XTick', 1:2, 'XTickLabel', {sprintf('Inhibitions\n(%d/%d)', n_nogo_correct, total_nogo), ...
                                      sprintf('False Alarms\n(%d/%d)', n_nogo_fa, total_nogo)}, 'FontSize', 10);
ylabel('Number of Trials', 'FontWeight', 'bold');
title(sprintf('NoGo Trials (FA: %.1f%%)', nogo_fa_rate), 'FontWeight', 'bold');
grid on;

% Subplot 4: Adaptive Staircase Progression
subplot(2, 2, 4);
plot(Infos(go_trials, rt_cutoff) * 1000, 'k-', 'LineWidth', 1.5); hold on;
plot(find(Infos(go_correct, goNogo) == 1), Infos(go_correct, rtval) * 1000, 'b.', 'MarkerSize', 6);
xlabel('Go Trial Number', 'FontWeight', 'bold');
ylabel('Time (ms)', 'FontWeight', 'bold');
title('Staircase Cutoff & Go RTs', 'FontWeight', 'bold');
legend({'Cutoff Deadline', 'Correct Go RT'}, 'Location', 'northeast', 'FontSize', 8);
grid on;

fig_file = fullfile(subj_folder, sprintf('Subject_%d_diagnostic_plot.jpg', sub_id));
print(fig, fig_file, '-djpeg', '-r150');
close(fig);

% Display Detailed Breakdown in Command Window
fprintf('\n=======================================================\n');
fprintf('        SIMON + GO/NOGO REPORT (Subject %d)\n', sub_id);
fprintf('=======================================================\n');
fprintf('  [Saved] Summary Sheet : %s\n', csv_file);
fprintf('  [Saved] Figure Plot   : %s\n\n', fig_file);

fprintf('GO TRIALS PERFORMANCE:\n');
fprintf('  Total Go Trials        : %d\n', total_go);
fprintf('  On-Time Correct Go     : %d / %d (%.1f%%)\n', n_go_correct, total_go, go_acc);
fprintf('  Choice Errors          : %d / %d (%.1f%%)\n', n_go_wrong, total_go, (n_go_wrong/total_go)*100);
fprintf('  Timeouts ("Too Slow!") : %d / %d (%.1f%%)\n', n_go_slow, total_go, (n_go_slow/total_go)*100);
fprintf('  Mean Go RT             : %.1f ms (Median: %.1f ms)\n\n', mean_go_rt, median_go_rt);

fprintf('SIMON ACCURACY & REACTION TIME:\n');
fprintf('  Congruent Correct Go   : %d / %d (%.1f%%) [Mean RT: %.1f ms]\n', ...
    n_cong_correct, total_cong, acc_cong, mean_cong_rt);
fprintf('  Incongruent Correct Go : %d / %d (%.1f%%) [Mean RT: %.1f ms]\n', ...
    n_incong_correct, total_incong, acc_incong, mean_incong_rt);
fprintf('  -> Simon Effect (ΔRT)  : %+.1f ms\n', simon_effect_rt);
fprintf('  -> Simon Effect (ΔAcc) : %+.1f%%\n\n', simon_effect_acc);

fprintf('RESPONSE INHIBITION (NoGo Trials):\n');
fprintf('  Total NoGo Trials      : %d\n', total_nogo);
fprintf('  Correct Inhibitions    : %d / %d (%.1f%%)\n', n_nogo_correct, total_nogo, nogo_acc);
fprintf('  False Alarms (Pressed) : %d / %d (%.1f%%)\n\n', n_nogo_fa, total_nogo, nogo_fa_rate);

if n_slow > 0
    fprintf('TIMEOUT BREAKDOWN (%d total timeouts):\n', n_slow);
    fprintf('  - Late Correct         : %d / %d (%.1f%%) [Mean RT: %.1f ms]\n', ...
        n_late_correct, n_slow, (n_late_correct/n_slow)*100, mean_late_rt);
    fprintf('  - Late Choice Error    : %d / %d (%.1f%%)\n', ...
        n_late_wrong, n_slow, (n_late_wrong/n_slow)*100);
    fprintf('  - True Omissions       : %d / %d (%.1f%%)\n', ...
        n_true_omiss, n_slow, (n_true_omiss/n_slow)*100);
end
fprintf('=======================================================\n\n');

end