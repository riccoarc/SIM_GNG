function [group_summary, trial_pool] = analyze_group_simon_gonogo(data_dir, sub_ids)
% ANALYZE_GROUP_SIMON_GONOGO
% Comprehensive group-level analysis for Simon + Go/NoGo Paradigm (N participants).
%
% USAGE:
%   analyze_group_simon_gonogo();             % Automatically finds all Sub*.mat files
%   analyze_group_simon_gonogo('Data');       % Custom folder
%   analyze_group_simon_gonogo('Data', 1:21); % Specific subject IDs
%
% WHAT IT COMPUTES:
%   1. Simon Effect on Reaction Time (Incongruent vs. Congruent) & Paired t-test
%   2. Simon Effect on Accuracy & Paired t-test
%   3. Go/NoGo Inhibitory Performance (NoGo False Alarm Rate, Go Accuracy)
%   4. Post-Deadline Timeout Breakdown (Late Correct, Late Wrong, True Omissions)
%   5. Block-by-Block Timecourse (Learning and Staircase Progression across Blocks 1-6)
%   6. Exports 'group_summary_simon_gonogo.csv' and 'all_trials_pooled_simon_gonogo.csv'
%   7. Generates publication-ready multi-panel visualization figure.

if nargin < 1 || isempty(data_dir)
    data_dir = fullfile(pwd, 'Data');
end

infos_columns;

% --- 1. Identify Data Files ---
if nargin >= 2 && ~isempty(sub_ids)
    file_list = cell(length(sub_ids), 1);
    valid_sub_ids = [];
    for i = 1:length(sub_ids)
        sid = sub_ids(i);
        fn = fullfile(data_dir, sprintf('GoNogo_Simon_Sub%d.mat', sid));
        if exist(fn, 'file')
            file_list{end+1} = fn;
            valid_sub_ids(end+1) = sid;
        end
    end
    file_list = file_list(~cellfun('isempty', file_list));
else
    files = dir(fullfile(data_dir, 'GoNogo_Simon_Sub*.mat'));
    % Exclude practice files
    prac_idx = contains({files.name}, 'Practice', 'IgnoreCase', true);
    files = files(~prac_idx);
    
    if isempty(files)
        error('No GoNogo_Simon_Sub*.mat files found in: %s', data_dir);
    end
    file_list = fullfile({files.folder}, {files.name});
    valid_sub_ids = zeros(length(files), 1);
    for i = 1:length(files)
        tok = regexp(files(i).name, 'GoNogo_Simon_Sub(\d+)\.mat', 'tokens');
        if ~isempty(tok)
            valid_sub_ids(i) = str2double(tok{1}{1});
        else
            valid_sub_ids(i) = i;
        end
    end
end

num_subs = length(file_list);
fprintf('\n=======================================================\n');
fprintf('   GROUP ANALYSIS: SIMON + GO/NOGO TASK (N = %d Subjects)\n', num_subs);
fprintf('=======================================================\n');

% Preallocate Subject-Level Summary Metrics
sub_table = table();

pooled_all_trials = [];

% Block-by-block tracking arrays (N x 6)
num_blocks = 6;
block_rt_all  = nan(num_subs, num_blocks);
block_acc_all = nan(num_subs, num_blocks);
block_cut_all = nan(num_subs, num_blocks);

% --- 2. Extract Individual Subject Statistics ---
for s = 1:num_subs
    sub_fn = file_list{s};
    sid = valid_sub_ids(s);
    mat_data = load(sub_fn);
    Infos = mat_data.Infos;
    
    % Append subject ID column for trial-level pooling
    n_trls = size(Infos, 1);
    sub_col = repmat(sid, n_trls, 1);
    pooled_all_trials = [pooled_all_trials; [sub_col, Infos]];
    
    % Condition Masks
    go_trials   = (Infos(:, goNogo) == 1);
    nogo_trials = (Infos(:, goNogo) == 0);
    
    % Go Trials
    go_correct = go_trials & (Infos(:, go_outcome) == 1);
    go_slow    = go_trials & (Infos(:, slow_resp) == 1);
    go_wrong   = go_trials & (Infos(:, go_outcome) == 0) & (Infos(:, slow_resp) == 0);
    
    total_go   = sum(go_trials);
    n_corr_go  = sum(go_correct);
    n_wrong_go = sum(go_wrong);
    n_slow_go  = sum(go_slow);
    
    go_acc_rate = (n_corr_go / total_go) * 100;
    overall_mean_go_rt   = mean(Infos(go_correct, rtval), 'omitnan') * 1000;
    overall_median_go_rt = median(Infos(go_correct, rtval), 'omitnan') * 1000;
    
    % NoGo Trials
    total_nogo   = sum(nogo_trials);
    nogo_correct = nogo_trials & (Infos(:, nogo_outcome) == 1);
    nogo_fa      = nogo_trials & (Infos(:, nogo_outcome) == 0);
    
    nogo_acc_rate = (sum(nogo_correct) / total_nogo) * 100;
    nogo_fa_rate  = (sum(nogo_fa) / total_nogo) * 100;
    
    % Simon Effect (Correct On-Time Go Trials)
    cong_trials   = go_correct & (Infos(:, congruency) == 1);
    incong_trials = go_correct & (Infos(:, congruency) == 2);
    
    all_cong_go   = go_trials & (Infos(:, congruency) == 1);
    all_incong_go = go_trials & (Infos(:, congruency) == 2);
    
    cong_rt   = mean(Infos(cong_trials, rtval), 'omitnan') * 1000;
    incong_rt = mean(Infos(incong_trials, rtval), 'omitnan') * 1000;
    simon_effect_rt = incong_rt - cong_rt;
    
    cong_acc   = (sum(cong_trials) / sum(all_cong_go)) * 100;
    incong_acc = (sum(incong_trials) / sum(all_incong_go)) * 100;
    simon_effect_acc = cong_acc - incong_acc; % Higher = Simon accuracy cost
    
    % Late Response Decomposition (Post-deadline window)
    has_late = (size(Infos, 2) >= 19);
    if has_late && n_slow_go > 0
        late_corr_mask = go_slow & (Infos(:, late_outcome) == 1);
        late_wrng_mask = go_slow & (Infos(:, late_outcome) == 0);
        true_omis_mask = go_slow & isnan(Infos(:, late_outcome));
        
        pct_late_corr = (sum(late_corr_mask) / n_slow_go) * 100;
        pct_late_wrng = (sum(late_wrng_mask) / n_slow_go) * 100;
        pct_true_omis = (sum(true_omis_mask) / n_slow_go) * 100;
        mean_late_rt  = mean(Infos(late_corr_mask, late_rtval), 'omitnan') * 1000;
    else
        pct_late_corr = NaN;
        pct_late_wrng = NaN;
        pct_true_omis = NaN;
        mean_late_rt  = NaN;
    end
    
    % Staircase Cutoff
    mean_cutoff  = mean(Infos(:, rt_cutoff), 'omitnan') * 1000;
    final_cutoff = Infos(end, rt_cutoff) * 1000;
    
    % Block-by-Block Metrics (Blocks 1 to 6)
    for b = 1:num_blocks
        b_mask = (Infos(:, block_no) == b);
        b_go_corr = b_mask & go_correct;
        if any(b_go_corr)
            block_rt_all(s, b) = mean(Infos(b_go_corr, rtval), 'omitnan') * 1000;
        end
        if any(b_mask)
            block_acc_all(s, b) = (sum(b_go_corr | (b_mask & nogo_correct)) / sum(b_mask)) * 100;
            block_cut_all(s, b) = mean(Infos(b_mask, rt_cutoff), 'omitnan') * 1000;
        end
    end
    
    % Collect row
    sub_table(s, :) = table(sid, total_go, go_acc_rate, overall_mean_go_rt, overall_median_go_rt, ...
        n_slow_go, total_nogo, nogo_fa_rate, nogo_acc_rate, ...
        cong_rt, incong_rt, simon_effect_rt, cong_acc, incong_acc, simon_effect_acc, ...
        pct_late_corr, pct_late_wrng, pct_true_omis, mean_late_rt, ...
        mean_cutoff, final_cutoff, ...
        'VariableNames', {'SubjectID', 'TotalGo', 'GoAcc', 'MeanGoRT', 'MedianGoRT', ...
                          'Timeouts', 'TotalNoGo', 'NoGoFARate', 'NoGoAcc', ...
                          'CongRT', 'IncongRT', 'SimonEffectRT', ...
                          'CongAcc', 'IncongAcc', 'SimonEffectAcc', ...
                          'PctLateCorr', 'PctLateWrong', 'PctTrueOmission', 'MeanLateRT', ...
                          'MeanCutoff', 'FinalCutoff'});
end

group_summary = sub_table;

% --- 3. Inferential Statistics ---
% Simon RT t-test
[~, p_rt, ci_rt, stats_rt] = ttest(sub_table.IncongRT, sub_table.CongRT);
mean_simon_rt = mean(sub_table.SimonEffectRT);
sem_simon_rt  = std(sub_table.SimonEffectRT) / sqrt(num_subs);
cohen_d_rt    = mean_simon_rt / std(sub_table.SimonEffectRT);

% Simon Accuracy t-test
[~, p_acc, ci_acc, stats_acc] = ttest(sub_table.CongAcc, sub_table.IncongAcc);
mean_simon_acc = mean(sub_table.SimonEffectAcc);
sem_simon_acc  = std(sub_table.SimonEffectAcc) / sqrt(num_subs);

% Inhibitory & Staircase metrics
mean_nogo_fa = mean(sub_table.NoGoFARate);
sem_nogo_fa  = std(sub_table.NoGoFARate) / sqrt(num_subs);
mean_go_acc  = mean(sub_table.GoAcc);
sem_go_acc   = std(sub_table.GoAcc) / sqrt(num_subs);

% Print Group Statistical Summary
fprintf('\n-------------------------------------------------------\n');
fprintf('1. SIMON INTERFERENCE EFFECT (REACTION TIME):\n');
fprintf('   Congruent Mean RT    : %.1f ± %.1f ms\n', mean(sub_table.CongRT), std(sub_table.CongRT)/sqrt(num_subs));
fprintf('   Incongruent Mean RT  : %.1f ± %.1f ms\n', mean(sub_table.IncongRT), std(sub_table.IncongRT)/sqrt(num_subs));
fprintf('   -> Simon Effect (ΔRT): %.1f ± %.1f ms\n', mean_simon_rt, sem_simon_rt);
fprintf('   Paired t-test        : t(%d) = %.3f, p = %.5e\n', stats_rt.df, stats_rt.tstat, p_rt);
fprintf('   Effect Size (Cohen d): d = %.3f\n', cohen_d_rt);

fprintf('\n2. SIMON INTERFERENCE EFFECT (ACCURACY):\n');
fprintf('   Congruent Accuracy   : %.1f%% ± %.1f%%\n', mean(sub_table.CongAcc), std(sub_table.CongAcc)/sqrt(num_subs));
fprintf('   Incongruent Accuracy : %.1f%% ± %.1f%%\n', mean(sub_table.IncongAcc), std(sub_table.IncongAcc)/sqrt(num_subs));
fprintf('   -> Accuracy Cost (Δ) : %.1f%% ± %.1f%%\n', mean_simon_acc, sem_simon_acc);
fprintf('   Paired t-test        : t(%d) = %.3f, p = %.5e\n', stats_acc.df, stats_acc.tstat, p_acc);

fprintf('\n3. RESPONSE INHIBITION & TIME PRESSURE:\n');
fprintf('   Go Trial Accuracy    : %.1f%% ± %.1f%%\n', mean_go_acc, sem_go_acc);
fprintf('   NoGo False Alarm Rate: %.1f%% ± %.1f%%\n', mean_nogo_fa, sem_nogo_fa);
fprintf('   Mean Staircase Cutoff: %.1f ± %.1f ms\n', mean(sub_table.MeanCutoff), std(sub_table.MeanCutoff)/sqrt(num_subs));

if any(~isnan(sub_table.PctLateCorr))
    fprintf('\n4. TIMEOUT DECOMPOSITION (Averaged across subjects):\n');
    fprintf('   Mean Timeouts/Session: %.1f ± %.1f trials\n', mean(sub_table.Timeouts), std(sub_table.Timeouts)/sqrt(num_subs));
    fprintf('   - Late Correct       : %.1f%% of timeouts\n', mean(sub_table.PctLateCorr, 'omitnan'));
    fprintf('   - Late Wrong         : %.1f%% of timeouts\n', mean(sub_table.PctLateWrong, 'omitnan'));
    fprintf('   - True Omissions     : %.1f%% of timeouts\n', mean(sub_table.PctTrueOmission, 'omitnan'));
    fprintf('   - Mean Late RT       : %.1f ms\n', mean(sub_table.MeanLateRT, 'omitnan'));
end
fprintf('-------------------------------------------------------\n\n');

% --- 4. Export CSV Summaries ---
summary_csv = fullfile(data_dir, 'group_summary_simon_gonogo.csv');
writetable(sub_table, summary_csv);
fprintf('[Saved] Participant summary table exported to: %s\n', summary_csv);

if ~isempty(pooled_all_trials)
    col_names = {'SubjectID', 'TrialNo', 'BlockNo', 'StimType', 'TargDir', 'TargetKey', ...
                 'Congruency', 'RTCutoff', 'FixTime', 'CueOnset', 'ResponseVal', ...
                 'RTVal', 'GoNoGo', 'GoOutcome', 'NoGoOutcome', 'SlowResp', 'ITITime', ...
                 'LateResponseVal', 'LateRTVal', 'LateOutcome'};
    trial_pool = array2table(pooled_all_trials, 'VariableNames', col_names(1:size(pooled_all_trials, 2)));
    trials_csv = fullfile(data_dir, 'all_trials_pooled_simon_gonogo.csv');
    writetable(trial_pool, trials_csv);
    fprintf('[Saved] All pooled trials exported to: %s\n', trials_csv);
end

% --- 5. Generate Multi-Panel Group Figure ---
fig = figure('Name', 'Simon Go/NoGo Group Analysis', 'Color', [1 1 1], 'Position', [100 100 1100 800]);

% Subplot A: Simon Effect RT (Paired Scatter & Bar)
subplot(2, 2, 1);
hold on;
cong_vals = sub_table.CongRT;
incong_vals = sub_table.IncongRT;
for i = 1:num_subs
    plot([1, 2], [cong_vals(i), incong_vals(i)], '-o', 'Color', [0.7 0.7 0.7], ...
         'MarkerFaceColor', [0.4 0.6 0.9], 'LineWidth', 1, 'MarkerSize', 5);
end
b = bar([1, 2], [mean(cong_vals), mean(incong_vals)], 0.5, 'FaceColor', [0.2 0.45 0.75], 'FaceAlpha', 0.4);
errorbar([1, 2], [mean(cong_vals), mean(incong_vals)], ...
         [std(cong_vals)/sqrt(num_subs), std(incong_vals)/sqrt(num_subs)], 'k.', 'LineWidth', 2, 'CapSize', 10);
set(gca, 'XTick', [1, 2], 'XTickLabel', {'Congruent', 'Incongruent'}, 'FontSize', 11, 'Box', 'off', 'TickDir', 'out');
ylabel('Reaction Time (ms)', 'FontWeight', 'bold');
title(sprintf('Simon RT Effect: Δ = %.1f ms (p = %.1e)', mean_simon_rt, p_rt), 'FontWeight', 'bold');
grid on;

% Subplot B: Simon Effect Accuracy
subplot(2, 2, 2);
hold on;
cong_accs = sub_table.CongAcc;
incong_accs = sub_table.IncongAcc;
for i = 1:num_subs
    plot([1, 2], [cong_accs(i), incong_accs(i)], '-o', 'Color', [0.7 0.7 0.7], ...
         'MarkerFaceColor', [0.3 0.7 0.4], 'LineWidth', 1, 'MarkerSize', 5);
end
bar([1, 2], [mean(cong_accs), mean(incong_accs)], 0.5, 'FaceColor', [0.25 0.65 0.35], 'FaceAlpha', 0.4);
errorbar([1, 2], [mean(cong_accs), mean(incong_accs)], ...
         [std(cong_accs)/sqrt(num_subs), std(incong_accs)/sqrt(num_subs)], 'k.', 'LineWidth', 2, 'CapSize', 10);
set(gca, 'XTick', [1, 2], 'XTickLabel', {'Congruent', 'Incongruent'}, 'FontSize', 11, 'Box', 'off', 'TickDir', 'out');
ylabel('Accuracy (%)', 'FontWeight', 'bold');
title(sprintf('Simon Accuracy Cost: Δ = %.1f%% (p = %.1e)', mean_simon_acc, p_acc), 'FontWeight', 'bold');
ylim([min(min(incong_accs)-5, 50), 102]);
grid on;

% Subplot C: Timeout Decomposition
subplot(2, 2, 3);
if any(~isnan(sub_table.PctLateCorr))
    decomp_means = [mean(sub_table.PctLateCorr, 'omitnan'), ...
                    mean(sub_table.PctLateWrong, 'omitnan'), ...
                    mean(sub_table.PctTrueOmission, 'omitnan')];
    decomp_sems  = [std(sub_table.PctLateCorr, 'omitnan')/sqrt(num_subs), ...
                    std(sub_table.PctLateWrong, 'omitnan')/sqrt(num_subs), ...
                    std(sub_table.PctTrueOmission, 'omitnan')/sqrt(num_subs)];
    b3 = bar(1:3, decomp_means, 0.5, 'FaceColor', [0.85 0.45 0.25], 'FaceAlpha', 0.6);
    hold on;
    errorbar(1:3, decomp_means, decomp_sems, 'k.', 'LineWidth', 1.8, 'CapSize', 10);
    set(gca, 'XTick', 1:3, 'XTickLabel', {'Late Correct', 'Late Wrong', 'True Omission'}, ...
        'FontSize', 11, 'Box', 'off', 'TickDir', 'out');
    ylabel('% of All Timeouts', 'FontWeight', 'bold');
    title('Post-Deadline Timeout Breakdown', 'FontWeight', 'bold');
    ylim([0, 105]);
    grid on;
else
    text(0.5, 0.5, 'No post-deadline columns detected', 'HorizontalAlignment', 'center');
end

% Subplot D: Block-by-Block Progression (Blocks 1 to 6)
subplot(2, 2, 4);
hold on;
mean_blk_rt  = mean(block_rt_all, 1, 'omitnan');
sem_blk_rt   = std(block_rt_all, 0, 1, 'omitnan') / sqrt(num_subs);
mean_blk_acc = mean(block_acc_all, 1, 'omitnan');
sem_blk_acc  = std(block_acc_all, 0, 1, 'omitnan') / sqrt(num_subs);

yyaxis left
errorbar(1:num_blocks, mean_blk_rt, sem_blk_rt, '-o', 'LineWidth', 2, 'MarkerSize', 6, 'Color', [0.2 0.45 0.75]);
ylabel('Reaction Time (ms)', 'FontWeight', 'bold');

yyaxis right
errorbar(1:num_blocks, mean_blk_acc, sem_blk_acc, '-s', 'LineWidth', 2, 'MarkerSize', 6, 'Color', [0.25 0.65 0.35]);
ylabel('Overall Accuracy (%)', 'FontWeight', 'bold');

set(gca, 'XTick', 1:num_blocks, 'FontSize', 11, 'Box', 'off', 'TickDir', 'out');
xlabel('Block Number', 'FontWeight', 'bold');
title('Trajectory Across Blocks (Mean ± SEM)', 'FontWeight', 'bold');
grid on;

% Save publication figure
fig_path = fullfile(data_dir, 'group_analysis_simon_gonogo.jpg');
set(gcf, 'PaperUnits', 'inches', 'PaperPosition', [0 0 11 8]);
print(gcf, fig_path, '-djpeg', '-r200');
fprintf('[Saved] Group visualization figure saved to: %s\n\n', fig_path);

end