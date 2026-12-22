# Rapport — Classification du cancer du sein (WDBC)

## 1. Problématique & article

### 1.1 Contexte et problème

Le cancer du sein est l'une des principales causes de mortalité chez la femme. Le diagnostic repose sur l'examen cytologique d'une ponction à l'aiguille fine (FNA) d'une masse mammaire, dont l'image numérisée permet d'extraire des mesures quantitatives des noyaux cellulaires. L'objectif de ce travail est **la classification binaire automatique d'une tumeur en bénigne ou maligne** à partir de ces mesures, afin d'assister le praticien et de réduire la part d'erreur liée à l'appréciation visuelle.

L'enjeu n'est pas seulement d'atteindre un score élevé, mais d'obtenir une **estimation honnête et reproductible** de la performance : en contexte médical, une erreur n'est pas symétrique. Un **faux négatif** (tumeur maligne classée bénigne) peut retarder une prise en charge, alors qu'un faux positif entraîne un examen complémentaire. Un modèle qui n'affiche un bon score que sur un découpage favorable n'est pas utilisable.

### 1.2 Article de référence

> Md Akizur Rahman, Ravie Chandren Muniyandi, Dheeb Albashish, Md Mokhlesur Rahman, Opeyemi Lateef Usman. *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer.* PeerJ Computer Science, 7:e344, 2021. DOI : 10.7717/peerj-cs.344 — PMCID : PMC7924699.

**Données utilisées par l'article :** Breast Cancer Wisconsin (Diagnostic), WDBC, UCI Machine Learning Repository — 569 échantillons, 30 variables explicatives réelles, 2 classes (357 bénins, 212 malins), aucune valeur manquante.

**Méthode proposée par l'article :**

| Étape | Choix de l'article |
| --- | --- |
| Modèle | Réseau de neurones (ANN) à 1 couche cachée, activation sigmoïde, sortie softmax (`patternnet` sous MATLAB) |
| Choix de l'architecture | Méthode Taguchi : balayage de 10 à 20 neurones cachés sur 4 partitions (50/25/25, 60/20/20, 70/15/15, 80/10/10) ; 15 neurones retenus |
| Partition finale | 70 % apprentissage / 15 % validation / 15 % test |
| Protocole d'évaluation | 30 exécutions sur le même découpage, puis validation croisée 10-fold |
| Résultats annoncés | **98,80 %** d'accuracy (30 runs) et **98,7 %** (10-fold CV) |
| Comparaison | 7 classifieurs existants (KNN, Naive Bayes, SVM, etc.) avec des scores repris de la littérature |

**Ce que l'article démontre :** l'article illustre l'intérêt de choisir le nombre de neurones cachés d'un ANN par un plan d'expériences (Taguchi) plutôt qu'au hasard, et rapporte une accuracy record de 98,8 % sur WDBC.

**Limites et points à vérifier (à l'origine de notre démarche) :**

1. **Résultat dépendant d'un découpage unique.** Le 98,8 % est la moyenne de 30 runs sur *un seul* découpage 70/15/15, choisi après le balayage Taguchi. Un découpage favorable peut surestimer la performance de généralisation ; la validation croisée 10-fold annoncée n'est pas détaillée (plis, moyenne, écart-type).
2. **Prétraitement non documenté.** Les échelles des variables diffèrent de plusieurs ordres de grandeur (`area_mean` : 143,5 à 2 501 ; `smoothness_mean` : 0,05 à 0,16). L'article ne décrit ni standardisation, ni gestion de la fuite de données, ce qui rend la reproduction incertaine.
3. **Choix de modèle optimiste.** Nombre de neurones et partition sont sélectionnés sur les mêmes données que celles servant à l'évaluation, sans validation imbriquée ni intervalle de confiance.
4. **Comparaison avec d'autres classifieurs peu équitable.** Les scores des 7 méthodes de comparaison proviennent d'articles antérieurs, avec des protocoles et des prétraitements différents ; ils ne sont pas réévalués sur le même découpage.
5. **Métrique unique.** L'article met en avant l'accuracy, sans sensibilité, spécificité, F1 ni AUC, alors que la détection des cas malins (sensibilité) est prioritaire cliniquement.
6. **Terminologie et cadre.** L'article parle de tumeurs « normales » là où le dataset distingue bénin/malin, et l'évaluation reste une validation interne sur données académiques, sans validation externe.

### 1.3 Vérification préalable : un modèle simple suffit-il ?

Avant de mobiliser un réseau de neurones, il faut vérifier qu'une règle simple ne résout pas le problème. L'EDA montre que les classes se séparent largement sur quelques variables (`concave_points_worst`, `perimeter_worst`, `radius_worst`, etc.) mais avec **un chevauchement partiel** : une règle fondée sur une seule variable (seuil sur `radius_mean` ou `perimeter_worst`) ne suffirait pas à obtenir une sensibilité et une spécificité élevées. Une régression logistique régularisée sur les 30 variables constitue donc le **baseline** naturel : simple, interprétable, et évalué avec le même protocole que l'ANN. L'ANN et l'ensemble optimisé ne seront retenus que s'ils apportent un gain stable par rapport à ce baseline.

### 1.4 Question de recherche et hypothèses

**Question principale :** le résultat de 98,8 % annoncé par l'article est-il reproductible avec un protocole d'évaluation rigoureux, et peut-on faire mieux de manière stable ?

**Sous-questions :**

- **Q1 (reproduction).** En reproduisant l'ANN à 15 neurones (1 couche cachée, sigmoïde, entropie croisée) avec standardisation sans fuite, quelle performance obtient-on sur 30 découpages 70/15/15 et en validation croisée 10-fold ?
- **Q2 (stabilité).** Le nombre de neurones optimal est-il stable d'une graine/d'un découpage à l'autre ?
- **Q3 (comparaison équitable).** À protocole identique (même validation croisée stratifiée), quels classifieurs classiques battent ou égalent l'ANN ?
- **Q4 (optimisation).** Une sélection de modèles par validation croisée répétée et un ensemble (vote souple) améliorent-ils la performance et sa stabilité ?

**Hypothèses :**

- H1 : le 98,8 % de l'article correspond à un découpage favorable ; la moyenne sur plusieurs découpages et la validation croisée seront nettement inférieures (ordre de 95–97 %).
- H2 : le nombre optimal de neurones cachés varie selon la graine ; 15 n'est pas un optimum robuste.
- H3 : un modèle régularisé ou un ensemble (SVM + ANN baggé + Random Forest + KNN) obtient une performance supérieure et plus stable que l'ANN seul, sans fuite de données.

### 1.5 Métriques et budget d'erreur

| Métrique | Rôle | Cible / lecture |
| --- | --- | --- |
| **Accuracy** | Comparaison directe avec l'article | métrique principale de comparaison, mais non suffisante |
| **Sensibilité (rappel malin)** | Capacité à détecter les cancers | prioritaire : c'est la métrique des faux négatifs |
| **Spécificité** | Capacité à reconnaître les cas bénins | limite les faux positifs et examens inutiles |
| **F1-score** | Compromis précision/rappel sur la classe maligne | utile en cas de déséquilibre modéré |
| **AUC** | Pouvoir de discrimination indépendant du seuil | évalue le classement des probabilités |
| **Moyenne ± écart-type sur CV répétée** | Stabilité de l'estimation | conditionne le choix du modèle final |

**Budget d'erreur et comportement en cas de doute :** sur les 212 cas malins du dataset, un taux de sensibilité de 97 % correspond à environ 6 cancers manqués en validation croisée ; c'est le coût à minimiser en priorité. Le modèle ne doit donc pas être présenté comme un diagnostic autonome : en cas de probabilité intermédiaire ou de sortie incertaine, la règle de repli est **la revue systématique par un praticien** (et non une décision automatique). Toute mise en production réelle exigerait une validation externe, une calibration des probabilités et un seuil de décision choisi avec les cliniciens.

### 1.6 Démarche retenue et contributions

1. **Reproduction de l'article en Python** (scikit-learn `MLPClassifier`, même famille de modèle : 1 couche cachée, activation logistique, solveur `lbfgs`, entropie croisée), avec standardisation dans un pipeline.
2. **Taguchi rejoué avec 5 graines par nombre de neurones** (10 à 20) sur les 4 partitions, pour mesurer la stabilité du choix.
3. **30 découpages 70/15/15 aléatoires stratifiés** (au lieu d'un seul) : moyenne, écart-type, min, max.
4. **Validation croisée stratifiée 10-fold** pour l'ANN 15 neurones et pour les classifieurs classiques, tous évalués sur **le même découpage** avec les mêmes métriques (confusion, sensibilité, spécificité, F1, AUC).
5. **Optimisation** : sélection parmi 31 candidats par **10-fold stratifié répété 5 fois** (50 scores par modèle), incluant SVM, KNN, ANN régularisé/baggé, forêts, boosting, sélection de variables et ensembles par vote.
6. **Modèle final** : ensemble par vote souple (SVM C=3 + ANN baggé 16 neurones tanh + Random Forest 500 + KNN 7), dont les performances sont comparées à celles de l'article avec les limites du protocole clairement énoncées (sélection et évaluation sur la même CV répétée ; une estimation totalement indépendante nécessiterait une validation imbriquée ou un jeu de test externe).

---

## 2. Données et préparation

### 2.1 Source et nature des données

- **Jeu de données :** Breast Cancer Wisconsin (Diagnostic), WDBC, UCI Machine Learning Repository.
- **Créateurs :** W. H. Wolberg, W. N. Street, O. L. Mangasarian (University of Wisconsin, 1995).
- **Fichiers locaux :** `wdbc.data` (données brutes, sans en-tête) et `wdbc.names` (documentation).
- **Unité d'observation :** une masse mammaire d'une patiente, décrite par 30 variables calculées à partir d'une image numérisée de ponction à l'aiguille fine (FNA). Il n'y a pas de dimension temporelle ni de mesures répétées par patiente exploitées ici.
- **Valeurs :** toutes réelles, arrondies à 4 chiffres significatifs dans le fichier.

### 2.2 Schéma du fichier et contrat de données

Le fichier `wdbc.data` contient **569 lignes et 32 colonnes** sans ligne d'en-tête :

| Colonnes | Contenu | Type | Traitement |
| --- | --- | --- | --- |
| 1 | `id` | entier | **exclu** des variables explicatives (identifiant sans valeur prédictive, risque de mémorisation) |
| 2 | `diagnosis` | catégoriel `B` / `M` | **cible**, encodée `B` = 0, `M` = 1 |
| 3–32 | 30 variables explicatives | réels | **entrées du modèle** |

Les 30 variables explicatives croisent **10 caractéristiques morphologiques** avec **3 statistiques** :

| Caractéristique | Définition | Suffixes disponibles |
| --- | --- | --- |
| `radius` | rayon (moyenne des distances centre–contour) | `_mean`, `_se`, `_worst` |
| `texture` | écart-type des niveaux de gris | `_mean`, `_se`, `_worst` |
| `perimeter` | périmètre | `_mean`, `_se`, `_worst` |
| `area` | aire | `_mean`, `_se`, `_worst` |
| `smoothness` | variation locale des longueurs de rayon | `_mean`, `_se`, `_worst` |
| `compactness` | périmètre² / aire − 1 | `_mean`, `_se`, `_worst` |
| `concavity` | sévérité des portions concaves du contour | `_mean`, `_se`, `_worst` |
| `concave_points` | nombre de portions concaves du contour | `_mean`, `_se`, `_worst` |
| `symmetry` | symétrie | `_mean`, `_se`, `_worst` |
| `fractal_dimension` | approximation de la dimension fractale (« coastline » − 1) | `_mean`, `_se`, `_worst` |

- `_mean` : moyenne de la mesure sur l'image ; `_se` : erreur standard ; `_worst` : moyenne des trois plus grandes valeurs (pire cas).
- **Contrat d'entrée du modèle :** matrice `X` de forme `(n, 30)`, flottants, sans valeurs manquantes ; vecteur `y` de forme `(n,)` dans `{0, 1}` ; `id` jamais transmis au modèle.
- **Politique en cas de valeur manquante (si le fichier était mis à jour) :** aucune valeur manquante n'existe aujourd'hui ; en cas d'ajout futur, l'imputation (médiane + indicateur) devrait être apprise **dans le pipeline**, sur le pli d'entraînement uniquement. Un schéma ou type invalide doit faire échouer le chargement plutôt que produire une prédiction silencieuse.

### 2.3 Audit de qualité des données

Résultats vérifiés dans `MACHINEL.ipynb` (cellules exécutées) :

| Contrôle | Résultat |
| --- | --- |
| Dimensions | 569 observations × 32 colonnes |
| Variables explicatives | 30 numériques (`float64`), cible `object`, `id` entier |
| Valeurs manquantes | **0** (sur 569 × 32 = 18 208 cellules) |
| Lignes dupliquées (avec `id`) | **0** |
| Lignes dupliquées (hors `id`) | **0** |
| Identifiants uniques | oui (569/569) |
| Classes | **357 bénins (62,74 %)** / **212 malins (37,26 %)** — rapport 1,68:1 |
| Valeurs atypiques (IQR, 1,5×) | **608 / 17 070 (3,56 %)** sur **29 / 30 variables** |
| Variable sans outlier | `concave_points_worst` |

**Interprétation :**

- Les données sont **propres** : aucune imputation ni suppression de doublon n'est nécessaire. Le fichier peut être consommé directement après application du schéma de colonnes.
- Le **déséquilibre modéré** (37 % de malins) ne justifie pas de rééchantillonnage agressif, mais impose la **stratification** de tous les découpages et un reporting par classe (sensibilité, spécificité, F1, AUC).
- Les **valeurs atypiques sont conservées** : il s'agit de mesures réelles, souvent élevées sur les variables `_se` (`area_se` : 65 valeurs atypiques, `radius_se` et `perimeter_se` : 38 chacune) ou `area_worst` (35). Les supprimer reviendrait à retirer des cas cliniques potentiellement malins ou à forte variabilité, et fausserait l'estimation de performance. Leur effet est de toute façon atténué par la standardisation et la régularisation dans les modèles.

### 2.4 Analyse exploratoire : ce qu'il faut retenir

1. **Hétérogénéité des échelles.** `area_mean` varie de 143,5 à 2 501 (moyenne 654,9) tandis que `smoothness_mean` varie de 0,05 à 0,16. Sans normalisation, les variables d'aire domineraient les distances et les gradients. **La standardisation (`StandardScaler`) est donc obligatoire** pour les modèles linéaires, le SVM, le KNN et l'ANN.
2. **Associations avec le diagnostic.** Les corrélations (encodage `B` = 0, `M` = 1) les plus fortes sont :

   | Variable | r avec le diagnostic | Moyenne bénin | Moyenne malin |
   | --- | ---: | ---: | ---: |
   | `concave_points_worst` | 0,794 | 0,07 | 0,18 |
   | `perimeter_worst` | 0,783 | 87,01 | 141,37 |
   | `concave_points_mean` | 0,777 | 0,03 | 0,09 |
   | `radius_worst` | 0,776 | 13,38 | 21,13 |
   | `perimeter_mean` | 0,743 | 78,08 | 115,37 |
   | `area_worst` | 0,734 | 558,90 | 1 422,29 |

   Les cas malins présentent des noyaux plus grands et plus irréguliers. Il s'agit d'associations, pas de relations causales.
3. **Chevauchement et colinéarité.** Le nuage `radius_mean × texture_mean` montre un recouvrement partiel des classes : une seule variable ne suffit pas. Les variables géométriques (`radius`, `perimeter`, `area`) sont fortement corrélées entre elles ; c'est pourquoi des modèles régularisés et des ensembles sont pertinents.
4. **Aucune variable inutile manifeste.** Les corrélations les plus faibles avec la cible sont `texture_se` (−0,008), `symmetry_se` (−0,007) et `fractal_dimension_mean` (−0,013), mais elles peuvent contribuer en combinaison : elles sont conservées pour la reproduction et la comparaison avec l'article. Une sélection de variables est testée comme candidat d'optimisation.

### 2.5 Préparation des données et prévention de la fuite

Pipeline appliqué de façon identique dans `IANN_optimisation.ipynb` :

1. **Chargement avec schéma explicite** : `pd.read_csv("wdbc.data", header=None, names=columns)` ; vérification de la présence du fichier ; dimensions et répartition des classes affichées.
2. **Séparation cible / variables** : `X = df.drop(columns=["id", "diagnosis"])` (30 colonnes), `y = (df["diagnosis"] == "M").astype(int)` (`0` = bénin, `1` = malin). `id` n'entre jamais dans `X`.
3. **Standardisation dans un pipeline** :
   ```python
   make_pipeline(StandardScaler(), MLPClassifier(...))
   ```
   `StandardScaler` est ajusté **uniquement sur le pli d'entraînement** à chaque `fit`, puis appliqué au pli de validation/test. Il n'y a donc aucun centrage-réduction calculé sur l'ensemble des données avant découpage (pas de fuite de moyenne/variance).
4. **Stratification systématique** :
   - reproduction : `train_test_split(..., stratify=y, random_state=seed)` pour chaque découpage 70/15/15 (30 graines) ;
   - validation croisée : `StratifiedKFold(n_splits=10, shuffle=True, random_state=42)` ;
   - sélection de modèles : `RepeatedStratifiedKFold(n_splits=10, n_repeats=5, random_state=42)`.
5. **Reproductibilité** : graine fixée (`SEED = 42`), nombres de graines explicités, aucune opération aléatoire non contrôlée. Le notebook `IANN_optimisation.ipynb` est exécuté de bout en bout et produit `resultats_comparaison.csv`.
6. **Absence de prétraitement appris sur tout le dataset** : pas de sélection de variables ni de réduction de dimension ajustée avant la CV ; les candidats qui en utilisent (ex. `SelectKBest`) l'intègrent dans leur pipeline.
7. **Pas de suppression d'outliers, pas de rééchantillonnage** : décision justifiée en 2.3 ; la stratification suffit au déséquilibre modéré.

### 2.6 Conclusion de la préparation

Le jeu WDBC est **propre, complet et exploitable sans imputation** : 569 observations, 30 variables réelles, aucune valeur manquante ni doublon, déséquilibre modéré (62,74 % / 37,26 %). L'EDA met en évidence des échelles très hétérogènes et des associations fortes avec le diagnostic, ce qui impose une **standardisation dans un pipeline** et des **découpages stratifiés**. Ces choix garantissent une évaluation sans fuite, condition indispensable pour juger honnêtement l'écart entre le 98,8 % annoncé par l'article et la performance réellement reproductible.

---

## 3. La méthode de Taguchi

### 3.1 Rôle de cette partie

L'article affirme avoir choisi le nombre de neurones cachés par la méthode de Taguchi. La partie 2 a déjà réglé le réseau par grid search (66 combinaisons). Cette partie vérifie deux points : le tableau publié par l'article est-il vraiment un plan de Taguchi, et un vrai plan orthogonal permet-il de retrouver un réglage équivalent avec moins d'essais ?

Le jeu de test n'est pas utilisé. Tous les scores de cette partie sont des scores de validation, sur les mêmes matrices que la partie 2.

### 3.2 Ce que Taguchi apporte, et ce que l'article a fait

Un plan de Taguchi teste un **tableau orthogonal** : chaque niveau de chaque facteur apparaît le même nombre de fois. On ne retient pas seulement le meilleur essai. On calcule l'**effet principal** de chaque facteur, c'est-à-dire le score moyen de chacun de ses niveaux, puis on assemble les meilleurs niveaux. Cette combinaison est ensuite vérifiée par un essai de confirmation.

Pour mesurer la robustesse, chaque essai est répété avec 5 graines d'initialisation (42, 7, 13, 21, 99). Le critère est le rapport signal/bruit « plus grand = mieux » calculé sur l'accuracy de validation.

Le tableau $L_{21}(2^{20})$ de l'article ne correspond pas à ce protocole. Il comporte 20 colonnes pour un seul facteur annoncé, chaque ligne n'active qu'une colonne, et les résultats publiés sont un balayage de 10 à 20 neurones sur 4 découpages. L'article a donc cherché un seul hyperparamètre de façon exhaustive, sans plan orthogonal.

### 3.3 Plan L9 utilisé

Quatre facteurs sont réglés, chacun à 3 niveaux :

| Facteur | Niveau 1 | Niveau 2 | Niveau 3 |
| --- | --- | --- | --- |
| Neurones cachés | 10 | 15 | 20 |
| Activation | sigmoïde | relu | tanh |
| Learning rate | 0,001 | 0,005 | 0,01 |
| Alpha (L2) | 0,0001 | 0,001 | 0,01 |

Le tableau **L9(3^4)** demande 9 essais, contre 81 combinaisons pour un plan complet. Chaque niveau apparaît exactement 3 fois. Les 9 essais, répétés 5 fois, représentent 45 entraînements, contre 66 pour le grid search de la partie 2.

### 3.4 Résultats

Les accuracies moyennes de validation des 9 essais vont d'environ 95,8 % à 97,7 %. Le meilleur essai est le premier : 10 neurones, sigmoïde, learning rate 0,001, alpha 0,0001, avec **97,65 %** et un écart-type nul sur les 5 graines.

Les effets principaux donnent le même classement :

| Facteur | Niveau retenu | Lecture |
| --- | --- | --- |
| Learning rate | 0,001 | facteur le plus influent |
| Activation | sigmoïde | deuxième facteur |
| Neurones | 10 | écart faible avec 15 et 20 |
| Alpha | 0,0001 | facteur le moins influent |

La combinaison des meilleurs niveaux est donc **10 neurones, sigmoïde, learning rate 0,001, alpha 0,0001**. Elle coïncide avec le meilleur essai du plan.

### 3.5 Confirmation

| Réglage | Accuracy moyenne | Recall moyen | AUC moyenne |
| --- | --- | --- | --- |
| Taguchi : 10 neurones, sigmoïde, 0,001 | 97,65 % | 93,75 % | 0,9968 |
| Article / grid search : 15 neurones, sigmoïde, 0,001 | 97,65 % | 93,75 % | 0,9971 |
| Pire essai L9 | 95,76 % | 88,75 % | 0,9936 |

Le réglage Taguchi et le réglage de l'article ont la même accuracy et le même recall sur la validation. L'AUC de l'article est très légèrement supérieure. Le pire essai du plan est à la fois moins précis et moins stable.

### 3.6 Conclusion de la partie Taguchi

Taguchi ne bat pas l'article sur WDBC. Il retrouve le même niveau d'accuracy avec moins d'essais, et il montre que le learning rate 0,001 et la sigmoïde sont les choix robustes. Entre 10 et 15 neurones, l'accuracy ne change pas : 15 reste défendable si l'on départage par l'AUC, 10 si l'on préfère le réseau le plus petit.

Le réglage retenu par cette partie est conservé pour l'évaluation finale. Limite : la validation ne contient que 85 patientes, donc une erreur déplace l'accuracy d'environ 1,2 point. La partie 5 devra confirmer ces réglages sur le test, sans les modifier.

---

## 4. Autres modèles : SVM et KNN (Zied)

### 4.1 Rôle de cette partie

Pour situer les performances de l'ANN (partie 2) et de son optimisation par Taguchi (partie 3), nous évaluons deux classifieurs classiques sur les **mêmes données standardisées** (`X_train_scaled`, `X_val_scaled`, `X_test_scaled`, découpage stratifié 70/15/15 avec `SEED = 42`) : **SVM** et **KNN**.

### 4.2 Support Vector Machine (SVM)

Le SVM recherche l'hyperplan séparateur à marge maximale. Nous balayons :
- **Noyau `linear`** : $C \in \{0{,}01;\ 0{,}1;\ 1;\ 10;\ 100\}$ ;
- **Noyau `rbf`** : $C \in \{0{,}1;\ 1;\ 10;\ 100\}$ et $\gamma \in \{\text{scale},\ \text{auto},\ 0{,}01;\ 0{,}001\}$.

**Meilleure configuration retenue sur la validation :** `kernel="linear"`, `C=0.1`.

| Jeu | Accuracy | F1-score | Recall (malin) | Matrice de confusion |
| --- | ---: | ---: | ---: | --- |
| Validation (85) | 97,65 % | 96,77 % | 93,75 % | — |
| Test (86) | **98,84 %** | **98,41 %** | **96,88 %** | `[[54, 0], [1, 31]]` |

Le SVM linéaire ne commet **aucun faux positif** (54/54 bénins bien classés) et **1 seul faux négatif** sur 32 cas malins en test.

### 4.3 K-Nearest Neighbors (KNN)

Le classifieur KNN attribue la classe majoritaire des $k$ plus proches voisins dans l'espace standardisé. Nous balayons $k \in \{1, \dots, 30\}$, `weights` $\in \{\text{uniform}, \text{distance}\}$ et `metric` $\in \{\text{euclidean}, \text{manhattan}\}$.

**Meilleure configuration retenue sur la validation :** `k=3`, `weights="uniform"`, `metric="euclidean"`.

| Jeu | Accuracy | F1-score | Recall (malin) | Matrice de confusion |
| --- | ---: | ---: | ---: | --- |
| Validation (85) | 96,47 % | 95,08 % | 90,62 % | — |
| Test (86) | **95,35 %** | **93,33 %** | **87,50 %** | `[[54, 0], [4, 28]]` |

### 4.4 Synthèse SVM et KNN

| Modèle | Val Accuracy | Test Accuracy | Test F1 | Test Recall |
| --- | ---: | ---: | ---: | ---: |
| `SVM (linear, C=0.1)` | 97,65 % | **98,84 %** | **98,41 %** | **96,88 %** |
| `KNN (k=3, uniform, euclidean)` | 96,47 % | 95,35 % | 93,33 % | 87,50 % |

Le SVM linéaire surpasse nettement KNN sur ce jeu de données (en particulier sur le recall malin : 96,88 % contre 87,50 %), confirmant qu'après standardisation des 30 variables, les classes sont très bien séparées linéairement. Les objets `best_svm`, `best_knn` et `resultats_svm_knn` sont prêts pour la suite de la partie 4 (Random Forest et XGBoost) et la comparaison finale en partie 5.
