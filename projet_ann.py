# =====================================================================
# Projet 1 : Réseau de neurones (ANN) pour classer les tumeurs du sein
# Bénigne (0) ou maligne (1) - dataset WDBC
# Article de référence : Rahman et al. (2021), PeerJ Computer Science
# =====================================================================

import os
import warnings
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

from sklearn.datasets import load_breast_cancer
from sklearn.model_selection import train_test_split, StratifiedKFold, cross_validate, cross_val_predict
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import make_pipeline
from sklearn.neural_network import MLPClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.neighbors import KNeighborsClassifier
from sklearn.svm import SVC
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import RandomForestClassifier, GradientBoostingClassifier
from sklearn.decomposition import PCA
from sklearn.inspection import permutation_importance
from sklearn.metrics import (accuracy_score, precision_score, recall_score, f1_score,
                             roc_auc_score, confusion_matrix,
                             ConfusionMatrixDisplay, RocCurveDisplay)

warnings.filterwarnings("ignore")         # cache les avertissements techniques
os.makedirs("figures", exist_ok=True)     # dossier pour les figures
os.makedirs("resultats", exist_ok=True)   # dossier pour les tableaux
SEED = 42                                 # même résultat à chaque exécution


# ---------------------------------------------------------------------
# 1. CHARGER LES DONNÉES
# ---------------------------------------------------------------------
data = load_breast_cancer(as_frame=True)
X = data.data                             # 569 tumeurs x 30 variables
y = 1 - data.target                       # on inverse pour avoir : 1 = maligne, 0 = bénigne

print("Nombre de tumeurs :", X.shape[0])
print("Nombre de variables :", X.shape[1])
print("Bénignes :", (y == 0).sum(), "| Malignes :", (y == 1).sum())
print("Valeurs manquantes :", X.isnull().sum().sum())


# ---------------------------------------------------------------------
# 2. EXPLORER LES DONNÉES
# ---------------------------------------------------------------------
# 2.1 Combien de tumeurs dans chaque classe
plt.figure()
plt.bar(["Bénigne", "Maligne"], [(y == 0).sum(), (y == 1).sum()], color=["pink", "purple"])
plt.title("Répartition des classes")
plt.ylabel("Nombre de tumeurs")
plt.savefig("figures/01_repartition_classes.png")
plt.show()                                # affiche la figure

# 2.2 Comparer bénigne et maligne pour 4 variables
variables = ["mean radius", "mean area", "mean concavity", "mean concave points"]
plt.figure(figsize=(10, 3))
for i, var in enumerate(variables):
    plt.subplot(1, 4, i + 1)
    plt.boxplot([X[var][y == 0], X[var][y == 1]])
    plt.xticks([1, 2], ["Bénigne", "Maligne"])
    plt.title(var)
plt.tight_layout()
plt.savefig("figures/02_boxplots.png")
plt.show()                                # affiche la figure

# 2.3 Corrélations entre les 10 variables "mean"
colonnes_mean = X.columns[:10]
correlation = X[colonnes_mean].corr()
plt.figure(figsize=(7, 6))
plt.imshow(correlation, cmap="RdPu")
plt.colorbar()
plt.xticks(range(10), colonnes_mean, rotation=90)
plt.yticks(range(10), colonnes_mean)
plt.title("Corrélations entre les variables")
plt.tight_layout()
plt.savefig("figures/03_correlations.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 3. DÉCOUPER LES DONNÉES : 70 % train, 15 % validation, 15 % test
# ---------------------------------------------------------------------
X_train, X_reste, y_train, y_reste = train_test_split(X, y, test_size=0.30, stratify=y, random_state=SEED)
X_val, X_test, y_val, y_test = train_test_split(X_reste, y_reste, test_size=0.50, stratify=y_reste, random_state=SEED)
print("\nTrain :", len(X_train), "| Validation :", len(X_val), "| Test :", len(X_test))


# ---------------------------------------------------------------------
# 4. STANDARDISER : moyenne = 0, écart-type = 1
# ---------------------------------------------------------------------
scaler = StandardScaler()
X_train = scaler.fit_transform(X_train)   # le scaler apprend uniquement sur le train
X_val = scaler.transform(X_val)           # puis on applique la même transformation
X_test = scaler.transform(X_test)


# ---------------------------------------------------------------------
# 5. ANN DE BASE : 30 entrées -> 15 neurones (sigmoïde) -> 1 sortie
# ---------------------------------------------------------------------
ann = MLPClassifier(hidden_layer_sizes=(15,), activation="logistic", max_iter=2000, random_state=SEED)
ann.fit(X_train, y_train)
print("\nANN de base - accuracy validation :", round(ann.score(X_val, y_val), 4))


# ---------------------------------------------------------------------
# 6. HYPERPARAMETER TUNING : on teste 66 réglages sur la validation
# ---------------------------------------------------------------------
resultats = []
for activation in ["logistic", "relu", "tanh"]:
    for lr in [0.001, 0.01]:
        for neurones in range(10, 21):
            modele = MLPClassifier(hidden_layer_sizes=(neurones,), activation=activation,
                                   learning_rate_init=lr, max_iter=2000, random_state=SEED)
            modele.fit(X_train, y_train)
            acc = modele.score(X_val, y_val)
            auc = roc_auc_score(y_val, modele.predict_proba(X_val)[:, 1])
            resultats.append([neurones, activation, lr, acc, auc])

tuning = pd.DataFrame(resultats, columns=["neurones", "activation", "learning_rate", "acc_val", "auc_val"])
# Le meilleur : plus grande accuracy, puis plus grande AUC, puis moins de neurones
tuning = tuning.sort_values(["acc_val", "auc_val", "neurones"], ascending=[False, False, True])
tuning.to_csv("resultats/tuning.csv", index=False)
print("\nLes 5 meilleurs réglages :")
print(tuning.head(5))

meilleur = tuning.iloc[0]
NEURONES = int(meilleur["neurones"])
ACTIVATION = meilleur["activation"]
LR = meilleur["learning_rate"]
print("Choix :", NEURONES, "neurones,", ACTIVATION, ", learning rate", LR)

# Figure : accuracy selon le nombre de neurones (avec le meilleur learning rate)
plt.figure()
for activation in ["logistic", "relu", "tanh"]:
    t = tuning[(tuning.activation == activation) & (tuning.learning_rate == LR)].sort_values("neurones")
    plt.plot(t.neurones, t.acc_val, marker="o", label=activation)
plt.xlabel("Nombre de neurones")
plt.ylabel("Accuracy validation")
plt.title("Tuning (learning rate = " + str(LR) + ")")
plt.legend()
plt.savefig("figures/04_tuning.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 7. ÉVALUATION FINALE SUR LE TEST
# ---------------------------------------------------------------------
ann = MLPClassifier(hidden_layer_sizes=(NEURONES,), activation=ACTIVATION,
                    learning_rate_init=LR, max_iter=2000, random_state=SEED)
ann.fit(X_train, y_train)

y_pred = ann.predict(X_test)                  # classe prédite : 0 ou 1
y_proba = ann.predict_proba(X_test)[:, 1]     # probabilité d'être maligne

print("\n--- Résultats sur le test ---")
print("Accuracy  :", round(accuracy_score(y_test, y_pred), 4))
print("Precision :", round(precision_score(y_test, y_pred), 4))
print("Recall    :", round(recall_score(y_test, y_pred), 4))
print("F1-score  :", round(f1_score(y_test, y_pred), 4))
print("ROC-AUC   :", round(roc_auc_score(y_test, y_proba), 4))
print("Matrice de confusion :\n", confusion_matrix(y_test, y_pred))
print("Nombre d'epochs :", ann.n_iter_)

ConfusionMatrixDisplay.from_predictions(y_test, y_pred, display_labels=["Bénigne", "Maligne"], cmap="RdPu")
plt.title("Matrice de confusion (test)")
plt.savefig("figures/05_matrice_confusion.png")
plt.show()                                # affiche la figure

RocCurveDisplay.from_predictions(y_test, y_proba, name="ANN")
plt.plot([0, 1], [0, 1], "--", color="grey")
plt.title("Courbe ROC (test)")
plt.savefig("figures/06_courbe_roc.png")
plt.show()                                # affiche la figure

plt.figure()
plt.plot(ann.loss_curve_)
plt.xlabel("Epoch")
plt.ylabel("Coût (erreur)")
plt.title("Le coût diminue pendant l'apprentissage")
plt.savefig("figures/07_courbe_cout.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 8. ROBUSTESSE : on refait tout 30 fois avec des découpages différents
# ---------------------------------------------------------------------
liste_acc = []
liste_recall = []
for i in range(30):
    Xa, Xb, ya, yb = train_test_split(X, y, test_size=0.15, stratify=y, random_state=i)
    sc = StandardScaler()
    Xa = sc.fit_transform(Xa)
    Xb = sc.transform(Xb)
    modele = MLPClassifier(hidden_layer_sizes=(NEURONES,), activation=ACTIVATION,
                           learning_rate_init=LR, max_iter=2000, random_state=i)
    modele.fit(Xa, ya)
    pred = modele.predict(Xb)
    liste_acc.append(accuracy_score(yb, pred))
    liste_recall.append(recall_score(yb, pred))

print("\n--- 30 exécutions ---")
print("Accuracy moyenne :", round(np.mean(liste_acc), 4), "+/-", round(np.std(liste_acc), 4))
print("Recall moyen     :", round(np.mean(liste_recall), 4), "+/-", round(np.std(liste_recall), 4))

plt.figure()
plt.boxplot([liste_acc, liste_recall])
plt.xticks([1, 2], ["Accuracy", "Recall"])
plt.axhline(0.988, linestyle="--", color="grey", label="Article : 98,8 %")
plt.title("Résultats sur 30 exécutions")
plt.legend()
plt.savefig("figures/08_robustesse_30_runs.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 9. VALIDATION CROISÉE 10-FOLD ET COMPARAISON AVEC D'AUTRES MODÈLES
# ---------------------------------------------------------------------
modeles = {
    "ANN": MLPClassifier(hidden_layer_sizes=(NEURONES,), activation=ACTIVATION,
                         learning_rate_init=LR, max_iter=2000, random_state=SEED),
    "Régression logistique": LogisticRegression(max_iter=5000),
    "KNN": KNeighborsClassifier(n_neighbors=5),
    "SVM": SVC(random_state=SEED),
    "Arbre de décision": DecisionTreeClassifier(random_state=SEED),
    "Random Forest": RandomForestClassifier(random_state=SEED),
    "Gradient Boosting": GradientBoostingClassifier(random_state=SEED),
}
cv = StratifiedKFold(n_splits=10, shuffle=True, random_state=SEED)   # les mêmes 10 parties pour tous

lignes = []
for nom, modele in modeles.items():
    pipe = make_pipeline(StandardScaler(), modele)                   # standardisation dans chaque fold
    scores = cross_validate(pipe, X, y, cv=cv, scoring=["accuracy", "recall", "f1", "roc_auc"])
    lignes.append([nom,
                   scores["test_accuracy"].mean(), scores["test_accuracy"].std(),
                   scores["test_recall"].mean(), scores["test_f1"].mean(), scores["test_roc_auc"].mean()])

comparaison = pd.DataFrame(lignes, columns=["Modèle", "Accuracy", "Ecart-type", "Recall", "F1", "ROC-AUC"])
comparaison = comparaison.sort_values("Accuracy", ascending=False)
comparaison.round(4).to_csv("resultats/comparaison_modeles.csv", index=False)
print("\n--- Validation croisée 10-fold ---")
print(comparaison.round(4))

plt.figure(figsize=(7, 4))
plt.barh(comparaison["Modèle"], comparaison["Accuracy"], xerr=comparaison["Ecart-type"], color="pink")
plt.axvline(0.987, linestyle="--", color="grey", label="Article : 98,7 %")
plt.xlim(0.85, 1)
plt.xlabel("Accuracy moyenne (10-fold)")
plt.title("Comparaison des modèles")
plt.legend()
plt.tight_layout()
plt.savefig("figures/09_comparaison.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 10. SEUIL DE DÉCISION : moins de cancers manqués ?
# ---------------------------------------------------------------------
pipe = make_pipeline(StandardScaler(), modeles["ANN"])
proba = cross_val_predict(pipe, X, y, cv=cv, method="predict_proba")[:, 1]   # chaque tumeur prédite sans l'avoir vue

print("\n--- Effet du seuil (569 tumeurs) ---")
liste_seuils = [0.2, 0.3, 0.4, 0.5, 0.6]
liste_fn = []
liste_fp = []
for seuil in liste_seuils:
    pred = (proba >= seuil).astype(int)                   # maligne si probabilité >= seuil
    vn, fp, fn, vp = confusion_matrix(y, pred).ravel()
    liste_fn.append(fn)
    liste_fp.append(fp)
    print("Seuil", seuil, ": cancers manqués (FN) =", fn, "| fausses alertes (FP) =", fp)

plt.figure()
plt.plot(liste_seuils, liste_fn, marker="o", label="Faux négatifs (cancers manqués)")
plt.plot(liste_seuils, liste_fp, marker="o", label="Faux positifs (fausses alertes)")
plt.xlabel("Seuil de décision")
plt.ylabel("Nombre d'erreurs")
plt.title("Effet du seuil de décision")
plt.legend()
plt.savefig("figures/10_seuil.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 11. IMPORTANCE DES VARIABLES : quelles mesures comptent le plus ?
# ---------------------------------------------------------------------
# On mélange une variable à la fois : si l'erreur augmente beaucoup, la variable est importante
X_nouveau = np.vstack([X_val, X_test])                 # tumeurs que l'ANN n'a pas vues
y_nouveau = pd.concat([y_val, y_test])
imp = permutation_importance(ann, X_nouveau, y_nouveau, scoring="neg_log_loss", n_repeats=30, random_state=SEED)
importance = pd.Series(imp.importances_mean, index=X.columns).sort_values(ascending=False)
importance.round(4).to_csv("resultats/importance_variables.csv")
print("\n--- Les 5 variables les plus importantes ---")
print(importance.head(5).round(4))

plt.figure(figsize=(7, 4))
importance.head(10).sort_values().plot(kind="barh", color="purple")
plt.xlabel("Hausse de l'erreur quand la variable est mélangée")
plt.title("Les 10 variables les plus importantes")
plt.tight_layout()
plt.savefig("figures/11_importance.png")
plt.show()                                # affiche la figure


# ---------------------------------------------------------------------
# 12. ACP : voir les 569 tumeurs en 2 dimensions
# ---------------------------------------------------------------------
X_standard = StandardScaler().fit_transform(X)
pca = PCA(n_components=2)
X_2d = pca.fit_transform(X_standard)
print("\nACP - part de l'information gardée :", pca.explained_variance_ratio_.round(3))

plt.figure()
plt.scatter(X_2d[y == 0, 0], X_2d[y == 0, 1], s=10, color="pink", label="Bénigne")
plt.scatter(X_2d[y == 1, 0], X_2d[y == 1, 1], s=10, color="purple", label="Maligne")
plt.xlabel("PC1")
plt.ylabel("PC2")
plt.title("ACP : les tumeurs en 2D")
plt.legend()
plt.savefig("figures/12_acp.png")
plt.show()                                # affiche la figure

# ---------------------------------------------------------------------
# 13. BONUS : l'ANN donne son avis sur 5 patientes du test
# ---------------------------------------------------------------------
print("\n--- Bonus : 5 patientes que l'ANN n'a jamais vues ---")
for i in range(5):
    proba_maligne = ann.predict_proba(X_test[i:i + 1])[0, 1]     # probabilité d'être maligne
    if proba_maligne >= 0.5:
        decision = "MALIGNE"
    else:
        decision = "BÉNIGNE"
    if y_test.iloc[i] == 1:
        vraie_reponse = "MALIGNE"
    else:
        vraie_reponse = "BÉNIGNE"
    print("Patiente", i + 1, ": probabilité maligne =", round(proba_maligne * 100, 1), "%",
          "-> décision :", decision, "| vraie réponse :", vraie_reponse)


# ---------------------------------------------------------------------
# 14. BONUS : early stopping (régularisation vue en cours)
# ---------------------------------------------------------------------
# L'ANN garde 15 % du train pour se surveiller, et s'arrête tout seul
# quand le score sur cette partie ne s'améliore plus pendant 20 epochs
ann_es = MLPClassifier(hidden_layer_sizes=(NEURONES,), activation=ACTIVATION, learning_rate_init=LR,
                       max_iter=2000, early_stopping=True, validation_fraction=0.15,
                       n_iter_no_change=20, random_state=SEED)
ann_es.fit(X_train, y_train)

pipe_es = make_pipeline(StandardScaler(), ann_es)
acc_es = cross_validate(pipe_es, X, y, cv=cv, scoring="accuracy")["test_score"].mean()
acc_normal = comparaison.loc[comparaison["Modèle"] == "ANN", "Accuracy"].values[0]

print("\n--- Bonus : early stopping ---")
print("ANN normal         :", ann.n_iter_, "epochs | accuracy 10-fold =", round(acc_normal, 4))
print("ANN early stopping :", ann_es.n_iter_, "epochs | accuracy 10-fold =", round(acc_es, 4))

plt.figure()
plt.plot(ann.loss_curve_, label="ANN normal (" + str(ann.n_iter_) + " epochs)")
plt.plot(ann_es.loss_curve_, label="Early stopping (" + str(ann_es.n_iter_) + " epochs)")
plt.xlabel("Epoch")
plt.ylabel("Coût (erreur)")
plt.title("Early stopping : l'apprentissage s'arrête plus tôt")
plt.legend()
plt.savefig("figures/13_early_stopping.png")
plt.show()                                # affiche la figure

print("\nTerminé. Figures dans 'figures/', tableaux dans 'resultats/'.")
