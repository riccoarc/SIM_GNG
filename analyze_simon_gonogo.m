function analyze_simon_gonogo(sub_id)
% ANALYZE_SIMON_GONOGO
% Single-subject analysis for the Simon + Go/NoGo task.

if nargin < 1
    sub_id = 1;
end

% Check which column definition file exists
if exist('infos_columns-v2.m', 'filefunction report = analyze_individual_simon_gonogo(sub_id)
% ANALYZE_INDIVIDUAL_SIMON_GONOGO
% Single-subject analysis for the Simon + Go/NoGo task.
% Prints statistics, exports an individual CSV table, and saves a 4-panel figure.

if nargin < 1
    sub_id = 1;
end

% Load column mapping definitions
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
go_acc       = (sum(go_correct) / total_go) * 100;
mean_go_rt   = mean(Infos(go_correct, rtval), 'omitnan') * 1000;
median_go_rt = median(Infos(go_correct, rtval), 'omitnan') * 1000;

% NoGo Metrics
nogo_correct = nogo_trials & (Infos(:, nogo_outcome) == 1);
nogo_fa      = nogo_trials & (Infos(:, nogo_outcome) == 0);
total_nogo   = sum(nogo_trials);
nogo_acc     = (sum(nogo_correct) / total_nogo) * 100;
nogo_fa_rate = (sum(nogo_fa) / total_nogo) * 100;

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

% Simon Effect
cong_trials   = go_correct & (Infos(:, congruency) == 1);
incong_trials = go_correct & (Infos(:, congruency) == 2);

mean_cong_rt   = mean(Infos(cong_trials, rtval), 'omitnan') * 1000;
mean_incong_rt = mean(Infos(incongruent_trials, rtval), 'omitnan') * 1000;
simon_effect_rt = mean_incong_rt - mean_cong_rt;

acc_cong   = (sum(cong_trials) / sum(go_trials & (Infos(:, congruency) == 1))) * 100;
acc_incong = (sum(incong_trials) / sum(go_trials & (Infos(:, congruency) == 2))) * 100;
simon_effect_acc = acc_cong - acc_incong;

% Output Destination Folder
subj_folder = fullfile(pwd, 'Data', sprintf('S%d', sub_id));
if ~exist(subj_folder, 'dir'), mkdir(subj_folder); end

% --- 1. Export Individual CSV / Excel Sheet ---
report = table(sub_id, total_go, go_acc, mean_go_rt, median_go_rt, ...
    mean_cong_rt, mean_incong_rt, simon_effect_rt, acc_cong, acc_incong, simon_effect_acc, ...
    total_nogo, nogo_acc, nogo_fa_rate, n_slow, n_late_correct, n_late_wrong, n_true_omiss, mean_late_rt, ...
    'VariableNames', {'SubjectID', 'TotalGo', 'GoAccuracy_pct', 'MeanGoRT_ms', 'MedianGoRT_ms', ...
    'CongruentRT_ms', 'IncongruentRT_ms', 'SimonEffect_RT_ms', 'CongruentAcc_pct', 'IncongruentAcc_pct', 'SimonEffect_Acc_pct', ...
    'TotalNoGo', 'NoGoAccuracy_pct', 'NoGo_FalseAlarm_pct', 'Timeouts_Total', 'Timeouts_LateCorrect', ...
    'Timeouts_LateWrong', 'Timeouts_TrueOmission', 'MeanLateRT_ms'});

csv_file = fullfile(subj_folder, sprintf('Subject_%d_performance_summary.csv', sub_id));
writetable(report, csv_file);

% --- 2. Create and Save 4-Panel Diagnostic Figure ---
fig = figure('Visible', 'off', 'Color', [1 1 1], 'Position', [100 100 950 700]);

% Subplot 1: Simon Reaction Time
subplot(2, 2, 1);
b1 = bar([1 2], [mean_cong_rt, mean_incong_rt], 0.5, 'FaceColor', [0.2 0.5 0.8]);
set(gca, 'XTick', [1 2], 'XTickLabel', {'Congruent', 'Incongruent'}, 'FontSize', 11);
ylabel('Reaction Time (ms)', 'FontWeight', 'bold');
title(sprintf('Simon RT (Δ = %+.1f ms)', simon_effect_rt), 'FontWeight', 'bold');
grid on;

% Subplot 2: Simon Accuracy
subplot(2, 2, 2);
b2 = bar([1 2], [acc_cong, acc_incong], 0.5, 'FaceColor', [0.3 0.7 0.4]);
set(gca, 'XTick', [1 2], 'XTickLabel', {'Congruent', 'Incongruent'}, 'FontSize', 11);
ylabel('Accuracy (%)', 'FontWeight', 'bold');
title(sprintf('Simon Accuracy (Δ = %+.1f%%)', simon_effect_acc), 'FontWeight', 'bold');
ylim([0 105]); grid on;

% Subplot 3: Timeout Decomposition
subplot(2, 2, 3);
if n_slow > 0
    bar([1 2 3], [n_late_correct, n_late_wrong, n_true_omiss], 0.5, 'FaceColor', [0.85 0.45 0.2]);
    set(gca, 'XTick', [1 2 3], 'XTickLabel', {'Late Correct', 'Late Wrong', 'True Omiss.'}, 'FontSize', 10);
    ylabel('Number of Trials', 'FontWeight', 'bold');
    title(sprintf('Timeouts (%d total)', n_slow), 'FontWeight', 'bold');
else
    text(0.5, 0.5, 'No Timeouts Recorded', 'HorizontalAlignment', 'center', 'FontSize', 12);
    axis off;
end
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

% Display Terminal Summary
fprintf('  [Saved] Summary Sheet : %s\n', csv_file);
fprintf('  [Saved] Figure Plot   : %s\n', fig_file);
fprintf('  -> Simon RT Effect    : %+.1f ms\n', simon_effect_rt);
fprintf('  -> Go Accuracy        : %.1f%%\n', go_acc);
fprintf('  -> NoGo False Alarms  : %.1f%%\n\n', nogo_fa_rate);

end
How to Use It
% Run Subject 1 (saves Subject_1_performance_summary.csv and Subject_1_diagnostic_plot.jpg)
analyze_individual_simon_gonogo(1);

% Or batch-generate sheets and graphs for all 21 participants in one loop:
for s = 1:21
    analyze_individual_simon_gonogo(s);
end')
    run('infos_columns-v2.m');
elseif exist('infos_columns.m', 'file')
    run('infos_columns.m');
else
    error('Could not find infos_columns.m or infos_columns-v2.m in current folder.');
end

% Look for the participant's data file
data_path = fullfile(pwd, 'Data', sprintf('GoNogo_Simon_Sub%d.mat', sub_id));
if ~exist(data_path, 'file')
    % Check for practice file as fallback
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

% Overall Conditions
go_trials   = (Infos(:, goNogo) == 1);
nogo_trials = (Infos(:, goNogo) == 0);

% Go Performance (Primary Window)
go_correct = go_trials & (Infos(:, go_outcome) == 1);
go_slow    = go_trials & (Infos(:, slow_resp) == 1);
go_wrong   = go_trials & (Infos(:, go_outcome) == 0) & (Infos(:, slow_resp) == 0);

total_go = sum(go_trials);
go_acc   = (sum(go_correct) / total_go) * 100;
mean_go_rt = mean(Infos(go_correct, rtval), 'omitnan') * 1000;
median_go_rt = median(Infos(go_correct, rtval), 'omitnan') * 1000;

% NoGo Performance
nogo_correct = nogo_trials & (Infos(:, nogo_outcome) == 1);
nogo_fa      = nogo_trials & (Infos(:, nogo_outcome) == 0);
total_nogo   = sum(nogo_trials);
nogo_acc     = (sum(nogo_correct) / total_nogo) * 100;

% Late Response Decomposition for Timed-Out Go Trials
has_late_cols = size(Infos, 2) >= 19;
if has_late_cols
    late_correct = go_slow & (Infos(:, late_outcome) == 1);
    late_wrong   = go_slow & (Infos(:, late_outcome) == 0);
    true_omiss   = go_slow & isnan(Infos(:, late_outcome));
    
    n_slow         = sum(go_slow);
    n_late_correct = sum(late_correct);
    n_late_wrong   = sum(late_wrong);
    n_true_omiss   = sum(true_omiss);
    
    mean_late_rt = mean(Infos(late_correct, late_rtval), 'omitnan') * 1000;
end

% Simon Effect (Congruent vs Incongruent Go Trials)
congruent_trials   = go_correct & (Infos(:, congruency) == 1);
incongruent_trials = go_correct & (Infos(:, congruency) == 2);

mean_cong_rt   = mean(Infos(congruent_trials, rtval), 'omitnan') * 1000;
mean_incong_rt = mean(Infos(incongruent_trials, rtval), 'omitnan') * 1000;
simon_effect_rt = mean_incong_rt - mean_cong_rt;

acc_cong   = (sum(congruent_trials) / sum(go_trials & (Infos(:, congruency) == 1))) * 100;
acc_incong = (sum(incongruent_trials) / sum(go_trials & (Infos(:, congruency) == 2))) * 100;
simon_effect_acc = acc_cong - acc_incong;

% Print Summary Report
fprintf('\n=======================================================\n');
fprintf('        SIMON + GO/NOGO PERFORMANCE REPORT (Sub %d)\n', sub_id);
fprintf('=======================================================\n');
fprintf('GO TRIALS (Primary Window):\n');
fprintf('  Total Go Trials          : %d\n', total_go);
fprintf('  On-Time Correct Go       : %d (%.1f%%)\n', sum(go_correct), go_acc);
fprintf('  Choice Errors (Wrong Key): %d (%.1f%%)\n', sum(go_wrong), (sum(go_wrong)/total_go)*100);
fprintf('  Timeouts (Too Slow)      : %d (%.1f%%)\n', sum(go_slow), (sum(go_slow)/total_go)*100);
fprintf('  Mean Go Reaction Time    : %.1f ms (Median: %.1f ms)\n\n', mean_go_rt, median_go_rt);

if has_late_cols
    fprintf('TIMEOUT DECOMPOSITION (Post-Deadline Window):\n');
    fprintf('  Total Timeouts           : %d\n', n_slow);
    if n_slow > 0
        fprintf('  - Late Correct Responses : %d (%.1f%% of timeouts) [Mean RT: %.1f ms]\n', ...
            n_late_correct, (n_late_correct/n_slow)*100, mean_late_rt);
        fprintf('  - Late Wrong Responses   : %d (%.1f%% of timeouts)\n', ...
            n_late_wrong, (n_late_wrong/n_slow)*100);
        fprintf('  - True Non-Responses     : %d (%.1f%% of timeouts)\n\n', ...
            n_true_omiss, (n_true_omiss/n_slow)*100);
    else
        fprintf('  No timeouts recorded in session.\n\n');
    end
end

fprintf('RESPONSE INHIBITION (NoGo Trials):\n');
fprintf('  Total NoGo Trials        : %d\n', total_nogo);
fprintf('  Correct Inhibit          : %d (%.1f%%)\n', sum(nogo_correct), nogo_acc);
fprintf('  False Alarms (Key Press) : %d (%.1f%%)\n\n', sum(nogo_fa), (sum(nogo_fa)/total_nogo)*100);

fprintf('SIMON INTERFERENCE EFFECT:\n');
fprintf('  Congruent Mean RT        : %.1f ms (Accuracy: %.1f%%)\n', mean_cong_rt, acc_cong);
fprintf('  Incongruent Mean RT      : %.1f ms (Accuracy: %.1f%%)\n', mean_incong_rt, acc_incong);
fprintf('  -> Simon Effect (ΔRT)    : %+.1f ms\n', simon_effect_rt);
fprintf('  -> Simon Effect (ΔAcc)   : %+.1f%%\n', simon_effect_acc);
fprintf('=======================================================\n\n');

end