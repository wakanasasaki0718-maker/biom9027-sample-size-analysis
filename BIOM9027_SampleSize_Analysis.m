
% Idea A: Does more data make the model better?        -> Pearson correlation
% Idea B: Does a small test set make results less       -> Wilson 95% CI
%         trustworthy?
% All numbers come from the ResNet-18 test-set confusion matrix.
% Runs on its own: no images or trained network needed.
% AI Chatgpt was used for assistance in fixing the codes and errors. 
clear; clc;


classNames = ["Basal cell carcinoma"; "Dermatofibroma"; "Melanoma"; ...
    "Nevus"; "Pigmented benign keratosis"; "Actinic keratosis"; ...
    "Squamous cell carcinoma"];

% Number of true cases per class (row totals).
nTrue = [80; 20; 168; 1042; 153; 23; 25];

% Correctly predicted cases (diagonal values).
TP = [57; 1; 90; 829; 105; 10; 9];

% Number of times each class was predicted (column totals).
nPredicted = [98; 12; 252; 880; 223; 15; 31];

% Performance per class.
sensitivity = TP ./ nTrue;        % caught / all real cases
precision   = TP ./ nPredicted;   % correct / all predictions

% Use log10 of sample size, because nevus is far larger than other classes.
logN = log10(nTrue);



%Perason corrolation 
% corr returns the Pearson correlation (r) and its p-value.
[rSens, pSens] = corr(logN, sensitivity, "Type", "Pearson");
[rPrec, pPrec] = corr(logN, precision,   "Type", "Pearson");

% Short interpretation for the table.
interpSens = interpretR(rSens, pSens);
interpPrec = interpretR(rPrec, pPrec);

tableA = table( ...
    ["Sample size vs sensitivity"; "Sample size vs precision"], ...
    round([rSens; rPrec], 2), ...
    round([rSens^2; rPrec^2], 2), ...
    round([pSens; pPrec], 3), ...
    [interpSens; interpPrec], ...
    'VariableNames', {'Relationship', 'PearsonR', 'R2', 'pValue', 'Interpretation'});

fprintf("===== IDEA A: Does more data improve performance? =====\n");
fprintf("Pearson correlation using log10(sample size), n = %d classes\n\n", numel(nTrue));
disp(tableA);


%Wilson Confidence interval 

[ciLow, ciHigh] = wilsonCI(sensitivity, nTrue);
ciWidth = ciHigh - ciLow;

% Label how trustworthy each result is, based on CI width.
reliability = strings(numel(nTrue), 1);
reliability(ciWidth < 0.10) = "High";
reliability(ciWidth >= 0.10 & ciWidth < 0.21) = "Moderate";
reliability(ciWidth >= 0.21) = "Low";

tableB = table(classNames, nTrue, round(sensitivity, 2), ...
    round(ciLow, 2), round(ciHigh, 2), round(ciWidth, 2), reliability, ...
    'VariableNames', {'Diagnosis', 'TestN', 'Sensitivity', ...
    'CI_Lower', 'CI_Upper', 'CI_Width', 'Reliability'});

% Sort from largest to smallest sample size so the pattern is easy to see.
tableB = sortrows(tableB, "TestN", "descend");

fprintf("\n===== IDEA B: Is a small test set less trustworthy? =====\n");
fprintf("Wilson 95%% confidence interval for sensitivity\n\n");
disp(tableB);

% Summary check: does CI width shrink as sample size grows?
[rWidth, pWidth] = corr(logN, ciWidth, "Type", "Pearson");
fprintf("Correlation between sample size and CI width: r = %.2f, p = %.3f\n", ...
    rWidth, pWidth);
fprintf("(Negative r = fewer images give wider, less certain results.)\n");


% Save table 

writetable(tableA, "IdeaA_Pearson_correlation.csv");
writetable(tableB, "IdeaB_Wilson_confidence_intervals.csv");
fprintf("\nTables saved as CSV files.\n");


function [low, high] = wilsonCI(p, n)
    % Wilson 95% confidence interval for a proportion.
    % Stays between 0 and 1 even for small n or values near 0.
    z = 1.96;
    centre = (p + z^2 ./ (2*n)) ./ (1 + z^2 ./ n);
    halfWidth = z ./ (1 + z^2 ./ n) .* sqrt(p .* (1 - p) ./ n + z^2 ./ (4 * n.^2));
    low  = centre - halfWidth;
    high = centre + halfWidth;
end

function text = interpretR(r, p)
    % Describes strength (|r|) and significance (p < 0.05).
    if abs(r) >= 0.7
        strength = "Strong";
    elseif abs(r) >= 0.4
        strength = "Moderate";
    else
        strength = "Weak";
    end

    if r > 0
        direction = "positive";
    else
        direction = "negative";
    end

    if p < 0.05
        sig = "significant";
    else
        sig = "not significant";
    end

    text = strength + " " + direction + ", " + sig;
end