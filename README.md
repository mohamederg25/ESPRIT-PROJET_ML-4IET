# Breast Cancer Classification (WDBC) — Reproduction and Optimization of PMC7924699

This project repeats the work of the article:

> *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer* (PMC7924699)

Dataset: Breast Cancer Wisconsin (Diagnostic), `wdbc.data` (569 samples, 30 features, 357 benign / 212 malignant).

## Files

| File | Content |
| --- | --- |
| `rapport.md` | Rapport (FR) : Problématique & article, Données et préparation |
| `MACHINEL.ipynb` | Exploratory data analysis (EDA) |
| `IANN_optimisation.ipynb` | Part 1 — Problématique, article, données et préparation (executed: audit, EDA, pipeline without leakage) |
| `wdbc.data`, `wdbc.names` | Dataset and its description |
| `resultats_comparaison.csv` | Final comparison table |

## What the article did

| Step | Article (MATLAB) |
| --- | --- |
| Model | ANN, 1 hidden layer, sigmoid activation, softmax output (`patternnet`) |
| Hidden neurons | Taguchi method: sweep 10–20 neurons on 4 partitions, pick 15 neurons |
| Data split | 70% train / 15% validation / 15% test |
| Evaluation | 30 runs on one split, plus 10-fold cross-validation |
| Reported result | **98.80%** accuracy (30 runs), **98.7%** (10-fold CV) |
| Other classifiers | KNN, Naive Bayes, SVM, etc. (reported accuracy from other papers) |

## What I changed in front of the article

| Change | Article | This work | Why |
| --- | --- | --- | --- |
| Tool | MATLAB `patternnet` | Python, scikit-learn `MLPClassifier` | Same model type (1 hidden layer, sigmoid, cross-entropy) in an open stack |
| Scaling | Not described | `StandardScaler` inside a pipeline | Features have very different scales; scaling is fit on train data only, so no data leak |
| Taguchi sweep | 1 result per neuron count | Average of 5 random seeds per neuron count, 10–20 neurons, 4 partitions | A single run is noisy; the best neuron count changes with the seed |
| 30 runs | 1 split, average accuracy | 30 random 70/15/15 splits, report mean, std, min, max | Shows how much the test score depends on the split |
| 10-fold CV | Announced 98.7% | Reproduced with stratified 10-fold, out-of-fold metrics | Same protocol, but with confusion matrix, sensitivity, specificity, F1 and AUC |
| Comparison classifiers | Numbers taken from other papers | KNN, Naive Bayes, SVM, logistic regression, decision tree, Random Forest, Gradient Boosting on the **same** 10-fold split | Fair comparison on the same data and protocol |
| Model selection | 1 holdout split (optimistic) | Repeated stratified 10-fold CV (5 repeats = 50 scores per model) over 31 candidate models | More stable and honest estimate |
| Model itself | Single ANN, 15 neurons | Soft-voting ensemble: SVM (C=3) + bagged ANN (16 neurons, tanh) + Random Forest (500) + KNN (7) | Combines models with different errors; regularization and bagging make the ANN stable |

## Results: article vs this work

| Method | Protocol | Accuracy |
| --- | --- | --- |
| Article: IANN | 1 split 70/15/15, 30 runs | **98.80%** |
| Article: IANN | 10-fold CV (claimed) | 98.7% |
| Reproduced: ANN 15 neurons | 30 splits, mean (min–max) | 95.81% (90.70–98.84) — only 2/30 runs reach 98.8% |
| Reproduced: ANN 15 neurons | 10-fold CV | 96.49% |
| Optimized: voting ensemble | 10-fold CV repeated 5 times | **98.45% ± 1.47%** |
| Optimized: voting ensemble | 10-fold CV (simple) | 98.24% |

Final metrics of the optimized model (10-fold CV):
accuracy 98.24%, sensitivity 97.17%, specificity 98.88%, F1 97.63%, AUC 99.47%.

## Conclusion

- The article's 98.8% is the result of one lucky test split. On 30 random splits, the mean is 95.81% and the score ranges from 90.70% to 98.84%.
- With an honest protocol (repeated 10-fold CV), the article's ANN gets about 96.5%.
- The optimized ensemble gets 98.45% ± 1.47%, about 2 points above the reproduced ANN. This is the best stable result in this work.
- Limit: the model is chosen on the same repeated CV. For a fully independent estimate, use nested CV or an external test set.

## Data science skills

Found with `npx skills find`, not installed:

- `affaan-m/ecc@mle-workflow` (10.5K installs) — ML engineering workflow: https://skills.sh/affaan-m/ecc/mle-workflow
- `affaan-m/ecc@ml-adoption-playbook` (8K installs) — ML adoption workflow: https://skills.sh/affaan-m/ecc/ml-adoption-playbook
- `davila7/claude-code-templates@senior-data-scientist` (3.2K installs) — data science workflow: https://skills.sh/davila7/claude-code-templates/senior-data-scientist
- `k-dense-ai/scientific-agent-skills@pytorch-lightning` (2.5K installs) — PyTorch training: https://skills.sh/k-dense-ai/scientific-agent-skills/pytorch-lightning

Install one with:
```bash
npx skills add affaan-m/ecc@mle-workflow -g -y
```
