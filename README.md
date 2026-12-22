# Breast Cancer Classification (WDBC) — Reproduction and Optimization of PMC7924699

This project repeats the work of the article:

> _Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer_ (PMC7924699)

Dataset: Breast Cancer Wisconsin (Diagnostic), `wdbc.data` (569 samples, 30 features, 357 benign / 212 malignant).

## Files

| File                        | Content                                                                                                  |
| --------------------------- | -------------------------------------------------------------------------------------------------------- |
| `rapport.md`                | Rapport (FR) : problématique, données, et méthode de Taguchi                                             |
| `MACHINEL.ipynb`            | Exploratory data analysis (EDA)                                                                          |
| `IANN_optimisation.ipynb`   | Parties 1 à 4 : données, ANN, méthode de Taguchi, SVM et KNN                                             |
| `wdbc.data`, `wdbc.names`   | Dataset and its description                                                                              |
| `resultats_comparaison.csv` | Final comparison table                                                                                   |

## What the article did

| Step              | Article (MATLAB)                                                       |
| ----------------- | ---------------------------------------------------------------------- |
| Model             | ANN, 1 hidden layer, sigmoid activation, softmax output (`patternnet`) |
| Hidden neurons    | Taguchi method: sweep 10–20 neurons on 4 partitions, pick 15 neurons   |
| Data split        | 70% train / 15% validation / 15% test                                  |
| Evaluation        | 30 runs on one split, plus 10-fold cross-validation                    |
| Reported result   | **98.80%** accuracy (30 runs), **98.7%** (10-fold CV)                  |
| Other classifiers | KNN, Naive Bayes, SVM, etc. (reported accuracy from other papers)      |

## What I changed in front of the article

| Change                 | Article                         | This work                                                                                                                 | Why                                                                                     |
| ---------------------- | ------------------------------- | ------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| Tool                   | MATLAB `patternnet`             | Python, scikit-learn `MLPClassifier`                                                                                      | Same model type (1 hidden layer, sigmoid, cross-entropy) in an open stack               |
| Scaling                | Not described                   | `StandardScaler` inside a pipeline                                                                                        | Features have very different scales; scaling is fit on train data only, so no data leak |
| Taguchi sweep          | 1 result per neuron count       | Average of 5 random seeds per neuron count, 10–20 neurons, 4 partitions                                                   | A single run is noisy; the best neuron count changes with the seed                      |
| 30 runs                | 1 split, average accuracy       | 30 random 70/15/15 splits, report mean, std, min, max                                                                     | Shows how much the test score depends on the split                                      |
| 10-fold CV             | Announced 98.7%                 | Reproduced with stratified 10-fold, out-of-fold metrics                                                                   | Same protocol, but with confusion matrix, sensitivity, specificity, F1 and AUC          |
| Comparison classifiers | Numbers taken from other papers | KNN, Naive Bayes, SVM, logistic regression, decision tree, Random Forest, Gradient Boosting on the **same** 10-fold split | Fair comparison on the same data and protocol                                           |
| Model selection        | 1 holdout split (optimistic)    | Repeated stratified 10-fold CV (5 repeats = 50 scores per model) over 31 candidate models                                 | More stable and honest estimate                                                         |
| Model itself           | Single ANN, 15 neurons          | Soft-voting ensemble: SVM (C=3) + bagged ANN (16 neurons, tanh) + Random Forest (500) + KNN (7)                           | Combines models with different errors; regularization and bagging make the ANN stable   |

## Results: article vs this work

| Method                     | Protocol                    | Accuracy                                          |
| -------------------------- | --------------------------- | ------------------------------------------------- |
| Article: IANN              | 1 split 70/15/15, 30 runs   | **98.80%**                                        |
| Article: IANN              | 10-fold CV (claimed)        | 98.7%                                             |
| Reproduced: ANN 15 neurons | 30 splits, mean (min–max)   | 95.81% (90.70–98.84) — only 2/30 runs reach 98.8% |
| Reproduced: ANN 15 neurons | 10-fold CV                  | 96.49%                                            |
| Optimized: voting ensemble | 10-fold CV repeated 5 times | **98.45% ± 1.47%**                                |
| Optimized: voting ensemble | 10-fold CV (simple)         | 98.24%                                            |

Final metrics of the optimized model (10-fold CV):
accuracy 98.24%, sensitivity 97.17%, specificity 98.88%, F1 97.63%, AUC 99.47%.

## Conclusion

- The article's 98.8% is the result of one lucky test split. On 30 random splits, the mean is 95.81% and the score ranges from 90.70% to 98.84%.
- With an honest protocol (repeated 10-fold CV), the article's ANN gets about 96.5%.
- The optimized ensemble gets 98.45% ± 1.47%, about 2 points above the reproduced ANN. This is the best stable result in this work.
- Limit: the model is chosen on the same repeated CV. For a fully independent estimate, use nested CV or an external test set.

## Partie 2 — Réseau de neurones (Asala)

Dans `IANN_optimisation.ipynb`, sections 2.1 à 2.7 :

| Étape                      | Ce qui est fait                                          | Résultat                                          |
| -------------------------- | -------------------------------------------------------- | ------------------------------------------------- |
| 2.1 Principe               | Schéma du réseau 30 → 15 → 1 (sigmoïde)                  | 465 poids à apprendre                             |
| 2.2 ANN de base            | Réseau de l'article entraîné sur le train                | 97,65 % en validation, 2 cancers manqués sur 85   |
| 2.3 Courbe d'apprentissage | Évolution de l'erreur pendant l'apprentissage            | 0,80 → 0,07 en 489 epochs                         |
| 2.4 Grid search            | 66 réglages testés (neurones, activation, learning rate) | Meilleur : 15 neurones, sigmoïde, 0,001           |
| 2.5 Early stopping         | Arrêt automatique de l'apprentissage                     | Même score en 39 epochs au lieu de 489            |
| 2.6 Démonstration          | Décision de l'ANN pour 5 patientes                       | 5 bonnes réponses sur 5                           |
| 2.7 Synthèse               | Réglage retenu pour la suite                             | `ANN_NEURONES`, `ANN_ACTIVATION`, `ANN_LR`, `ann` |

À retenir : le grid search retrouve le réglage de l'article ; le learning rate compte plus que le nombre de neurones.

## Partie 3 — Méthode de Taguchi (Ramez)

Dans `IANN_optimisation.ipynb`, sections 3.1 à 3.6 :

| Étape | Ce qui est fait | Résultat |
| --- | --- | --- |
| 3.1 Principe | Plan orthogonal, effets principaux, rapport S/N | Le tableau de l'article n'est pas un plan de Taguchi |
| 3.2 Plan L9 | 4 facteurs × 3 niveaux | 9 essais au lieu de 81 |
| 3.3 Essais | Chaque essai répété sur 5 graines, score de validation | Meilleur essai : 97,65 % |
| 3.4 Effets principaux | Moyenne du S/N par niveau | 10 neurones, sigmoïde, learning rate 0,001, alpha 0,0001 |
| 3.5 Confirmation | Taguchi vs article vs pire essai L9 | Même accuracy que l'article (97,65 %), AUC 0,9968 contre 0,9971 |
| 3.6 Synthèse | Réglage conservé pour la suite | `TAGUCHI_NEURONES`, `TAGUCHI_ACTIVATION`, `TAGUCHI_LR`, `TAGUCHI_ALPHA`, `ann_taguchi` |

À retenir : Taguchi retrouve le niveau de l'article avec 45 entraînements au lieu de 66 ; 10 et 15 neurones sont équivalents en accuracy sur la validation.

## Partie 4 — Autres modèles : SVM et KNN (Zied)

Dans `IANN_optimisation.ipynb`, sections 4.1 à 4.3 (sur les mêmes splits standardisés `70/15/15`) :

| Étape | Ce qui est fait | Résultat |
| --- | --- | --- |
| 4.1 SVM | Grid search `linear` (`C`) et `rbf` (`C`, `gamma`) | Meilleur : `linear`, `C=0.1` → Val **97,65 %**, Test **98,84 %** (F1 `98,41 %`, Recall `96,88 %`) |
| 4.2 KNN | Grid search `k` (1 à 30), `weights` (`uniform`/`distance`), `metric` (`euclidean`/`manhattan`) | Meilleur : `k=3`, `uniform`, `euclidean` → Val **96,47 %**, Test **95,35 %** (F1 `93,33 %`, Recall `87,50 %`) |
| 4.3 Synthèse | Tableau comparatif exporté pour la partie 5 | `best_svm`, `best_knn`, `resultats_svm_knn` |

À retenir : le SVM linéaire (`C=0.1`) atteint **98,84 %** en test (1 seul faux négatif sur 32 cas malins, 0 faux positif), surpassant KNN (`95,35 %`, 4 faux négatifs).
