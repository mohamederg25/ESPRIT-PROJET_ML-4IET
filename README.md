# Classification du cancer du sein (WDBC) — reproduction partielle et critique de Rahman et al. (2021)

Ce dépôt reprend de façon **partielle et critique** l'article :

> Rahman, M. A., Muniyandi, R. C., Albashish, D., Rahman, M. M. & Usman, O. L. (2021). *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer*. PeerJ Computer Science, 7:e344. <https://pmc.ncbi.nlm.nih.gov/articles/PMC7924699/>

Le jeu de données est **Breast Cancer Wisconsin (Diagnostic)** (`wdbc.data`) : 569 observations, 30 variables explicatives, 357 cas bénins et 212 cas malins.

## Fichiers et document de référence

| Fichier | Contenu |
| --- | --- |
| `IANN_optimisation.ipynb` | Notebook complet : parties 1–5, graphiques et conclusion |
| `rapport.md` | Rapport détaillé, aligné sur le protocole exécuté |
| `resultats_comparaison.csv` | Résultats moyens et écarts-types (9 configurations) |
| `resultats_par_execution.csv` | 270 évaluations individuelles (30 par configuration) |
| `wdbc.data`, `wdbc.names` | Données originales et documentation |

## Ce que l'article a fait et ce que nous avons fait

L'article rapporte 30 simulations (98,8 % d'accuracy), une CV 10-fold annoncée (98,7 %) et une comparaison avec sept méthodes de la littérature. Notre reproduction est partielle et critique : les parties 2–4 explorent les modèles sur un découpage de référence (graine 42), puis la partie 5 réentraîne neuf configurations sur **30 partitions stratifiées 70/15/15 (graines 42–71)**. Chaque partition contenant 398 train, 85 validation et 86 test, les modèles partagent les mêmes ensembles. Le scaler est appris sur le train de chaque exécution. Les configurations sont fixées avant la boucle et ne sont pas retouchées après les tests.

Les sept classifieurs locaux sont SVM, KNN, Random Forest, XGBoost, régression logistique, arbre de décision et Naive Bayes. Les sept méthodes publiées sont rapportées séparément ; les méthodes hybrides de la littérature ne sont pas réimplémentées à l'identique. La CV 10-fold et les quatre proportions de sélection de l'article ne sont pas reproduites.

## Répartition du travail

- Partie 1 — Problématique, article, exploration et préparation : audit WDBC, chargement portable, encodage B/M et standardisation.
- Partie 2 (Asala) — ANN de référence (15 neurones, 481 paramètres), réglage sur la validation, early stopping.
- Partie 3 (Ramez) — plan L9(3^4), quatre facteurs à trois niveaux, cinq graines par essai, réseau compact à 10 neurones et 321 paramètres.
- Partie 4 (Zied et Emna) — SVM, KNN, Random Forest, XGBoost, complétés par les trois nouveaux classifieurs.
- Partie 5 (Nouha) — comparaison des neuf configurations, 270 entraînements, métriques, courbes ROC, matrices de confusion moyennes et conclusion.

## Résultats exécutés — 30 tests par configuration

| Modèle | Accuracy moyenne (%) | Écart-type (points) | Recall moyen (%) | F1 moyen (%) | AUC moyenne |
| --- | ---: | ---: | ---: | ---: | ---: |
| ANN Taguchi (10) | 98.10 | 1.57 | 96.56 | 97.41 | 0.9964 |
| ANN initial (15) | 98.06 | 1.63 | 96.56 | 97.36 | 0.9959 |
| SVM | 98.02 | 1.34 | 96.15 | 97.30 | 0.9961 |
| Régression logistique | 97.87 | 1.50 | 96.15 | 97.09 | 0.9956 |
| XGBoost | 96.67 | 1.92 | 95.00 | 95.50 | 0.9941 |
| KNN | 96.51 | 1.98 | 92.29 | 95.12 | 0.9832 |
| Random Forest | 96.16 | 1.91 | 94.79 | 94.84 | 0.9909 |
| Arbre de décision | 93.99 | 2.03 | 92.29 | 91.98 | 0.9391 |
| Naive Bayes | 93.68 | 2.20 | 90.31 | 91.39 | 0.9882 |

**Résultat :** l'ANN Taguchi atteint 98,10 % d'accuracy moyenne contre 98,06 % pour l'ANN initial, avec 33,3 % de paramètres en moins. Le SVM arrive premier selon le classement de validation. Le score de 100 % de la graine 42 n'est qu'un résultat isolé.

## Questions méthodologiques — réponses synthétiques

1. **Pourquoi 30 exécutions ?** Pour mesurer la variabilité liée au découpage et à l'initialisation, plutôt que présenter le seul score de 100 % de la graine 42. Chaque modèle est réentraîné 30 fois. Les quatre proportions de sélection, la CV 10-fold de l'article et l'ensemble de vote ne sont pas reproduits.
2. **Quel document fait foi ?** Le notebook `IANN_optimisation.ipynb`, le CSV détaillé `resultats_par_execution.csv` (270 lignes) et la synthèse `resultats_comparaison.csv` (9 lignes).
3. **Quel est le meilleur modèle ?** Taguchi a la meilleure accuracy moyenne de test (98,10 %), l'ANN initial 98,06 %. Les deux ont le même rappel moyen (96,56 %). Le SVM arrive premier sur la validation moyenne selon la règle prédéfinie ; aucune différence faible ne prouve une supériorité statistique.
4. **Comment départager ?** Rappel moyen de validation, puis accuracy et AUC moyennes de validation. Les écarts entre les tests sont descriptifs.
5. **Y a-t-il une fuite ?** Le scaler est ajusté sur le train de chaque partition. Les plis internes exploratoires RF/XGBoost exploitent le train déjà standardisé ; les réglages ont été choisis sur WDBC. Une validation imbriquée serait nécessaire pour une estimation indépendante de la sélection.
6. **Que vaut 100 % sur 86 observations ?** Ce score isolé de la graine 42 ne décrit pas la robustesse. Les 30 résultats moyens, dispersion et courbes sont fournis ; les partitions se chevauchent.
7. **Pourquoi L9 ?** Le plan de Taguchi L9 à quatre facteurs et trois niveaux permet de calculer les effets principaux et le rapport signal/bruit, contrairement au simple balayage du nombre de neurones. Les cinq graines par essai Taguchi sont distinctes des 30 partitions d'évaluation finale.

## Reproductibilité

Placer `wdbc.data` et `wdbc.names` dans le dossier du notebook. Une copie exacte du dataset est intégrée comme secours si le fichier n'est pas trouvé. Installer les dépendances si nécessaire :

```bash
python -m pip install numpy pandas scikit-learn matplotlib seaborn xgboost joblib threadpoolctl ipython
```

Dans Jupyter, redémarrer le kernel puis exécuter toutes les cellules. Les 30 partitions sont réentraînées ; cela peut prendre plusieurs minutes. Régler `N_JOBS = 1` si la machine manque de ressources. Les résultats préenregistrés ont été calculés avec Python 3.12, scikit-learn 1.8.0 et XGBoost 3.5.0 ; des écarts mineurs peuvent apparaître avec d'autres versions.
