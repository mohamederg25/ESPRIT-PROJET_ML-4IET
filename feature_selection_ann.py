"""
Sélection de variables (Feature Selection) + ANN (15 neurones)
Dataset : Wisconsin Diagnostic Breast Cancer (WDBC)
"""

import os
import time
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.feature_selection import SelectKBest, f_classif, RFE
from sklearn.linear_model import LogisticRegression
from sklearn.neural_network import MLPClassifier
from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    roc_auc_score,
)

SEED = 42

FEATURE_NAMES = [
    "radius_mean", "texture_mean", "perimeter_mean", "area_mean", "smoothness_mean",
    "compactness_mean", "concavity_mean", "concave_points_mean", "symmetry_mean", "fractal_dimension_mean",
    "radius_se", "texture_se", "perimeter_se", "area_se", "smoothness_se",
    "compactness_se", "concavity_se", "concave_points_se", "symmetry_se", "fractal_dimension_se",
    "radius_worst", "texture_worst", "perimeter_worst", "area_worst", "smoothness_worst",
    "compactness_worst", "concavity_worst", "concave_points_worst", "symmetry_worst", "fractal_dimension_worst",
]


def load_wdbc(path: str = "wdbc.data"):
    """Charge wdbc.data et retourne X (DataFrame) et y (Series: M=1, B=0)."""
    cols = ["id", "diagnosis"] + FEATURE_NAMES
    df = pd.read_csv(path, header=None, names=cols)
    X = df[FEATURE_NAMES]
    y = df["diagnosis"].map({"M": 1, "B": 0})
    return X, y


def evaluate_ann(X_train, X_test, y_train, y_test):
    """Entraîne un ANN (1 couche cachée de 15 neurones) et retourne ses métriques."""
    t0 = time.perf_counter()
    ann = MLPClassifier(
        hidden_layer_sizes=(15,),
        activation="logistic",
        solver="adam",
        max_iter=1000,
        random_state=SEED,
    )
    ann.fit(X_train, y_train)
    train_time = time.perf_counter() - t0

    y_pred = ann.predict(X_test)
    y_prob = ann.predict_proba(X_test)[:, 1]

    return {
        "accuracy": accuracy_score(y_test, y_pred),
        "precision": precision_score(y_test, y_pred),
        "recall": recall_score(y_test, y_pred),
        "f1_score": f1_score(y_test, y_pred),
        "roc_auc": roc_auc_score(y_test, y_prob),
        "train_time_s": round(train_time, 4),
    }


def main():
    os.makedirs("resultats_zied", exist_ok=True)

    X, y = load_wdbc("wdbc.data")
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.20, stratify=y, random_state=SEED
    )

    scaler = StandardScaler()
    X_train_sc = scaler.fit_transform(X_train)
    X_test_sc = scaler.transform(X_test)

    k_values = [5, 10, 15, 20, 30]
    results = []

    for k in k_values:
        if k == 30:
            metrics = evaluate_ann(X_train_sc, X_test_sc, y_train, y_test)
            results.append({"methode": "Toutes (Baseline)", "k": 30, **metrics})
            continue

        # 1) SelectKBest (ANOVA f_classif)
        skb = SelectKBest(score_func=f_classif, k=k)
        X_tr_skb = skb.fit_transform(X_train_sc, y_train)
        X_te_skb = skb.transform(X_test_sc)
        m_skb = evaluate_ann(X_tr_skb, X_te_skb, y_train, y_test)
        results.append({"methode": "SelectKBest", "k": k, **m_skb})

        # 2) RFE (Recursive Feature Elimination)
        rfe = RFE(
            estimator=LogisticRegression(max_iter=1000, random_state=SEED),
            n_features_to_select=k,
        )
        X_tr_rfe = rfe.fit_transform(X_train_sc, y_train)
        X_te_rfe = rfe.transform(X_test_sc)
        m_rfe = evaluate_ann(X_tr_rfe, X_te_rfe, y_train, y_test)
        results.append({"methode": "RFE", "k": k, **m_rfe})

    df_res = pd.DataFrame(results)
    csv_path = os.path.join("resultats_zied", "comparaison_feature_selection.csv")
    df_res.to_csv(csv_path, index=False)
    print("\n=== Résultats Sélection de Variables + ANN (15 neurones) ===")
    print(df_res.to_string(index=False))

    # Graphique comparatif
    fig, ax = plt.subplots(figsize=(8, 5))
    for methode in ["SelectKBest", "RFE"]:
        sub = df_res[df_res["methode"] == methode]
        ax.plot(sub["k"], sub["accuracy"] * 100, marker="o", label=methode)

    baseline_acc = df_res[df_res["k"] == 30]["accuracy"].values[0] * 100
    ax.axhline(baseline_acc, color="gray", linestyle="--", label=f"Baseline 30 vars ({baseline_acc:.2f}%)")

    ax.set_title("Accuracy de l'ANN (15 neurones) selon le nombre de variables")
    ax.set_xlabel("Nombre de variables sélectionnées (k)")
    ax.set_ylabel("Accuracy (%)")
    ax.set_xticks(k_values)
    ax.grid(True, alpha=0.3)
    ax.legend()
    plt.tight_layout()

    fig_path = os.path.join("resultats_zied", "comparaison_feature_selection.png")
    plt.savefig(fig_path, dpi=150)
    print(f"\nFichiers générés :\n- {csv_path}\n- {fig_path}")


if __name__ == "__main__":
    main()
