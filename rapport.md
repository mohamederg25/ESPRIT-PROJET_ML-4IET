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
| Découpage | 4 partitions explorées, 70/15/15 retenu | 30 découpages stratifiés 70/15/15 (graines 42 à 71) : 398 / 85 / 86 chacun |
| Évaluation | 30 exécutions (98,8 %) et validation croisée 10-fold annoncée (98,7 %) | 30 exécutions par configuration (270 entraînements), 5 plis internes exploratoires pour Random Forest et XGBoost |
| Comparaison | 7 classifieurs issus de la littérature | 7 classifieurs locaux réentraînés sur les mêmes partitions ; comparaison bibliographique séparée |
| Métriques | Accuracy, métriques par classe et ROC | Accuracy, précision, rappel, spécificité, F1, AUC, matrices de confusion |

**Périmètre : reproduction partielle et critique.** Le travail reprend le même jeu de données, la même tâche et la même famille de réseau, mais **pas le protocole complet de l'article**. Sont reproduits : WDBC, les proportions 70/15/15 et le réseau à 15 neurones sigmoïde. Sont adaptés : la standardisation, la sortie logistique unique, l'optimiseur Adam, la recherche d'hyperparamètres, le vrai plan L9 et les classifieurs réentraînés sur 30 partitions stratifiées. Sont omises : les quatre proportions de sélection et la validation croisée 10-fold. Le chiffre de 98,8 % de l'article n'est donc pas reproduit à l'identique.

Le résultat de l'article constitue un benchmark scientifique, mais ce n'est pas une garantie de performance sur un nouveau découpage. Le prétraitement, les choix de paramètres et la stratégie d'évaluation doivent être explicités pour permettre la reproduction. La comparaison avec des scores issus d'autres travaux n'est pas nécessairement équitable lorsque les protocoles diffèrent. Nous adoptons 30 partitions communes aux neuf modèles ; elles se chevauchent et ne constituent pas 30 cohortes indépendantes.

### 1.3 Question de recherche et hypothèses

**Problématique :** comment un réseau de neurones réglé par la méthode de Taguchi se compare-t-il au réseau de l'article et à d'autres classifieurs sur WDBC, à protocole identique ?

Le travail est une **reproduction partielle et critique** de l'article : il ne reproduit pas les quatre proportions de sélection ni la validation croisée 10-fold de l'article. Les parties 2–4 utilisent un découpage de référence (graine 42), la partie 5 réalise 30 partitions stratifiées 70/15/15 et compare neuf configurations sur les mêmes tests de 86 observations. Chaque hypothèse est traitée dans une partie dédiée :

- **H1 (partie 2) :** l'ANN de l'article (15 neurones, sigmoïde, learning rate 0,001) obtient une accuracy élevée sur ce jeu standardisé (environ 97–98 % en validation) ; le chiffre unique de 98,8 % n'est pas reproduit à l'identique sur notre découpage.
- **H2 (partie 3) :** un vrai plan de Taguchi L9(3^4), à quatre facteurs et cinq graines par essai, trouve une configuration de performance comparable à celle de l'article avec un réseau plus compact (10 neurones) et moins d'essais.
- **H3 (parties 4 et 5) :** sept classifieurs classiques réentraînés sur 30 découpages communs peuvent égaler ou dépasser l'ANN ; cette hypothèse est à vérifier empiriquement, sans prétendre à une supériorité statistique ou à une validation externe.

Une règle qui prédit toujours la classe majoritaire bénigne atteint déjà 357/569 = 62,74 % d'accuracy mais ne détecte aucun cas malin. De plus, les distributions de certaines variables se chevauchent : une seule mesure ne suffit pas à séparer parfaitement les classes. Ces observations motivent une classification multivariée et une évaluation allant au-delà de l'accuracy.

### 1.4 Démarche expérimentale

Le travail suit cinq étapes, correspondant aux cinq parties du notebook :

1. Explorer et préparer les données WDBC : audit, EDA, découpage stratifié 70/15/15, standardisation apprise sur le train seul.
2. Construire l'ANN de référence (15 neurones, sigmoïde), le régler par grid search sur la validation et tester l'early stopping.
3. Appliquer un vrai plan de Taguchi L9(3^4) à quatre facteurs, répété sur cinq graines, puis confirmer les réglages sur la validation.
4. Étudier sept autres classifieurs : SVM, KNN, Random Forest, XGBoost, régression logistique, arbre de décision et Naive Bayes.
5. Réentraîner les neuf configurations sur 30 partitions stratifiées et comparer leurs métriques moyennes et écarts-types ; discuter les limites et les écarts avec l'article.

Ce protocole est reproductible (graines 42 à 71). Il adapte les 30 simulations de l'article en 30 partitions stratifiées distinctes, sans reproduire la CV 10-fold. Les tests répétés sont descriptifs et non une validation externe. Le rappel de la classe maligne est particulièrement important dans ce contexte, car un faux négatif correspond à un cas malin classé bénin. Ce travail constitue une étude académique et non un système de diagnostic médical validé.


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

Les 569 observations sont exploitables sans imputation, suppression de doublons ni rééchantillonnage. Toutes les variables explicatives sont conservées. La partie 5 répète le découpage 70/15/15 30 fois et réajuste le scaler sur le train de chaque exécution. Les résultats de la graine 42 des parties 2–4 sont exploratoires. Le notebook, le CSV détaillé et la synthèse font foi.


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

Le réglage Taguchi et le réglage de l'article ont la même accuracy et le même recall sur la validation. L'AUC moyenne du réseau de référence à 15 neurones est très légèrement supérieure (0,9971 contre 0,9968 en moyenne sur les graines ; sur les modèles du découpage exploratoire de référence, 0,9976 contre 0,9965, soit un écart de 0,0011). Cet écart, mesuré sur 85 observations de validation, est trop faible pour démontrer une supériorité. Le pire essai du plan est à la fois moins précis et moins stable.

### 3.6 Conclusion de la partie Taguchi

Sur la validation étudiée, Taguchi retrouve le même niveau d'accuracy avec moins de configurations. Le learning rate 0,001 et la sigmoïde sont les choix les plus favorables dans le plan testé. Entre 10 et 15 neurones, l'accuracy ne change pas : 15 reste défendable si l'on départage par l'AUC, 10 si l'on préfère le réseau le plus petit. L'écart d'AUC de 0,0011 ne suffit pas à conclure à une supériorité ; le classement dépend de la convention de départage (rappel, accuracy, AUC, puis taille).

Le réglage retenu par cette partie est conservé pour l'évaluation finale. Limite : la validation ne contient que 85 patientes, donc une erreur déplace l'accuracy d'environ 1,2 point. La partie 5 devra confirmer ces réglages sur le test, sans les modifier.

## 4. Autres modèles de classification

### 4.1 Rôle de cette partie

Pour situer les performances de l'ANN (partie 2) et de son optimisation par Taguchi (partie 3), nous commençons avec quatre classifieurs complémentaires sur les **mêmes données standardisées** (`X_train_scaled`, `X_val_scaled`, `X_test_scaled`, découpage stratifié 70/15/15 avec `SEED = 42`) : **SVM**, **KNN**, **Random Forest** et **XGBoost**.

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

Les quatre modèles sont complétés par trois baselines en 4.8 ; les premiers résultats restent exploratoires.




### 4.8 Régression logistique, arbre de décision et Naive Bayes

La régression logistique (C = 1, max_iter = 2000) est une baseline probabiliste linéaire ; l'arbre de décision (profondeur 5) produit des règles interprétables et limite la complexité ; Naive Bayes gaussien (var_smoothing = 1e-9) représente une famille probabiliste rapide. Ces trois modèles, ajoutés à SVM, KNN, Random Forest et XGBoost, donnent sept classifieurs de comparaison. Avec les deux ANN, neuf configurations sont évaluées. Les réglages des trois nouveaux modèles sont fixés comme baselines et non optimisés par recherche exhaustive.

## 5. Évaluation et comparaison des résultats 

### 5.1 Protocole : 30 exécutions

L'article de Rahman et al. (2021) rapporte 30 simulations (table 3) et sept méthodes publiées (table 6). Pour éviter de fonder notre analyse sur un seul découpage, nous utilisons les graines 42 à 71 pour 30 partitions stratifiées 70/15/15 (398 train, 85 validation, 86 test). Pour chacune, les neuf configurations partagent exactement les mêmes données. Le scaler est ajusté sur le train uniquement et les modèles sont reconstruits et entraînés à chaque exécution. Aucune optimisation n'est effectuée sur les tests répétés.

Les hyperparamètres des ANN et des quatre premiers classifieurs proviennent des parties 2–4 ; les trois nouveaux modèles utilisent les paramètres de référence décrits en 4.8. Les garder fixes permet de mesurer la variabilité due au découpage et à l'initialisation. En revanche, le réglage initial a utilisé WDBC : ce n'est pas une validation imbriquée ni une estimation complètement indépendante du processus de sélection.

**Total : 30 × 9 = 270 entraînements et évaluations.** Les résultats détaillés sont enregistrés dans `resultats_par_execution.csv` (270 lignes) et les synthèses dans `resultats_comparaison.csv` (9 lignes).

### 5.2 Métriques et règles de comparaison

On calcule accuracy, précision, rappel malin, spécificité, F1-score et ROC-AUC. La classe positive est M = 1. Le rappel est prioritaire, car FN représente un cas malin classé bénin. Moyenne, écart-type (en points de pourcentage sauf l'AUC), minimum et maximum décrivent les 30 résultats. Le meilleur candidat est choisi par rappel moyen de validation, puis accuracy et AUC de validation. Les résultats sur les tests restent descriptifs.

| Métrique | Formule ou définition |
| --- | --- |
| Accuracy | (VP + VN) / total |
| Précision | VP / (VP + FP) |
| Rappel / sensibilité | VP / (VP + FN) |
| Spécificité | VN / (VN + FP) |
| F1 | 2 × précision × rappel / (précision + rappel) |
| AUC | Aire sous la ROC, tous seuils de décision |

### 5.3 Résultats moyens sur 30 tests

Les valeurs suivantes ont été calculées à partir des 270 évaluations (86 observations par modèle et exécution). Chaque score est présenté sous la forme moyenne ± écart-type entre exécutions.

| Modèle | Accuracy (%) | Précision (%) | Recall (%) | Spécificité (%) | F1 (%) | AUC |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| SVM | 98,02 ± 1,34 | 98,54 ± 2,12 | 96,15 ± 2,68 | 99,14 ± 1,26 | 97,30 ± 1,82 | 0,9961 ± 0,0061 |
| ANN Taguchi (10) | 98,10 ± 1,57 | 98,37 ± 2,58 | 96,56 ± 3,32 | 99,01 ± 1,59 | 97,41 ± 2,14 | 0,9964 ± 0,0052 |
| ANN initial (15) | 98,06 ± 1,63 | 98,27 ± 2,57 | 96,56 ± 3,52 | 98,95 ± 1,59 | 97,36 ± 2,24 | 0,9959 ± 0,0058 |
| Régression logistique | 97,87 ± 1,50 | 98,14 ± 2,37 | 96,15 ± 3,25 | 98,89 ± 1,43 | 97,09 ± 2,06 | 0,9956 ± 0,0060 |
| XGBoost | 96,67 ± 1,92 | 96,13 ± 3,59 | 95,00 ± 3,54 | 97,65 ± 2,23 | 95,50 ± 2,59 | 0,9941 ± 0,0065 |
| Random Forest | 96,16 ± 1,91 | 95,03 ± 3,63 | 94,79 ± 3,70 | 96,98 ± 2,36 | 94,84 ± 2,59 | 0,9909 ± 0,0112 |
| KNN | 96,51 ± 1,98 | 98,26 ± 2,23 | 92,29 ± 4,62 | 99,01 ± 1,26 | 95,12 ± 2,82 | 0,9832 ± 0,0145 |
| Arbre de décision | 93,99 ± 2,03 | 91,91 ± 4,61 | 92,29 ± 3,91 | 95,00 ± 3,19 | 91,98 ± 2,60 | 0,9391 ± 0,0229 |
| Naive Bayes | 93,68 ± 2,20 | 92,73 ± 4,12 | 90,31 ± 4,67 | 95,68 ± 2,72 | 91,39 ± 3,02 | 0,9882 ± 0,0089 |

La meilleure accuracy moyenne observée est celle de **ANN Taguchi (10)** (98,10 %). Le meilleur rappel moyen de test est partagé par **ANN Taguchi (10) et ANN initial (15)** (96,56 %). Selon la règle de classement sur la validation moyenne, le candidat retenu est **SVM**. Des écarts faibles ne prouvent pas une supériorité statistique.

### 5.4 Dispersion, matrices de confusion et ROC

Les courbes des 30 accuracies, les distributions et les barres d'écart-type figurent dans le notebook. Elles mettent en évidence la stabilité et les écarts entre modèles. La matrice de confusion moyenne calcule la moyenne des VN, FP, FN et VP à travers 30 tests de même taille.

| Modèle | Accuracy min (%) | Accuracy max (%) | FN moyen | FP moyen |
| --- | ---: | ---: | ---: | ---: |
| SVM | 95,35 | 100,00 | 1,23 | 0,47 |
| ANN Taguchi (10) | 95,35 | 100,00 | 1,10 | 0,53 |
| ANN initial (15) | 94,19 | 100,00 | 1,10 | 0,57 |
| Régression logistique | 94,19 | 100,00 | 1,23 | 0,60 |
| XGBoost | 93,02 | 100,00 | 1,60 | 1,27 |
| Random Forest | 93,02 | 98,84 | 1,67 | 1,63 |
| KNN | 93,02 | 100,00 | 2,47 | 0,53 |
| Arbre de décision | 89,53 | 97,67 | 2,47 | 2,70 |
| Naive Bayes | 89,53 | 97,67 | 3,10 | 2,33 |

**ANN Taguchi (10) et ANN initial (15)** obtiennent le plus faible nombre moyen de faux négatifs. Les ROC sont construites pour chaque exécution puis moyennées sur une grille commune de FPR, avec un zoom près du coin supérieur gauche. L'AUC moyenne est la moyenne des 30 AUC individuelles. Les sommes issues des 30 partitions ne représentent pas des patientes distinctes, puisque les partitions se chevauchent.

### 5.5 Comparaison de l'ANN initial et de Taguchi

| Critère | ANN initial | ANN Taguchi |
| --- | ---: | ---: |
| Neurones cachés | 15 | 10 |
| Paramètres (poids et biais) | 481 | 321 |
| Accuracy moyenne (%) | 98,06 | 98,10 |
| Écart-type accuracy (points) | 1,63 | 1,57 |
| Recall moyen (%) | 96,56 | 96,56 |
| F1 moyen (%) | 97,36 | 97,41 |

Le nombre de paramètres diminue de 33,3 %. L'écart moyen d'accuracy Taguchi − ANN est de 0,04 point(s). Les comparaisons appariées dans le notebook montrent si Taguchi fait mieux, autant ou moins bien selon l'exécution. Le bénéfice démontré de Taguchi est la compacité ; toute supériorité en performance demanderait une confirmation.

### 5.6 Comparaison aux sept méthodes publiées (table 6 de l'article)

Les sept classifieurs locaux ne sont pas des réimplémentations exactes des méthodes hybrides publiées ; les deux comparaisons sont donc séparées.

| Référence | Méthode | Accuracy rapportée (%) |
| --- | --- | ---: |
| Aalaei et al. (2016) | GA-ANN | 96,50 |
| Salama & Abdelhalim (2012) | SMO | 97,70 |
| Xue et al. (2014) | PSO | 92,98 |
| Nekkaa & Boughaci (2015) | MA+SVM | 97,88 |
| Quy et al. (2020) | APSO-NN | 98,24 |
| Amrane et al. (2018) | KNN | 97,51 |
| Abdar et al. (2020) | SV-NB-3-MetaClassifier | 98,07 |
| Rahman et al. (2021) | IANN (article) | 98,80 |

Notre ANN initial obtient 98,06 % et notre ANN Taguchi 98,10 % sur 30 découpages. Ces chiffres ne sont pas directement comparables à 98,80 % de l'article : les implémentations et protocoles diffèrent.

### 5.7 Limites et perspectives

- Les 30 partitions sont stratifiées mais se chevauchent : ce ne sont pas 30 cohortes indépendantes.
- Les hyperparamètres ont été réglés lors de l'étude exploratoire sur WDBC ; l'évaluation des configurations fixes ne remplace pas une validation croisée imbriquée.
- Les trois nouveaux classifieurs utilisent des baselines fixées, alors que les autres ont bénéficié d'un réglage exploratoire.
- Une étude sur un autre dataset et une étude de calibration sont nécessaires avant une utilisation clinique.

## Conclusion générale

Ce projet a étudié la classification binaire sur le jeu WDBC en comparant l'ANN initial, l'ANN optimisé par Taguchi et sept autres classifieurs. L'évaluation finale a effectué **30 exécutions par modèle, soit 270 entraînements et évaluations**, avec des partitions stratifiées communes. Ce protocole donne une estimation de la stabilité plus informative qu'un seul score.

L'ANN initial obtient 98,06 % d'accuracy moyenne (écart-type 1,63 points), contre 98,10 % (écart-type 1,57 points) pour Taguchi. Le réseau Taguchi utilise 321 paramètres au lieu de 481, soit 33,3 % de moins. **ANN Taguchi (10)** obtient la meilleure accuracy moyenne observée (98,10 %), tandis que **SVM** est le candidat retenu à partir de la validation moyenne.

La comparaison avec les 98,8 % publiés est informative, mais les protocoles diffèrent. Les 30 partitions se chevauchent, et les hyperparamètres ont été déterminés dans une étude exploratoire sur WDBC : une validation croisée imbriquée ou un jeu externe indépendant serait nécessaire pour confirmer une supériorité et la généralisation. Cette expérience n'est pas un outil médical validé.

## Questions méthodologiques — réponses synthétiques

1. **Pourquoi 30 exécutions ?** Pour mesurer la variabilité liée au découpage et à l'initialisation, plutôt que présenter le seul score de 100 % de la graine 42. Chaque modèle est réentraîné 30 fois. Les quatre proportions de sélection, la CV 10-fold de l'article et l'ensemble de vote ne sont pas reproduits.
2. **Quel document fait foi ?** Le notebook `IANN_optimisation.ipynb`, le CSV détaillé `resultats_par_execution.csv` (270 lignes) et la synthèse `resultats_comparaison.csv` (9 lignes).
3. **Quel est le meilleur modèle ?** Taguchi a la meilleure accuracy moyenne de test (98,10 %), l'ANN initial 98,06 %. Les deux ont le même rappel moyen (96,56 %). Le SVM arrive premier sur la validation moyenne selon la règle prédéfinie ; aucune différence faible ne prouve une supériorité statistique.
4. **Comment départager ?** Rappel moyen de validation, puis accuracy et AUC moyennes de validation. Les écarts entre les tests sont descriptifs.
5. **Y a-t-il une fuite ?** Le scaler est ajusté sur le train de chaque partition. Les plis internes exploratoires RF/XGBoost exploitent le train déjà standardisé ; les réglages ont été choisis sur WDBC. Une validation imbriquée serait nécessaire pour une estimation indépendante de la sélection.
6. **Que vaut 100 % sur 86 observations ?** Ce score isolé de la graine 42 ne décrit pas la robustesse. Les 30 résultats moyens, dispersion et courbes sont fournis ; les partitions se chevauchent.
7. **Pourquoi L9 ?** Le plan de Taguchi L9 à quatre facteurs et trois niveaux permet de calculer les effets principaux et le rapport signal/bruit, contrairement au simple balayage du nombre de neurones. Les cinq graines par essai Taguchi sont distinctes des 30 partitions d'évaluation finale.

## Références et ressources

1. Rahman et al. (2021). *Artificial neural network with Taguchi method for robust classification model to improve classification accuracy of breast cancer*. PeerJ Computer Science, 7:e344. DOI : https://doi.org/10.7717/peerj-cs.344 (tables 3 et 6).
2. Wisconsin Diagnostic Breast Cancer (WDBC), UCI Machine Learning Repository. DOI : https://doi.org/10.24432/C5DW2B.
3. Notebook : `IANN_optimisation.ipynb`. Données : `wdbc.data` et `wdbc.names`. Résultats : `resultats_par_execution.csv` et `resultats_comparaison.csv`.

Exécution finale vérifiée avec Python 3.12, scikit-learn 1.8.0 et XGBoost 3.5.0. Les six figures de la nouvelle partie 5 sont intégrées dans le notebook.
