# Classification du cancer du sein (WDBC) — reproduction partielle et critique de Rahman et al. (2021)

Ce dépôt reprend de façon **partielle et critique** l'article :

> Rahman, M. A., Muniyandi, R. C., Albashish, D., Rahman, M. M. & Usman, O. L. (2021). *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer*. PeerJ Computer Science, 7:e344. <https://pmc.ncbi.nlm.nih.gov/articles/PMC7924699/>

Le jeu de données est **Breast Cancer Wisconsin (Diagnostic)** (`wdbc.data`) : 569 observations, 30 variables explicatives, 357 cas bénins et 212 cas malins.

> **Document de référence.** Le fichier **`IANN_optimisation.ipynb`** est le document exécuté qui fait foi. `rapport.md` en est la rédaction détaillée et `resultats_comparaison.csv` est le tableau final exporté par la partie 5. Les trois fichiers décrivent le même protocole : **un découpage stratifié unique 70/15/15 (`SEED = 42`)**. Il n'existe pas d'autre notebook (`MACHINEL.ipynb`, `IANN_optimisation_complete.ipynb`) ni d'autre fichier de résultats (`resultats_evaluation_finale.csv`) dans ce dépôt.

## Fichiers

| Fichier | Contenu |
| --- | --- |
| `IANN_optimisation.ipynb` | Notebook exécuté : parties 1 à 5 et conclusion (document de référence) |
| `rapport.md` | Rapport détaillé en français, aligné sur le notebook |
| `resultats_comparaison.csv` | tableau final exporté par la partie 5 : 6 modèles × métriques validation et test |
| `wdbc.data`, `wdbc.names` | données et documentation d'origine |
| `README.md` | ce résumé |

## Ce que l'article a fait et ce que nous avons fait

| Étape | Article (Rahman et al., 2021) | Notre travail |
| --- | --- | --- |
| Données | WDBC, 569 observations, 30 variables, 2 classes | Même jeu, même tâche binaire `B = 0` / `M = 1`, `id` exclu |
| Exploration | Non détaillée | Audit complet : 0 manquant, 0 doublon, 357/212, 608 valeurs atypiques (IQR) conservées, corrélations, colinéarité, recouvrement des classes |
| Prétraitement | Non décrit | `StandardScaler` appris sur le train seul, puis appliqué à la validation et au test |
| Modèle | MATLAB `patternnet`, 1 couche cachée sigmoïde, sortie softmax à 2 neurones | scikit-learn `MLPClassifier`, 1 couche cachée sigmoïde, sortie logistique à 1 neurone |
| Architecture de référence | 15 neurones cachés | 15 neurones cachés (`ANN initial`, 481 paramètres) |
| Optimisation | balayage 10–20 neurones sur 4 partitions (50/25/25, 60/20/20, 70/15/15, 80/10/10), présenté comme un plan Taguchi `L21(2^20)` | grid search de 66 réglages sur la validation (partie 2), puis vrai plan orthogonal **L9(3^4)** à 4 facteurs × 3 niveaux × 5 graines (partie 3) |
| Découpage | 4 partitions explorées, 70/15/15 retenu | **un seul** découpage stratifié 70/15/15 (`SEED = 42`) : 398 / 85 / 86 observations |
| Évaluation | **30 exécutions** sur un même découpage → 98,8 % ; validation croisée 10-fold annoncée → 98,7 % | **une exécution par modèle** sur un test commun de 86 observations ; 5 plis internes sur le train uniquement pour régler Random Forest et XGBoost |
| Comparaison | 7 classifieurs avec des scores pris dans la littérature | 4 classifieurs **réentraînés** sur le même découpage (SVM, KNN, Random Forest, XGBoost) |
| Métriques | accuracy surtout | accuracy, précision, rappel malin, spécificité, F1, AUC, matrices de confusion, intervalles de Wilson |

### Reproduit, adapté, omis, corrigé

- **Reproduit :** WDBC, tâche binaire, proportions 70/15/15, famille du réseau à une couche cachée sigmoïde, idée du réseau de référence à 15 neurones et du balayage 10–20 neurones.
- **Adapté :** Python/scikit-learn, sortie logistique unique, optimisation Adam, standardisation sans fuite du test (pas de `Pipeline` complet ; CV interne de RF/XGBoost sur le train déjà standardisé), grid search, plan L9 réel, classifieurs réentraînés sur le même test, métriques par classe.
- **Omis (présent dans l'article, pas exécuté ici) :** les 4 partitions de sélection, les **30 exécutions**, la **validation croisée 10-fold**, la comparaison à 7 classifieurs issus de la littérature.
- **Corrigé :** le tableau publié comme plan `L21(2^20)` (Tableau 1 de l'article) est une matrice 21 × 20 de type one-hot (chaque ligne n'active qu'une seule colonne, avec un seul « 1 » par ligne) ; ce n'est pas un plan orthogonal multi-facteurs. Le Tableau 2 est un simple balayage du nombre de neurones sur 4 partitions. Notre partie 3 applique, elle, un **vrai plan L9(3^4)**.

**Conséquence :** le chiffre de **98,8 %** de l'article n'est **pas reproduit à l'identique**. Notre travail ne prétend pas avoir exécuté le protocole complet de l'article ; il compare des modèles sur un découpage commun unique et documente les limites de ce choix.

## Résultats exécutés (un découpage, `SEED = 42`)

Découpage stratifié : 398 observations en entraînement (250 bénins / 148 malins), 85 en validation (53 / 32), 86 en test (54 / 32).

### Partie 2 — Réseau de neurones (Asala)

- ANN initial : 15 neurones cachés, sigmoïde, learning rate 0,001 → **97,65 % d'accuracy en validation** (2 cancers manqués sur 85), **100 % en test** (86/86).
- 489 epochs, perte de 0,796 à 0,071 ; early stopping : 39 epochs, même accuracy de validation.
- Grid search : 66 configurations (10–20 neurones × logistic/relu/tanh × learning rate 0,001/0,01) réglées sur la validation.

### Partie 3 — Méthode de Taguchi (Ramez)

- Plan **L9(3^4)** : neurones (10/15/20), activation (sigmoïde/relu/tanh), learning rate (0,001/0,005/0,01), alpha L2 (0,0001/0,001/0,01), chaque essai répété sur 5 graines (45 entraînements).
- Réglage retenu : **10 neurones**, sigmoïde, learning rate 0,001, alpha 0,0001 → **97,65 % en validation**, **100 % en test**, **321 paramètres** contre 481 pour l'ANN initial (−33,3 %).
- Le réglage Taguchi et l'ANN initial ont la même accuracy et le même rappel de validation. L'AUC de validation diffère très peu : 0,9965 contre 0,9976 (écart 0,0011), ce qui ne démontre aucune supériorité.

### Partie 4 — Autres modèles (Zied : SVM, KNN ; Emna : Random Forest, XGBoost)

| Modèle | Réglages retenus sur la validation | Accuracy validation | Accuracy test |
| --- | --- | ---: | ---: |
| SVM | `linear`, `C = 0.1` | 97,65 % | 98,84 % (1 FN) |
| KNN | `k = 3`, `uniform`, `euclidean` | 96,47 % | 95,35 % (4 FN) |
| Random Forest | 300 arbres, profondeur libre, `sqrt` | 96,47 % | 98,84 % (1 FN) |
| XGBoost | 300 arbres, profondeur 5, learning rate 0,05 | 97,65 % | 98,84 % (1 FN) |

### Partie 5 — Évaluation et comparaison (Nouha)

| Modèle | Accuracy test | Rappel malin | Spécificité | F1 test | AUC test | FN / FP |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ANN initial (15) | **100 %** | 100 % | 100 % | 100 % | 1,0000 | 0 / 0 |
| ANN Taguchi (10) | **100 %** | 100 % | 100 % | 100 % | 1,0000 | 0 / 0 |
| SVM | 98,84 % | 96,88 % | 100 % | 98,41 % | 1,0000 | 1 / 0 |
| KNN | 95,35 % | 87,50 % | 100 % | 93,33 % | 0,9988 | 4 / 0 |
| Random Forest | 98,84 % | 96,88 % | 100 % | 98,41 % | 0,9988 | 1 / 0 |
| XGBoost | 98,84 % | 96,88 % | 100 % | 98,41 % | 1,0000 | 1 / 0 |

**Incertitude sur ces chiffres :** sur 86 observations, 100 % d'accuracy (86/86) correspond à un intervalle de Wilson 95 % de **[95,72 % ; 100 %]** ; la sensibilité 32/32 donne **[89,28 % ; 100 %]** et la spécificité 54/54 **[93,36 % ; 100 %]**. Une seule erreur supplémentaire ferait baisser l'accuracy de 1,16 point et un cancer manqué ferait baisser le rappel de 3,12 points.

## Questions méthodologiques et réponses

### 1. Où sont les 30 découpages, la validation croisée 10-fold et l'ensemble de vote ?

**Ils n'existent nulle part dans le notebook.** Aucun code ni résultat de cette version n'exécute 30 découpages aléatoires, une validation croisée 10-fold répétée, 31 modèles candidats, une régression logistique de référence ou un ensemble de vote. Les anciens chiffres du README (moyenne 95,81 %, ensemble 98,45 % ± 1,47 %, etc.) ne correspondent à aucune sortie du dépôt et ont été retirés. Les 30 exécutions et la validation croisée 10-fold sont des éléments **annoncés par l'article** que nous ne reproduisons pas ; ils sont listés comme omissions en section 1.2 et comme limites en partie 5.

### 2. Quel document fait foi ?

`IANN_optimisation.ipynb` (exécuté de bout en bout, `SEED = 42`) et le CSV qu'il exporte, `resultats_comparaison.csv`. `rapport.md`, `README.md` et le notebook décrivent désormais le même protocole et les mêmes résultats. Les références à `MACHINEL.ipynb`, `IANN_optimisation_complete.ipynb` et `resultats_evaluation_finale.csv` ont été supprimées.

### 3. Pourquoi l'ANN initial gagne-t-il face à l'ANN Taguchi si l'écart d'AUC est de 0,0011 ?

Parce que la règle de départage choisit le rappel, puis l'accuracy, puis l'AUC. Les deux ANN sont ex æquo sur les deux premiers critères (97,65 % d'accuracy et 93,75 % de rappel en validation) ; l'ANN initial l'emporte donc sur un écart d'AUC de **0,0011** (0,9976 contre 0,9965) mesuré sur **85 observations de validation**. Cet écart est trop petit pour démontrer une supériorité : c'est une convention de tri, pas une preuve. Si l'objectif est la compacité, l'ANN Taguchi est une alternative plus légère (321 paramètres contre 481) à performance observée égale.

### 4. Comment les ex æquo sont-ils départagés ?

La règle de sélection sur la validation est fixée dans le notebook : **rappel malin, puis accuracy, puis AUC**, puis la taille du réseau pour les ANN. Plusieurs configurations obtiennent le même score sur la validation (par exemple 97,65 % dans la grille de 66 réglages, ou 96,47 % pour de nombreux `k` de KNN). À égalité stricte, le notebook conserve la configuration qui arrive en tête dans l'ordre d'énumération de la grille. C'est une convention pratique, pas une preuve que ce réglage soit unique ou optimal. Le cas KNN le montre : `k = 3` retenu sur la validation avec 96,47 % obtient seulement 87,50 % de rappel sur le test. Ces choix sont donc à considérer comme des candidats, pas comme des optima démontrés.

### 5. Y a-t-il une fuite de données ? Un `Pipeline` est-il utilisé ?

Le `StandardScaler` est ajusté sur le train **seul** (`X_train`), puis appliqué à la validation et au test : ces deux ensembles n'influencent ni la moyenne ni l'écart-type, donc la standardisation est **sans fuite du test**. Le notebook vérifie l'équivalence avec un `Pipeline`, mais **aucun modèle n'est enveloppé dans un `Pipeline` complet** : ils reçoivent directement les matrices déjà standardisées. L'isolation par pli n'est pas réalisée pour la validation croisée interne à 5 plis de Random Forest et XGBoost, qui s'exécute sur le train déjà standardisé : les plis partagent le même scaler (sans effet pratique pour des arbres insensibles à l'échelle, mais ce n'est pas un pipeline strict). L'ANN, le SVM et le KNN sont réglés sur la validation unique, sans pli interne. Enfin, le test a déjà été consulté en partie 4 pour SVM, KNN, Random Forest et XGBoost : la comparaison finale de la partie 5 est donc **descriptive**, pas une validation indépendante.

### 6. Que vaut un score de 100 % sur 86 observations ?

Avec 86 observations (54 bénignes, 32 malignes), 86/86 donne un intervalle de Wilson 95 % de **[95,72 % ; 100 %]** ; la sensibilité 32/32 et la spécificité 54/54 ont des intervalles respectifs de **[89,28 % ; 100 %]** et **[93,36 % ; 100 %]**. Un seul cancer manqué ferait chuter le rappel de 3,12 points. De plus, ce score provient d'un **découpage unique** et d'une **exécution unique** : il ne mesure ni la variabilité entre découpages ni la robustesse. Un 100 % sur ce test ne démontre pas une supériorité statistique ni une généralisation parfaite ; il faudrait des partitions indépendantes, idéalement externes, et une validation imbriquée.

### 7. Le plan `L21(2^20)` de l'article est-il vraiment un plan de Taguchi ?

Non, tel que publié. Dans l'article (Tableau 1), le prétendu plan `L21(2^20)` est une matrice 21 lignes × 20 colonnes de type one-hot : chaque ligne ne contient qu'un seul « 1 » et vingt « 0 » ; il n'y a ni équilibre orthogonal entre plusieurs facteurs, ni calcul de rapport signal/bruit, ni effets principaux, ni essai de confirmation. Le Tableau 2 est un balayage du nombre de neurones de 10 à 20 sur quatre partitions (50/25/25, 60/20/20, 70/15/15, 80/10/10), avec 15 neurones retenus. Notre partie 3 critique ce point et applique un vrai plan **L9(3^4)** à quatre facteurs (neurones, activation, learning rate, alpha) et neuf essais répétés sur cinq graines, avec calcul du S/N, effets principaux et confirmation.

## Limites principales

- Un seul découpage 70/15/15 et une seule exécution par modèle : la variabilité entre découpages n'est pas mesurée.
- Test de 86 observations : largeurs d'intervalle importantes ; le test a déjà servi en partie 4 pour quatre modèles.
- Les 4 partitions, les 30 exécutions et la validation croisée 10-fold de l'article ne sont pas reproduites.
- La validation croisée interne de Random Forest et XGBoost n'utilise pas de `Pipeline` par pli ; le scaler est partagé sur le train.
- Le plan L9 mesure la variabilité d'initialisation à découpage fixe, pas la stabilité sur de nouveaux échantillons.
- Aucune validation externe, aucune calibration de probabilités ni analyse de seuil clinique : ce travail est une étude académique, pas un système de diagnostic validé.

## Reproductibilité

- Environnement observé : Python 3.12, scikit-learn 1.8.0, XGBoost 3.5.0, NumPy 2.3.5 ; graine `SEED = 42`.
- Exécuter `IANN_optimisation.ipynb` de la première à la dernière cellule : la partie 5 réexporte `resultats_comparaison.csv` (encodage `utf-8-sig`).
- Le CSV contient les métriques de validation et de test des six modèles ; il correspond exactement au tableau affiché en partie 5.
