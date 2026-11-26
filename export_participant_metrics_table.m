function [T, StatsT] = export_participant_metrics_table(data_dir, exclude_ids)
% EXPORT_PARTICIPANT_METRICS_TABLE (v2)
% Generates a comprehensive per-participant summary table (1 row per subject)
% for all remaining participants (e.g., N = 20 after excluding 1 outlier),
% plus group descriptive statistics (Mean, SD, SEM) and paired t-tests
% comparing Congruent vs. Incongruent conditions.
%
% USAGE:
%   [T, StatsT] = export_participant_metrics_table();            % All subjects in Data/
%   [T, StatsT] = export_participant_metrics_table('Data', 16);  % Exclude Subject 16
%
% DEFINITIONS (per study protocol):
%   - Go Correct  : Correct key pressed WITHIN the adaptive staircase cutoff
%                   (go_outcome == 1 & slow_resp == 0).
%   - Go Error    : Wrong key pressed WITHIN the adaptive staircase cutoff
%                   (go_outcome == 0 & slow_resp == 0).
%   - Go Omission : No response within the adaptive staircase cutoff
%                   (slow_resp == 1, regardless of any post-deadline late press).
%   - NoGo Correct: Withheld response on NoGo ('O') trial (nogo_outcome == 1).
%   - NoGo Error  : False alarm key press on NoGo ('O') trial (nogo_outcome == 0).

if nargin < 1 || isempty(data_dir)
    data_dir = fullfile(pwd, 'Data');
end
if nargin < 2
    exclude_ids = [];
end

% Load column definitions
if exist('infos_columns-v2.m', 'file')
    run('infos_columns-v2.m');
elseif exist('infos_columns.m', 'file')
    run('infos_columns.m');
else
    error('Could not find infos_columns.m or infos_columns-v2.m in current folder.');
end

% Find all main experiment .mat files (excluding Practice files)
files = dir(fullfile(data_dir, 'GoNogo_Simon_Sub*.mat'));
prac_idx = contains({files.name}, 'Practice', 'IgnoreCase', true);
files = files(~prac_idx);

if isempty(files)
    error('No GoNogo_Simon_Sub*.mat files found in: %s', data_dir);
end

% Extract Subject IDs and sort numerically
sub_ids = zeros(length(files), 1);
for i = 1:length(files)
    tok = regexp(files(i).name, 'GoNogo_Simon_Sub(\d+)\.mat', 'tokens');
    if ~isempty(tok)
        sub_ids(i) = str2double(tok{1}{1});
    else
        sub_ids(i) = i;
    end
end
[sub_ids, sort_idx] = sort(sub_ids);
files = files(sort_idx);

% Exclude outlier subject(s) if specified
if ~isempty(exclude_ids)
    keep_mask = ~ismember(sub_ids, exclude_ids);
    fprintf('Excluding Subject ID(s): %s\n', num2str(exclude_ids));
    sub_ids = sub_ids(keep_mask);
    files = files(keep_mask);
end

num_subs = length(files);
fprintf('Processing %d participants...\n', num_subs);

% Preallocate metric vectors
SubjectID                  = sub_ids;

% Congruent Go Metrics
Cong_Total                 = zeros(num_subs, 1);
Cong_Correct_Count         = zeros(num_subs, 1);
Cong_Accuracy_pct          = zeros(num_subs, 1);
Cong_Correct_RT_Mean_ms    = nan(num_subs, 1);
Cong_Error_Count           = zeros(num_subs, 1);
Cong_Error_pct             = zeros(num_subs, 1);
Cong_Error_RT_Mean_ms      = nan(num_subs, 1);
Cong_Omission_Count        = zeros(num_subs, 1);
Cong_Omission_pct          = zeros(num_subs, 1);

% Incongruent Go Metrics
Incong_Total               = zeros(num_subs, 1);
Incong_Correct_Count       = zeros(num_subs, 1);
Incong_Accuracy_pct        = zeros(num_subs, 1);
Incong_Correct_RT_Mean_ms  = nan(num_subs, 1);
Incong_Error_Count         = zeros(num_subs, 1);
Incong_Error_pct           = zeros(num_subs, 1);
Incong_Error_RT_Mean_ms    = nan(num_subs, 1);
Incong_Omission_Count      = zeros(num_subs, 1);
Incong_Omission_pct        = zeros(num_subs, 1);

% NoGo Metrics
NoGo_Total                 = zeros(num_subs, 1);
NoGo_Correct_Count         = zeros(num_subs, 1);
NoGo_Accuracy_pct          = zeros(num_subs, 1);
NoGo_Error_Count           = zeros(num_subs, 1);
NoGo_Error_Rate_pct        = zeros(num_subs, 1);

for s = 1:num_subs
    mat_path = fullfile(files(s).folder, files(s).name);
    data = load(mat_path);
    Infos = data.Infos;
    
    % Trial type masks
    go_mask     = (Infos(:, goNogo) == 1);
    nogo_mask   = (Infos(:, goNogo) == 0);
    cong_mask   = go_mask & (Infos(:, congruency) == 1);
    incong_mask = go_mask & (Infos(:, congruency) == 2);
    
    % Within-cutoff outcome masks
    within_cutoff = (Infos(:, slow_resp) == 0);
    missed_cutoff = (Infos(:, slow_resp) == 1);
    
    % --- CONGRUENT GO ---
    Cong_Total(s) = sum(cong_mask);
    
    cong_corr_mask  = cong_mask & within_cutoff & (Infos(:, go_outcome) == 1);
    cong_err_mask   = cong_mask & within_cutoff & (Infos(:, go_outcome) == 0);
    cong_omiss_mask = cong_mask & missed_cutoff;
    
    Cong_Correct_Count(s) = sum(cong_corr_mask);
    Cong_Error_Count(s)   = sum(cong_err_mask);
    Cong_Omission_Count(s)= sum(cong_omiss_mask);
    
    if Cong_Total(s) > 0
        Cong_Accuracy_pct(s) = (Cong_Correct_Count(s) / Cong_Total(s)) * 100;
        Cong_Error_pct(s)    = (Cong_Error_Count(s)   / Cong_Total(s)) * 100;
        Cong_Omission_pct(s) = (Cong_Omission_Count(s)/ Cong_Total(s)) * 100;
    end
    
    if any(cong_corr_mask)
        Cong_Correct_RT_Mean_ms(s) = mean(Infos(cong_corr_mask, rtval), 'omitnan') * 1000;
    end
    if any(cong_err_mask)
        Cong_Error_RT_Mean_ms(s)   = mean(Infos(cong_err_mask, rtval), 'omitnan') * 1000;
    end
    
    % --- INCONGRUENT GO ---
    Incong_Total(s) = sum(incong_mask);
    
    incong_corr_mask  = incong_mask & within_cutoff & (Infos(:, go_outcome) == 1);
    incong_err_mask   = incong_mask & within_cutoff & (Infos(:, go_outcome) == 0);
    incong_omiss_mask = incong_mask & missed_cutoff;
    
    Incong_Correct_Count(s)  = sum(incong_corr_mask);
    Incong_Error_Count(s)    = sum(incong_err_mask);
    Incong_Omission_Count(s) = sum(incong_omiss_mask);
    
    if Incong_Total(s) > 0
        Incong_Accuracy_pct(s) = (Incong_Correct_Count(s)  / Incong_Total(s)) * 100;
        Incong_Error_pct(s)    = (Incong_Error_Count(s)    / Incong_Total(s)) * 100;
        Incong_Omission_pct(s) = (Incong_Omission_Count(s) / Incong_Total(s)) * 100;
    end
    
    if any(incong_corr_mask)
        Incong_Correct_RT_Mean_ms(s) = mean(Infos(incong_corr_mask, rtval), 'omitnan') * 1000;
    end
    if any(incong_err_mask)
        Incong_Error_RT_Mean_ms(s)   = mean(Infos(incong_err_mask, rtval), 'omitnan') * 1000;
    end
    
    % --- NOGO ---
    NoGo_Total(s)         = sum(nogo_mask);
    NoGo_Correct_Count(s) = sum(nogo_mask & (Infos(:, nogo_outcome) == 1));
    NoGo_Error_Count(s)   = sum(nogo_mask & (Infos(:, nogo_outcome) == 0));
    
    if NoGo_Total(s) > 0
        NoGo_Accuracy_pct(s)   = (NoGo_Correct_Count(s) / NoGo_Total(s)) * 100;
        NoGo_Error_Rate_pct(s) = (NoGo_Error_Count(s)   / NoGo_Total(s)) * 100;
    end
end

% Assemble Master Table (1 row per participant)
T = table(SubjectID, ...
    Cong_Total, Cong_Correct_Count, Cong_Accuracy_pct, Cong_Correct_RT_Mean_ms, ...
    Cong_Error_Count, Cong_Error_pct, Cong_Error_RT_Mean_ms, ...
    Cong_Omission_Count, Cong_Omission_pct, ...
    Incong_Total, Incong_Correct_Count, Incong_Accuracy_pct, Incong_Correct_RT_Mean_ms, ...
    Incong_Error_Count, Incong_Error_pct, Incong_Error_RT_Mean_ms, ...
    Incong_Omission_Count, Incong_Omission_pct, ...
    NoGo_Total, NoGo_Correct_Count, NoGo_Accuracy_pct, NoGo_Error_Count, NoGo_Error_Rate_pct);

% Export to Excel (.xlsx) and CSV (.csv)
out_xlsx = fullfile(data_dir, sprintf('participant_metrics_table_N%d.xlsx', num_subs));
out_csv  = fullfile(data_dir, sprintf('participant_metrics_table_N%d.csv', num_subs));

writetable(T, out_xlsx, 'Sheet', 'Participants');
writetable(T, out_csv);

% Compute Group Summary (Mean, SD, SEM) and write to Sheet 2 of Excel
metric_names = T.Properties.VariableNames(2:end);
data_mat = table2array(T(:, 2:end));
Group_Mean = mean(data_mat, 1, 'omitnan')';
Group_SD   = std(data_mat, 0, 1, 'omitnan')';
Valid_N    = sum(~isnan(data_mat), 1)';
Group_SEM  = Group_SD ./ sqrt(Valid_N);

SummaryT = table(metric_names(:), Valid_N, Group_Mean, Group_SD, Group_SEM, ...
    'VariableNames', {'Metric', 'Valid_N', 'Mean', 'SD', 'SEM'});
writetable(SummaryT, out_xlsx, 'Sheet', 'Group_Summary');

% Compute Paired t-Tests (Congruent vs. Incongruent) and write to Sheet 3
comparisons = {
    'Correct Go RT (Incong - Cong, ms)',  Incong_Correct_RT_Mean_ms, Cong_Correct_RT_Mean_ms;
    'Go Accuracy (Cong - Incong, %)',     Cong_Accuracy_pct,         Incong_Accuracy_pct;
    'Go Error Rate (Incong - Cong, %)',   Incong_Error_pct,          Cong_Error_pct;
    'Go Omission Rate (Incong - Cong, %)',Incong_Omission_pct,       Cong_Omission_pct
};

n_comp      = size(comparisons, 1);
Comp_Name   = cell(n_comp, 1);
Pairs_N     = zeros(n_comp, 1);
Mean_Diff   = nan(n_comp, 1);
SD_Diff     = nan(n_comp, 1);
SEM_Diff    = nan(n_comp, 1);
t_stat      = nan(n_comp, 1);
df_val      = nan(n_comp, 1);
p_val       = nan(n_comp, 1);
Cohens_dz   = nan(n_comp, 1);

for c = 1:n_comp
    Comp_Name{c} = comparisons{c, 1};
    x = comparisons{c, 2};
    y = comparisons{c, 3};
    valid = ~isnan(x) & ~isnan(y);
    Pairs_N(c) = sum(valid);
    
    if Pairs_N(c) >= 2
        d = x(valid) - y(valid);
        Mean_Diff(c) = mean(d);
        SD_Diff(c)   = std(d, 0);
        SEM_Diff(c)  = SD_Diff(c) / sqrt(Pairs_N(c));
        [~, p_val(c), ~, st] = ttest(x(valid), y(valid));
        t_stat(c)    = st.tstat;
        df_val(c)    = st.df;
        if SD_Diff(c) > 0
            Cohens_dz(c) = Mean_Diff(c) / SD_Diff(c);
        end
    end
end

StatsT = table(Comp_Name, Pairs_N, Mean_Diff, SD_Diff, SEM_Diff, t_stat, df_val, p_val, Cohens_dz, ...
    'VariableNames', {'Comparison', 'N', 'Mean_Diff', 'SD_Diff', 'SEM_Diff', 't_stat', 'df', 'p_value', 'Cohens_dz'});
writetable(StatsT, out_xlsx, 'Sheet', 'Paired_t_Tests');

% Display preview in Command Window
disp(T);
fprintf('\n--- PAIRED T-TESTS (CONGRUENT vs. INCONGRUENT, N = %d) ---\n', num_subs);
disp(StatsT);
fprintf('\n[Saved] Excel workbook (Participants, Group_Summary, Paired_t_Tests): %s\n', out_xlsx);
fprintf('[Saved] CSV table: %s\n', out_csv);

end
