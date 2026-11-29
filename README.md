# Classification des tumeurs du sein par réseau de neurones (ANN)

Projet 1 du module Machine Learning avancé : construire, régler et évaluer un réseau de neurones artificiels qui classe une tumeur du sein en **bénigne** ou **maligne**, à partir du dataset Wisconsin Diagnostic Breast Cancer (WDBC), puis comparer les résultats avec l'article de référence.

**Article de référence :** Rahman, M. A., Muniyandi, R. C., Albashish, D., Rahman, M. M., & Usman, O. L. (2021). *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer.* PeerJ Computer Science, 7, e344. https://doi.org/10.7717/peerj-cs.344

## Lancer le projet

```bash
pip install -r requirements.txt
python projet_ann.py
```

Durée : environ 1 minute. Les résultats sont reproductibles grâce à la graine `SEED = 42`.

## Contenu

```
projet_ann_wdbc/
├── projet_ann.py        code complet, à lire de haut en bas (12 parties + 2 bonus)
├── requirements.txt     bibliothèques nécessaires
├── figures/             13 figures générées par le code
└── resultats/           tableaux CSV (tuning, comparaison, importance)
```

## Les 12 parties du code

| Partie | Ce qu'elle fait |
|---|---|
| 1. Charger | WDBC : 569 tumeurs, 30 variables, 357 bénignes / 212 malignes, aucune valeur manquante |
| 2. Explorer | Répartition des classes, boxplots bénigne vs maligne, corrélations |
| 3. Découper | 70 % train / 15 % validation / 15 % test, stratifié (comme l'article) |
| 4. Standardiser | Moyenne 0, écart-type 1 ; le scaler apprend sur le train seulement |
| 5. ANN de base | 30 entrées → 15 neurones (sigmoïde) → 1 sortie |
| 6. Tuning | 66 réglages (10 à 20 neurones × 3 activations × 2 learning rates) jugés sur la validation |
| 7. Évaluation | Accuracy, precision, recall, F1, ROC-AUC, matrice de confusion, courbe du coût |
| 8. Robustesse | 30 exécutions avec des découpages différents (comme l'article) |
| 9. Comparaison | 7 modèles sur les mêmes 10 folds (validation croisée) |
| 10. Seuil | Effet du seuil de décision sur les cancers manqués |
| 11. Importance | Variables les plus utiles à l'ANN (permutation) |
| 12. ACP | Les 569 tumeurs en 2 dimensions |
| 13. Bonus | L'ANN donne sa décision pour 5 patientes du test |
| 14. Bonus | Early stopping : comparaison avec l'ANN normal |

## Résultats principaux

| Mesure | Notre ANN | Article |
|---|---|---|
| Configuration retenue | 15 neurones, sigmoïde, learning rate 0,001 | 15 neurones, sigmoïde |
| Test unique (86 tumeurs) | 100 % accuracy, 0 erreur | 98,8 % |
| 30 exécutions | 97,21 % ± 1,49 (recall 94,90 % ± 3,17) | 98,8 % (moyenne de 30) |
| Validation croisée 10-fold | 97,37 % ± 2,39 (recall 95,26 %) | 98,7 % |

Comparaison en validation croisée 10-fold (mêmes folds pour tous) :

| Modèle | Accuracy | Recall | ROC-AUC |
|---|---|---|---|
| SVM | 97,54 % | 96,21 % | 0,996 |
| Régression logistique | 97,54 % | 95,26 % | 0,995 |
| **ANN** | **97,37 %** | **95,26 %** | **0,995** |
| KNN (k = 5) | 97,01 % | 92,90 % | 0,987 |
| Gradient Boosting | 96,14 % | 93,38 % | 0,993 |
| Random Forest | 95,61 % | 93,35 % | 0,989 |
| Arbre de décision | 92,62 % | 89,61 % | 0,920 |

## Ce que montrent les résultats

- **Le 100 % sur le test vient d'un découpage favorable.** Le test ne contient que 86 tumeurs (une erreur = 1,2 point). Sur 30 découpages différents, l'accuracy moyenne est de 97,2 %. C'est ce chiffre, et celui de la validation croisée, qui décrivent le vrai niveau du modèle.
- **Le learning rate compte plus que le nombre de neurones.** Avec la sigmoïde et un learning rate de 0,001, toutes les tailles de 10 à 20 neurones donnent la même accuracy de validation (97,65 %). 15 neurones est retenu pour sa meilleure AUC, ce qui rejoint le choix de l'article.
- **L'ANN est au niveau des meilleurs modèles**, à égalité avec le SVM et la régression logistique : les écarts (moins de 0,2 point) sont bien inférieurs à l'écart-type (environ 2 points). Les classes sont presque séparables, comme le montre l'ACP (PC1 + PC2 = 63,2 % de l'information).
- **Les variables « worst » sont les plus importantes** (texture, symétrie, lissage, concavité, rayon).
- **L'early stopping n'aide pas ici.** L'ANN s'arrête après 39 epochs au lieu de 489, mais l'accuracy 10-fold baisse de 97,37 % à 94,38 % : le modèle ne sur-apprend pas, et la petite partie gardée pour la surveillance (environ 60 tumeurs) arrête l'apprentissage trop tôt.
- **Le seuil de décision réduit les cancers manqués.** En passant de 0,5 à 0,3, les faux négatifs baissent de 10 à 7 sur 569 tumeurs, au prix de 12 fausses alertes au lieu de 5. En diagnostic, ce compromis est souvent préférable.

## Limites

- Dataset petit (569 tumeurs) et issu d'un seul centre.
- Une seule couche cachée testée ; recherche par grille plutôt que par plan de Taguchi.
- Recall moyen d'environ 95 % : environ 10 cancers sur 212 restent manqués au seuil 0,5.

## Sources

- Dataset : Wolberg, W., Mangasarian, O., Street, N., & Street, W. (1993). Breast Cancer Wisconsin (Diagnostic). UCI Machine Learning Repository. https://doi.org/10.24432/C5DW2B
- Documentation scikit-learn : https://scikit-learn.org
