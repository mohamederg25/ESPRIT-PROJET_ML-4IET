# Rapport — Classification du cancer du sein par ANN et méthode de Taguchi (WDBC)

**Projet Machine Learning — Classification supervisée**

## 1. Problématique, article, données et préparation

### 1.1 Contexte et problème

Le cancer du sein est l'une des principales causes de mortalité chez la femme. Le diagnostic repose sur l'examen cytologique d'une ponction à l'aiguille fine (FNA) d'une masse mammaire, dont l'image numérisée permet d'extraire des mesures quantitatives des noyaux cellulaires. L'objectif de ce travail est **la classification binaire automatique d'une tumeur en bénigne ou maligne** à partir de ces mesures, afin d'assister le praticien et de réduire la part d'erreur liée à l'appréciation visuelle.

L'enjeu n'est pas seulement d'atteindre un score élevé, mais d'obtenir une **estimation honnête et reproductible** de la performance : en contexte médical, une erreur n'est pas symétrique. Un **faux négatif** (tumeur maligne classée bénigne) peut retarder une prise en charge, alors qu'un faux positif entraîne un examen complémentaire. Un modèle qui n'affiche un bon score que sur un découpage favorable n'est pas utilisable.

### 1.2 Article de référence

Rahman, M. A., Muniyandi, R. C., Albashish, D., Rahman, M. M., & Usman, O. L. (2021). *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer*. PeerJ Computer Science, 7:e344. DOI : 10.7717/peerj-cs.344.

Les auteurs utilisent le même jeu WDBC pour construire un réseau de neurones avec une seule couche cachée. Ils examinent le choix du nombre de neurones à l'aide de la méthode de Taguchi, sur plusieurs proportions de découpage, puis retiennent 15 neurones. Ils rapportent une accuracy de **98,8 %** et comparent leur modèle à plusieurs classifieurs issus de la littérature.

| Élément | Article de référence | Notre implémentation |
| --- | --- | --- |
| Données | WDBC | WDBC, 569 observations, 30 variables explicatives |
| Prétraitement | Non décrit | `StandardScaler` appris sur le train seul, `id` exclu |
| Réseau | MATLAB `patternnet`, une couche cachée sigmoïde, sortie softmax 2 neurones | `MLPClassifier`, une couche cachée sigmoïde, sortie logistique 1 neurone |
| Architecture de référence | 15 neurones cachés | 30 entrées, 15 neurones cachés (`ANN initial`) |
| Optimisation | Balayage 10–20 neurones sur 4 partitions présenté comme Taguchi `L21(2^20)` | Grid search de 66 réglages (partie 2), puis vrai plan orthogonal L9(3^4) à quatre facteurs × cinq graines (partie 3) |
| Découpage | 4 partitions explorées, 70/15/15 retenu | Un seul découpage stratifié 70/15/15 (`SEED = 42`) : 398 / 85 / 86 |
| Évaluation | 30 exécutions (98,8 %) et validation croisée 10-fold annoncée (98,7 %) | Une exécution par modèle sur le test commun de 86 observations ; 5 plis internes seulement pour Random Forest et XGBoost |
| Comparaison | 7 classifieurs issus de la littérature | 4 classifieurs réentraînés sur le même découpage (SVM, KNN, Random Forest, XGBoost) |
| Métriques | Accuracy surtout | Accuracy, précision, rappel, spécificité, F1, AUC, matrices de confusion |

**Périmètre : reproduction partielle et critique.** Le travail reprend le même jeu de données, la même tâche et la même famille de réseau, mais **pas le protocole complet de l'article**. Sont reproduits : WDBC, les proportions 70/15/15 et le réseau à 15 neurones sigmoïde. Sont adaptés : la standardisation, la sortie logistique unique, l'optimiseur Adam, la recherche d'hyperparamètres, le vrai plan L9 et les classifieurs réentraînés sur le même découpage. Sont omis : les 4 partitions de sélection, les 30 exécutions et la validation croisée 10-fold. Le chiffre de 98,8 % de l'article n'est donc pas reproduit à l'identique.

Le résultat de l'article constitue un benchmark scientifique, mais ce n'est pas une garantie de performance sur un nouveau découpage. Le prétraitement, les choix de paramètres et la stratégie d'évaluation doivent être explicités pour permettre la reproduction. La comparaison avec des scores issus d'autres travaux n'est pas nécessairement équitable lorsque les protocoles diffèrent. Nous adoptons donc un test commun, tout en reconnaissant que mesurer la robustesse sur plusieurs partitions indépendantes serait une étape supplémentaire non réalisée ici.

### 1.3 Question de recherche et hypothèses

**Problématique :** comment un réseau de neurones réglé par la méthode de Taguchi se compare-t-il au réseau de l'article et à d'autres classifieurs sur WDBC, à protocole identique ?

Le travail est une **reproduction partielle et critique** de l'article : il ne reproduit ni les 4 partitions de sélection, ni les 30 exécutions, ni la validation croisée 10-fold. Il exécute un découpage stratifié 70/15/15 unique (`SEED = 42`) et évalue six modèles sur le même test de 86 observations. Chaque hypothèse est traitée dans une partie dédiée :

- **H1 (partie 2) :** l'ANN de l'article (15 neurones, sigmoïde, learning rate 0,001) obtient une accuracy élevée sur ce jeu standardisé (environ 97–98 % en validation) ; le chiffre unique de 98,8 % n'est pas reproduit à l'identique sur notre découpage.
- **H2 (partie 3) :** un vrai plan de Taguchi L9(3^4), à quatre facteurs et cinq graines par essai, trouve une configuration de performance comparable à celle de l'article avec un réseau plus compact (10 neurones) et moins d'essais.
- **H3 (parties 4 et 5) :** des classifieurs classiques (SVM, KNN, Random Forest, XGBoost) réentraînés sur le même découpage peuvent égaler ou dépasser l'ANN ; cette hypothèse est à vérifier empiriquement, sans prétendre à une supériorité statistique sur 86 observations.

Une règle qui prédit toujours la classe majoritaire bénigne atteint déjà 357/569 = 62,74 % d'accuracy mais ne détecte aucun cas malin. De plus, les distributions de certaines variables se chevauchent : une seule mesure ne suffit pas à séparer parfaitement les classes. Ces observations motivent une classification multivariée et une évaluation allant au-delà de l'accuracy.

### 1.4 Démarche expérimentale

Le travail suit cinq étapes, correspondant aux cinq parties du notebook :

1. Explorer et préparer les données WDBC : audit, EDA, découpage stratifié 70/15/15, standardisation apprise sur le train seul.
2. Construire l'ANN de référence (15 neurones, sigmoïde), le régler par grid search sur la validation et tester l'early stopping.
3. Appliquer un vrai plan de Taguchi L9(3^4) à quatre facteurs, répété sur cinq graines, puis confirmer les réglages sur la validation.
4. Construire quatre autres modèles : SVM, KNN, Random Forest et XGBoost, sur les mêmes matrices standardisées.
5. Comparer les six modèles sur le même test de 86 observations, puis discuter les limites et les écarts avec l'article.

Ce protocole est **unique et reproductible** (un découpage, une graine), mais il ne reproduit pas les 30 exécutions et la validation croisée 10-fold de l'article ; les résultats sur 86 observations sont descriptifs et non une validation externe. Le rappel de la classe maligne est particulièrement important dans ce contexte, car un faux négatif correspond à un cas malin classé bénin. Ce travail constitue une étude académique et non un système de diagnostic médical validé.


### 1.5 Source et nature des données

- **Jeu de données :** Breast Cancer Wisconsin (Diagnostic), WDBC, UCI Machine Learning Repository.
- **Créateurs :** W. H. Wolberg, W. N. Street, O. L. Mangasarian (University of Wisconsin, 1995).
- **Fichiers locaux :** `wdbc.data` (données brutes, sans en-tête) et `wdbc.names` (documentation).
- **Unité d'observation :** une masse mammaire d'une patiente, décrite par 30 variables calculées à partir d'une image numérisée de ponction à l'aiguille fine (FNA). Il n'y a pas de dimension temporelle ni de mesures répétées par patiente exploitées ici.
- **Valeurs :** toutes réelles, arrondies à 4 chiffres significatifs dans le fichier.

### 1.6 Schéma du fichier et contrat de données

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

### 1.7 Audit de qualité des données

Résultats de l’audit réalisé dans le notebook du projet :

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
- Les **valeurs atypiques sont conservées** : il s'agit de mesures réelles, souvent élevées sur les variables `_se` (`area_se` : 65 valeurs atypiques, `radius_se` et `perimeter_se` : 38 chacune) ou `area_worst` (35). Les supprimer reviendrait à retirer des cas cliniques potentiellement malins ou à forte variabilité, et fausserait l'estimation de performance. La standardisation met les échelles en cohérence, mais reste sensible aux valeurs atypiques ; la régularisation et les arbres peuvent aider à limiter certains effets.

### 1.8 Analyse exploratoire : ce qu'il faut retenir

1. **Hétérogénéité des échelles.** `area_mean` varie de 143,5 à 2 501 (moyenne 654,9) tandis que `smoothness_mean` varie de 0,05 à 0,16. Sans normalisation, les variables d'aire domineraient les distances et les gradients. **La standardisation (`StandardScaler`) est donc retenue** pour les modèles linéaires, le SVM, le KNN et l'ANN.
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
3. **Chevauchement et colinéarité.** Le chevauchement visible dans les distributions des variables indique un recouvrement partiel des classes : une seule variable ne suffit pas. Les variables géométriques (`radius`, `perimeter`, `area`) sont fortement corrélées entre elles ; c'est pourquoi des modèles régularisés et des ensembles sont pertinents.
4. **Aucune variable inutile manifeste.** Les corrélations les plus faibles avec la cible sont `texture_se` (−0,008), `symmetry_se` (−0,007) et `fractal_dimension_mean` (−0,013), mais elles peuvent contribuer en combinaison : elles sont conservées pour la reproduction et la comparaison avec l'article. Aucune sélection de variables n’est appliquée dans le protocole final.

### 1.9 Préparation des données et prévention de la fuite

Le fichier sans en-tête est chargé avec `pd.read_csv` et les noms de colonnes sont spécifiés. L'identifiant est exclu de X et la cible `diagnosis` est codée B = 0 et M = 1.

Le découpage est stratifié avec `random_state=42` :

| Ensemble | Proportion visée | Effectif | Bénins | Malins |
| --- | ---: | ---: | ---: | ---: |
| Entraînement | 70 % | 398 | 250 | 148 |
| Validation | 15 % | 85 | 53 | 32 |
| Test | 15 % | 86 | 54 | 32 |
| Total | 100 % | 569 | 357 | 212 |

La stratification conserve approximativement la proportion des classes dans chaque ensemble. Le jeu d'entraînement sert à apprendre les poids ou les paramètres des modèles, la validation à choisir les réglages et le test à mesurer la performance finale sur les mêmes 86 observations.

La standardisation est calculée avec la formule $z = (x - \mu_{train}) / \sigma_{train}$. Les moyennes et écarts-types proviennent exclusivement du train :

```python
scaler = StandardScaler()
X_train_scaled = scaler.fit_transform(X_train)
X_val_scaled = scaler.transform(X_val)
X_test_scaled = scaler.transform(X_test)
```

Les ensembles de validation et de test ne contribuent donc pas à l'apprentissage du scaler : la standardisation est **sans fuite du test**. Aucun modèle n'est enveloppé dans un `Pipeline` complet : ils reçoivent directement les matrices déjà standardisées. Pour une isolation stricte des plis internes, la standardisation devrait être ajustée à l'intérieur de chaque pli via un pipeline ; dans l'implémentation actuelle, les 5 plis de validation croisée de Random Forest et XGBoost s'exécutent sur le train déjà standardisé et partagent le même scaler (sans effet pratique pour des arbres insensibles à l'échelle, mais ce n'est pas un pipeline strict par pli). L'ANN, le SVM et le KNN sont réglés sur la validation unique, sans pli interne. Le test externe au train reste exclu de ce prétraitement.

### 1.10 Conclusion de la préparation

Les 569 observations sont exploitables sans imputation, suppression de doublons ni rééchantillonnage. Toutes les variables explicatives sont conservées. Le protocole final repose sur un découpage commun 70/15/15 et une graine fixe (`SEED = 42`) ; il ne s'agit pas des anciennes expériences de validation croisée répétée, de 30 découpages ou de vote qui figuraient dans une version antérieure du README : **aucun code ni résultat de ce type n'existe dans le notebook**. Ces chiffres ne sont plus présentés comme des résultats et ne subsistent que dans la FAQ ci-dessous pour mémoire. Le notebook `IANN_optimisation.ipynb` et le fichier `resultats_comparaison.csv` font foi ; `rapport.md` et `README.md` sont alignés sur eux.


## 2. Le réseau de neurones artificiels (ANN)

### 2.1 Architecture et apprentissage

Le modèle de référence s'inspire de l'architecture de l'article. Il est implémenté avec `MLPClassifier` de scikit-learn.

| Couche | Nombre de neurones | Rôle |
| --- | ---: | --- |
| Entrée | 30 | Recevoir les caractéristiques numériques standardisées |
| Couche cachée | 15 | Apprendre les relations non linéaires avec une activation sigmoïde |
| Sortie | 1 | Produire un score de probabilité associé à la classe maligne |

La fonction sigmoïde est $\sigma(z) = 1/(1+e^{-z})$. Le réseau calcule des sommes pondérées, produit une prédiction, mesure l'erreur par l'entropie croisée et ajuste ses poids par rétropropagation et optimisation Adam. Une epoch correspond à un passage sur les données d'entraînement. Le seuil de décision binaire usuel est 0,5.

### 2.2 ANN initial

```python
ann = MLPClassifier(hidden_layer_sizes=(15,), activation="logistic",
                    max_iter=2000, random_state=SEED)
ann.fit(X_train_scaled, y_train)
```

| Indicateur | Valeur observée |
| --- | ---: |
| Epochs | 489 |
| Perte initiale | 0,796 |
| Perte finale | 0,071 |
| Accuracy train | 98,24 % |
| Accuracy validation | 97,65 % |
| Recall validation | 93,75 % |

La courbe de loss diminue puis se stabilise, ce qui indique une convergence de l'entraînement. L'écart train/validation est de 0,59 point. Cela ne prouve pas l'absence de surapprentissage, mais aucun écart important n'apparaît sur cette partition. Sur la validation, deux cas malins sont manqués et aucun cas bénin n'est faussement classé malin.

### 2.3 Choix des hyperparamètres

Un balayage de 66 configurations est réalisé sur les variables suivantes :

| Hyperparamètre | Valeurs |
| --- | --- |
| Neurones cachés | 10 à 20 |
| Fonction d'activation | logistic, relu, tanh |
| Learning rate | 0,001 ; 0,01 |

La configuration retenue dans le notebook est 15 neurones, activation logistique, learning rate 0,001. Les configurations sont classées selon l'accuracy et l'AUC de validation, puis la taille du réseau. La validation est utilisée pour ce choix, pas le test.

Plusieurs configurations de la grille atteignent exactement le même score de validation (par exemple 97,65 %). À égalité, le notebook conserve celle qui arrive en tête dans l'ordre d'énumération de la grille, puis applique l'AUC et la taille du réseau. Il s'agit d'une convention de départage pratique, pas d'une preuve que cette configuration soit unique ou supérieure aux ex æquo. Le test n'intervient pas dans ce choix.

### 2.4 Early stopping

Le réseau expérimental avec early stopping (`validation_fraction=0.15`, `n_iter_no_change=20`) est entraîné sur le train et comparé sur la validation commune.

| Modèle | Epochs | Accuracy sur validation |
| --- | ---: | ---: |
| ANN initial | 489 | 97,65 % |
| ANN avec early stopping | 39 | 97,65 % |

L'early stopping réduit fortement le nombre d'epochs, sans différence d'accuracy observée sur la validation. Il constitue une expérience complémentaire ; l'objet ANN initial est celui réutilisé dans la comparaison finale.

### 2.5 Démonstration sur 5 patientes

Le notebook affiche, à titre illustratif, les probabilités et les décisions de l'ANN pour les 5 premières patientes de la validation. Cette démonstration n'intervient ni dans le choix des réglages ni dans l'évaluation finale.

### 2.6 Synthèse

L'ANN à 15 neurones est une référence pertinente. Le nombre de neurones est ensuite étudié avec Taguchi, conjointement avec d'autres facteurs. La performance finale du réseau sera calculée en partie 5.


## 3. La méthode de Taguchi

### 3.1 Rôle de cette partie

L'article affirme avoir choisi le nombre de neurones cachés par la méthode de Taguchi. La partie 2 a déjà réglé le réseau par grid search (66 combinaisons). Cette partie vérifie deux points : le tableau publié par l'article est-il vraiment un plan de Taguchi, et un vrai plan orthogonal permet-il de retrouver un réglage équivalent avec moins d'essais ?

Le jeu de test n'est pas utilisé. Tous les scores de cette partie sont des scores de validation, sur les mêmes matrices que la partie 2.

### 3.2 Ce que Taguchi apporte, et ce que l'article a fait

Un plan de Taguchi teste un **tableau orthogonal** : chaque niveau de chaque facteur apparaît le même nombre de fois. On ne retient pas seulement le meilleur essai. On calcule l'**effet principal** de chaque facteur, c'est-à-dire le score moyen de chacun de ses niveaux, puis on assemble les meilleurs niveaux. Cette combinaison est ensuite vérifiée par un essai de confirmation.

Pour mesurer la robustesse, chaque essai est répété avec 5 graines d'initialisation (42, 7, 13, 21, 99). Le critère est le rapport signal/bruit « plus grand = mieux » calculé sur l'accuracy de validation.

Le tableau $L_{21}(2^{20})$ de l'article ne correspond pas à ce protocole. Il comporte 20 colonnes pour un seul facteur annoncé, chaque ligne n'active qu'une colonne, et les résultats publiés sont un balayage de 10 à 20 neurones sur 4 découpages. Dans notre lecture, ce tableau publié s'apparente davantage à un balayage du nombre de neurones ; nous choisissons un plan L9 équilibré à plusieurs facteurs.

### 3.3 Plan L9 utilisé

Quatre facteurs sont réglés, chacun à 3 niveaux :

| Facteur | Niveau 1 | Niveau 2 | Niveau 3 |
| --- | --- | --- | --- |
| Neurones cachés | 10 | 15 | 20 |
| Activation | sigmoïde | relu | tanh |
| Learning rate | 0,001 | 0,005 | 0,01 |
| Alpha (L2) | 0,0001 | 0,001 | 0,01 |

Le tableau **L9(3^4)** demande 9 essais, contre 81 combinaisons pour un plan complet. Chaque niveau apparaît exactement 3 fois. Les 9 essais, répétés 5 fois, représentent 45 entraînements, contre 66 pour le balayage de la partie 2. La comparaison du coût est indicative, car les facteurs et les niveaux diffèrent. Le modèle final et les essais de confirmation constituent des entraînements supplémentaires.


Les neuf configurations du plan sont codées comme suit (les chiffres indiquent les niveaux définis dans le tableau précédent) :

| Essai | Neurones | Activation | Learning rate | Alpha |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 1 | 1 | 1 | 1 |
| 2 | 1 | 2 | 2 | 2 |
| 3 | 1 | 3 | 3 | 3 |
| 4 | 2 | 1 | 2 | 3 |
| 5 | 2 | 2 | 3 | 1 |
| 6 | 2 | 3 | 1 | 2 |
| 7 | 3 | 1 | 3 | 2 |
| 8 | 3 | 2 | 1 | 3 |
| 9 | 3 | 3 | 2 | 1 |

Pour chaque essai, les cinq accuracies de validation sont exprimées sous forme de proportions $a_i$. Le rapport signal/bruit « plus grand = mieux » est :

$$S/N = -10\log_{10}\left(\frac{1}{5}\sum_{i=1}^{5}\frac{1}{a_i^2}\right).$$

Un rapport plus élevé favorise les réglages qui produisent des valeurs élevées et stables dans les cinq répétitions.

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

Le réglage Taguchi et le réglage de l'article ont la même accuracy et le même recall sur la validation. L'AUC moyenne du réseau de référence à 15 neurones est très légèrement supérieure (0,9971 contre 0,9968 en moyenne sur les graines ; sur les modèles retenus en partie 5, 0,9976 contre 0,9965, soit un écart de 0,0011). Cet écart, mesuré sur 85 observations de validation, est trop faible pour démontrer une supériorité. Le pire essai du plan est à la fois moins précis et moins stable.

### 3.6 Conclusion de la partie Taguchi

Sur la validation étudiée, Taguchi retrouve le même niveau d'accuracy avec moins de configurations. Le learning rate 0,001 et la sigmoïde sont les choix les plus favorables dans le plan testé. Entre 10 et 15 neurones, l'accuracy ne change pas : 15 reste défendable si l'on départage par l'AUC, 10 si l'on préfère le réseau le plus petit. L'écart d'AUC de 0,0011 ne suffit pas à conclure à une supériorité ; le classement dépend de la convention de départage (rappel, accuracy, AUC, puis taille).

Le réglage retenu par cette partie est conservé pour l'évaluation finale. Limite : la validation ne contient que 85 patientes, donc une erreur déplace l'accuracy d'environ 1,2 point. La partie 5 devra confirmer ces réglages sur le test, sans les modifier.

## 4. Autres modèles de classification

### 4.1 Rôle de cette partie

Pour situer les performances de l'ANN (partie 2) et de son optimisation par Taguchi (partie 3), nous évaluons quatre classifieurs complémentaires sur les **mêmes données standardisées** (`X_train_scaled`, `X_val_scaled`, `X_test_scaled`, découpage stratifié 70/15/15 avec `SEED = 42`) : **SVM**, **KNN**, **Random Forest** et **XGBoost**.

### 4.2 Support Vector Machine (SVM)

Le SVM recherche l'hyperplan séparateur à marge maximale. Nous balayons :
- **Noyau `linear`** : $C \in \{0{,}01;\ 0{,}1;\ 1;\ 10;\ 100\}$ ;
- **Noyau `rbf`** : $C \in \{0{,}1;\ 1;\ 10;\ 100\}$ et $\gamma \in \{\text{scale},\ \text{auto},\ 0{,}01;\ 0{,}001\}$.

**Meilleure configuration retenue sur la validation :** `kernel="linear"`, `C=0.1`.

Parmi les 36 configurations balayées, plusieurs noyaux linéaires obtiennent le même score de validation (97,65 % d'accuracy). Le choix de `C=0.1` résulte de l'ordre de tri de la grille à égalité : c'est un départage conventionnel, pas une preuve de supériorité démontrée sur les autres ex æquo.

| Jeu | Accuracy | F1-score | Recall (malin) | Matrice de confusion |
| --- | ---: | ---: | ---: | --- |
| Validation (85) | 97,65 % | 96,77 % | 93,75 % | — |
| Test (86) | **98,84 %** | **98,41 %** | **96,88 %** | `[[54, 0], [1, 31]]` |

Le SVM linéaire ne commet **aucun faux positif** (54/54 bénins bien classés) et **1 seul faux négatif** sur 32 cas malins en test.

### 4.3 K-Nearest Neighbors (KNN)

Le classifieur KNN attribue la classe majoritaire des $k$ plus proches voisins dans l'espace standardisé. Nous balayons $k \in \{1, \dots, 30\}$, `weights` $\in \{\text{uniform}, \text{distance}\}$ et `metric` $\in \{\text{euclidean}, \text{manhattan}\}$.

**Meilleure configuration retenue sur la validation :** `k=3`, `weights="uniform"`, `metric="euclidean"`.

Les 120 configurations balayées produisent de nombreux ex æquo à 96,47 % d'accuracy sur la validation ; `k=3` est celui qui apparaît en tête dans l'ordre de la grille. Ce départage n'est pas une preuve de supériorité, et le rappel de 87,50 % obtenu sur le test (4 faux négatifs sur 32 cas malins) illustre la fragilité de ce choix.

| Jeu | Accuracy | F1-score | Recall (malin) | Matrice de confusion |
| --- | ---: | ---: | ---: | --- |
| Validation (85) | 96,47 % | 95,08 % | 90,62 % | — |
| Test (86) | **95,35 %** | **93,33 %** | **87,50 %** | `[[54, 0], [4, 28]]` |

### 4.4 Synthèse SVM et KNN

| Modèle | Val Accuracy | Test Accuracy | Test F1 | Test Recall |
| --- | ---: | ---: | ---: | ---: |
| `SVM (linear, C=0.1)` | 97,65 % | **98,84 %** | **98,41 %** | **96,88 %** |
| `KNN (k=3, uniform, euclidean)` | 96,47 % | 95,35 % | 93,33 % | 87,50 % |

Le SVM linéaire surpasse nettement KNN sur ce jeu de données (en particulier sur le recall malin : 96,88 % contre 87,50 %), ce qui indique une bonne séparation par le SVM linéaire sur ce découpage. Les objets `best_svm`, `best_knn` et `resultats_svm_knn` sont prêts pour la suite de la partie 4 (Random Forest et XGBoost) et la comparaison finale en partie 5.

### 4.5 Random Forest

Random Forest combine plusieurs arbres de décision entraînés sur des échantillons et sous-ensembles de variables aléatoires. La prédiction résulte du vote de l'ensemble. Cette diversité vise à limiter la variance d'un arbre individuel.

| Hyperparamètre | Candidats |
| --- | --- |
| Nombre d'arbres | 100, 300 |
| Profondeur maximale | None, 5, 10 |
| Variables considérées à chaque séparation | sqrt, log2 |

La recherche `GridSearchCV` avec validation croisée stratifiée à 5 plis sélectionne **300 arbres, profondeur non limitée et max_features=sqrt**. Le score moyen de CV rapporté par le notebook est 94,72 %.

| Jeu | Accuracy | F1-score | Recall |
| --- | ---: | ---: | ---: |
| Validation | 96,47 % | 95,08 % | 90,62 % |
| Test | 98,84 % | 98,41 % | 96,88 % |

Sur le test, la forêt commet un faux négatif et aucun faux positif.

### 4.6 XGBoost

XGBoost est un algorithme de gradient boosting qui construit des arbres successifs pour réduire l'erreur du modèle courant. Il combine les contributions des arbres et utilise des mécanismes de régularisation.

| Hyperparamètre | Candidats |
| --- | --- |
| Nombre d'arbres | 100, 300 |
| Profondeur | 2, 3, 5 |
| Learning rate | 0,05 ; 0,1 |

La recherche à 5 plis retient **300 arbres, profondeur 5 et learning rate 0,05**. Le score moyen de CV rapporté est 95,47 %.

| Jeu | Accuracy | F1-score | Recall |
| --- | ---: | ---: | ---: |
| Validation | 97,65 % | 96,77 % | 93,75 % |
| Test | 98,84 % | 98,41 % | 96,88 % |

XGBoost commet lui aussi un faux négatif et aucun faux positif.

### 4.7 Importance des variables

Les importances calculées par les deux modèles d'arbres mettent en avant notamment `perimeter_worst`, `concave_points_mean`, `radius_worst` et d'autres caractéristiques de taille ou de forme des noyaux. Les importances ne sont pas des preuves de causalité, et leur répartition peut varier à cause des corrélations entre variables et de la définition de l'importance propre à chaque modèle.

Les quatre modèles sont prêts à être comparés à l'ANN initial et à l'ANN optimisé sur le même test.


## 5. Évaluation et comparaison des résultats — Nouha

### 5.1 Protocole d'évaluation

La comparaison réutilise les six objets entraînés dans les parties précédentes : `ann`, `ann_taguchi`, `best_svm`, `best_knn`, `best_rf` et `best_xgb`. Aucune modification des hyperparamètres n'est effectuée après consultation des résultats sur le test. Les six modèles prédisent les mêmes 86 observations : 54 bénignes et 32 malignes.

### 5.2 Métriques

La classe positive est M (1). Une matrice de confusion est définie comme suit :

| Classe réelle / classe prédite | Bénigne (B = 0) | Maligne (M = 1) |
| --- | --- | --- |
| Bénigne | Vrai négatif (VN) | Faux positif (FP) |
| Maligne | Faux négatif (FN) | Vrai positif (VP) |

| Métrique | Formule / définition | Rôle |
| --- | --- | --- |
| Accuracy | (VP + VN) / total | Proportion de bonnes prédictions |
| Précision | VP / (VP + FP) | Fiabilité des prédictions malignes |
| Recall / sensibilité | VP / (VP + FN) | Proportion de cas malins détectés |
| Spécificité | VN / (VN + FP) | Proportion de cas bénins reconnus |
| F1-score | 2 × précision × rappel / (précision + rappel) | Compromis entre précision et rappel |
| ROC-AUC | Aire sous la courbe ROC | Capacité de discrimination sur l'ensemble des seuils |

Le recall malin est prioritaire pour notre analyse. Les métriques sont calculées avec scikit-learn, et l'AUC utilise les probabilités de la classe 1 ou le score de décision du SVM.

### 5.3 Résultats sur la validation

Pour distinguer les candidats avant la comparaison du test, on privilégie le rappel de la classe maligne, puis l'accuracy et l'AUC de validation.

| Modèle | Accuracy validation | Recall validation | AUC validation |
| --- | ---: | ---: | ---: |
| ANN initial (15) | 97,65 % | 93,75 % | 0,9976 |
| ANN Taguchi | 97,65 % | 93,75 % | 0,9965 |
| SVM | 97,65 % | 93,75 % | 0,9953 |
| XGBoost | 97,65 % | 93,75 % | 0,9917 |
| Random Forest | 96,47 % | 90,62 % | 0,9935 |
| KNN | 96,47 % | 90,62 % | 0,9652 |

L'ANN initial est le premier candidat selon ce classement, avec une AUC de validation de 0,9976. L'ANN Taguchi présente la même accuracy et le même recall, avec une AUC légèrement inférieure.

### 5.4 Résultats sur le test

| Modèle | Accuracy | Précision | Rappel malin | Spécificité | F1 | AUC | FN | FP |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ANN initial (15) | 100,00 % | 100,00 % | 100,00 % | 100,00 % | 100,00 % | 1,0000 | 0 | 0 |
| ANN Taguchi | 100,00 % | 100,00 % | 100,00 % | 100,00 % | 100,00 % | 1,0000 | 0 | 0 |
| SVM | 98,84 % | 100,00 % | 96,88 % | 100,00 % | 98,41 % | 1,0000 | 1 | 0 |
| KNN | 95,35 % | 100,00 % | 87,50 % | 100,00 % | 93,33 % | 0,9988 | 4 | 0 |
| Random Forest | 98,84 % | 100,00 % | 96,88 % | 100,00 % | 98,41 % | 0,9988 | 1 | 0 |
| XGBoost | 98,84 % | 100,00 % | 96,88 % | 100,00 % | 98,41 % | 1,0000 | 1 | 0 |

Les deux ANN ont correctement classé 86 observations sur 86. Le SVM, la forêt et XGBoost ont correctement classé 85 observations sur 86. KNN en a correctement classé 82 sur 86. Tous les modèles ont une précision et une spécificité de 100 % car aucun faux positif n'a été observé. En revanche, leur sensibilité diffère : KNN détecte 28/32 cas malins alors que les deux ANN détectent les 32.

**Incertitude sur ces estimations.** Sur ce test de 86 observations (54 bénignes, 32 malignes), l'accuracy de 100 % (86/86) correspond à un intervalle de confiance de Wilson à 95 % de **[95,72 % ; 100 %]**. Pour la sensibilité de 32/32, l'intervalle est **[89,28 % ; 100 %]** ; pour la spécificité de 54/54, il est **[93,36 % ; 100 %]**. Ces intervalles décrivent l'incertitude d'échantillonnage sur ce test fixe ; ils ne couvrent pas la variabilité entre découpages. Une erreur supplémentaire ferait baisser l'accuracy de 1,16 point et un cancer manqué ferait baisser le rappel de 3,12 points.

### 5.5 Matrices de confusion et erreurs

| Modèle | Matrice (lignes réelles, colonnes prédites B/M) | FN | FP |
| --- | --- | ---: | ---: |
| ANN initial | [[54, 0], [0, 32]] | 0 | 0 |
| ANN Taguchi | [[54, 0], [0, 32]] | 0 | 0 |
| SVM | [[54, 0], [1, 31]] | 1 | 0 |
| KNN | [[54, 0], [4, 28]] | 4 | 0 |
| Random Forest | [[54, 0], [1, 31]] | 1 | 0 |
| XGBoost | [[54, 0], [1, 31]] | 1 | 0 |

KNN est le modèle qui manque le plus de cas malins sur cette partition. Les ANN n'en manquent aucun sur le test observé, bien qu'ils en aient manqué deux sur la validation.

### 5.6 Analyse des courbes ROC et AUC

Les courbes ROC représentent la sensibilité en fonction du taux de faux positifs lorsque le seuil de décision varie. Une courbe proche du coin supérieur gauche traduit une meilleure discrimination. Toutes les AUC observées sur le test sont très élevées, entre 0,9988 et 1.

Le SVM et XGBoost ont une AUC égale à 1 mais une accuracy inférieure à 100 %. Il n'y a pas de contradiction : l'AUC évalue le classement des scores sur plusieurs seuils, tandis que l'accuracy et le recall sont calculés au seuil de décision utilisé. L'AUC ne démontre pas non plus la calibration des probabilités.

### 5.7 Comparaison ANN initial / ANN Taguchi et article

| Critère | ANN initial | ANN Taguchi |
| --- | ---: | ---: |
| Neurones cachés | 15 | 10 |
| Paramètres (poids et biais) | 481 | 321 |
| Accuracy validation | 97,65 % | 97,65 % |
| Accuracy test | 100 % | 100 % |
| Recall test | 100 % | 100 % |
| F1 test | 100 % | 100 % |

Pour une architecture 30 → h → 1, le nombre de paramètres est 30h + h + h + 1 = 32h + 1. Taguchi permet de réduire le nombre de paramètres d’environ 33,3 %, sans perte d'accuracy observée sur cette partition. Il n'améliore pas l'accuracy par rapport à l'ANN initial sur ce test ; son intérêt ici est la compacité du réseau.

| Méthode | Accuracy rapportée/observée | Contexte |
| --- | ---: | --- |
| Article de Rahman et al. (2021) | 98,8 % | Protocole publié |
| ANN initial | 100 % | Test commun, 86 observations |
| ANN Taguchi | 100 % | Test commun, 86 observations |

Le score local est supérieur de 1,2 point à celui rapporté dans l'article. Cette différence ne suffit pas à démontrer une supériorité robuste : les partitions, les implémentations et les procédures de sélection diffèrent.

### 5.8 Discussion, limites et perspectives

Les ANN arrivent ex æquo sur le test. Si le classement de validation selon rappel, accuracy puis AUC est le critère de sélection, l'ANN initial arrive en premier — mais seulement grâce à un écart d'AUC de 0,0011 (0,9976 contre 0,9965) sur 85 observations de validation. Cet écart est trop faible pour démontrer une supériorité : le choix de 15 neurones plutôt que 10 relève d'une convention de départage, pas d'une différence de performance établie. Si l'on souhaite réduire la complexité à performance observée comparable, l'ANN Taguchi est une alternative compacte à étudier (321 paramètres contre 481).

Les limites principales sont :

- La taille du test est limitée : une erreur supplémentaire modifie l'accuracy d'environ 1,16 point et un cas malin manqué modifie le recall d'environ 3,13 points. Les intervalles de Wilson calculés en 5.4 (accuracy [95,72 % ; 100 %], sensibilité [89,28 % ; 100 %], spécificité [93,36 % ; 100 %]) décrivent cette incertitude sur le test fixe.
- Le test a déjà été consulté dans la partie consacrée aux autres modèles. Le classement sur ce test est donc descriptif, pas une estimation indépendante de la performance après sélection.
- Les 4 partitions de sélection, les 30 exécutions et la validation croisée 10-fold de l'article ne sont pas reproduites ; aucun résultat de 30 découpages, de CV répétée ou d'ensemble de vote n'existe dans cette version du notebook.
- Les stratégies de recherche d'hyperparamètres diffèrent (validation simple et CV à 5 plis), et plusieurs configurations sont ex æquo : le réglage retenu dépend de l'ordre de départage de la grille (cas de l'ANN initial, du SVM linéaire et de KNN `k=3`).
- Les graines de Taguchi mesurent la variabilité liée à l'initialisation sur un même découpage, pas la stabilité sur de nouveaux échantillons. La validation croisée interne de Random Forest et XGBoost utilise le train déjà standardisé, sans `Pipeline` par pli.
- La cohorte WDBC ne permet pas à elle seule de démontrer une validité clinique. Une validation imbriquée, des données externes et une analyse de calibration restent des perspectives.

## Conclusion générale

Ce projet a permis de mettre en pratique une démarche de classification supervisée binaire sur le jeu WDBC, depuis l'exploration des données jusqu'à la comparaison de six algorithmes. Les résultats montrent l'intérêt des réseaux de neurones pour ce découpage et l'apport de Taguchi en termes de réduction de la complexité : le réseau à 10 neurones atteint les mêmes métriques de test que le réseau initial à 15 neurones avec environ un tiers de paramètres en moins. Parmi les quatre autres modèles, le SVM, Random Forest et XGBoost obtiennent 98,84 % d'accuracy, contre 95,35 % pour KNN.

Les résultats soutiennent les hypothèses H1 et H2 dans le cadre expérimental étudié ; H3 n'est pas confirmée en termes d'accuracy sur le test observé. Le score de 100 % ne doit pas être généralisé : sur 86 observations, son intervalle de confiance de Wilson à 95 % s'étend de 95,72 % à 100 %, et un seul cancer manqué ferait chuter le rappel de 3,12 points. Une démarche future pourrait confirmer ces observations sur des partitions indépendantes et évaluer la robustesse des modèles.

## Questions méthodologiques — réponses synthétiques

1. **Où sont les 30 découpages, la validation croisée 10-fold et l'ensemble de vote ?** Nulle part : aucun code ni résultat de cette version ne les exécute. Les anciens chiffres du README (moyenne 95,81 %, ensemble 98,45 %, 31 modèles, etc.) ne correspondent à aucune sortie du dépôt et ont été retirés. Les 30 exécutions et la CV 10-fold sont des éléments annoncés par l'article, non reproduits ici (sections 1.2, 5.7 et 5.8).
2. **Quel document fait foi ?** Le notebook exécuté `IANN_optimisation.ipynb` et le CSV qu'il exporte, `resultats_comparaison.csv`. `rapport.md` et `README.md` sont alignés sur ce protocole unique ; les mentions de `MACHINEL.ipynb`, `IANN_optimisation_complete.ipynb` et `resultats_evaluation_finale.csv` ont été supprimées.
3. **Pourquoi l'ANN initial devance-t-il l'ANN Taguchi de 0,0011 d'AUC ?** Les deux ont le même rappel (93,75 %) et la même accuracy (97,65 %) en validation. Le départage se fait à l'AUC (0,9976 contre 0,9965 sur 85 observations), un écart trop faible pour démontrer une supériorité. L'ANN Taguchi reste l'alternative compacte (321 paramètres contre 481).
4. **Comment les ex æquo sont-ils départagés ?** Selon la règle rappel, accuracy, AUC, puis taille ; à égalité stricte, par l'ordre d'énumération de la grille. Plusieurs configurations sont ex æquo (grille ANN, SVM linéaire, KNN `k=3`) : c'est une convention de sélection, pas une preuve d'optimalité.
5. **Y a-t-il une fuite de données ? Un `Pipeline` est-il utilisé ?** Le `StandardScaler` est ajusté sur le train seul, puis appliqué à la validation et au test : la standardisation est sans fuite du test. Aucun modèle n'est enveloppé dans un `Pipeline` complet. L'ANN, le SVM et le KNN sont réglés sur la validation unique, sans pli interne ; la CV interne à 5 plis de Random Forest et XGBoost s'exécute sur le train déjà standardisé, donc les plis partagent le même scaler (pas d'isolation par pli ; sans effet pratique pour les arbres, insensibles à l'échelle). Le test ayant été consulté en partie 4, la comparaison finale est descriptive.
6. **Que vaut un score de 100 % sur 86 observations ?** Intervalle de Wilson 95 % : accuracy [95,72 % ; 100 %], sensibilité [89,28 % ; 100 %], spécificité [93,36 % ; 100 %]. Une erreur de plus coûte 1,16 point d'accuracy, un cancer manqué 3,12 points de rappel. Ce score ne prouve ni supériorité statistique ni généralisation.
7. **Le plan `L21(2^20)` de l'article est-il un vrai plan de Taguchi ?** Non : son Tableau 1 est une matrice 21 × 20 où chaque ligne n'active qu'une colonne (un seul « 1 » par ligne), sans équilibre multi-facteurs, sans S/N ni effets principaux ; le Tableau 2 est un balayage 10–20 neurones sur quatre partitions. Notre partie 3 applique un vrai plan L9(3^4) et critique ce point.

## Références et ressources

1. Rahman, M. A., Muniyandi, R. C., Albashish, D., Rahman, M. M. & Usman, O. L. (2021). *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer*. PeerJ Computer Science, 7:e344. https://doi.org/10.7717/peerj-cs.344 — https://pmc.ncbi.nlm.nih.gov/articles/PMC7924699/
2. Wolberg, W., Mangasarian, O., Street, N. & Street, W. (1993). *Breast Cancer Wisconsin (Diagnostic)*. UCI Machine Learning Repository. https://doi.org/10.24432/C5DW2B
3. Notebook du projet : `IANN_optimisation.ipynb` ; données : `wdbc.data` et `wdbc.names` ; résultats du test exportés par la partie 5 : `resultats_comparaison.csv` ; rapport détaillé : `rapport.md`.

Les graphiques d'exploration, courbes d'apprentissage, effets Taguchi, matrices de confusion, courbes ROC et tableaux comparatifs sont générés dans le notebook. Le rapport, le README et le CSV décrivent tous le même protocole exécuté (un découpage 70/15/15, `SEED = 42`) ; les chiffres d'une version antérieure à 30 découpages, CV répétée ou ensemble de vote ne sont pas conservés.

