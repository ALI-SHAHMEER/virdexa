"""
Virdexa -- IEEE paper ML benchmark.

Loads app/ml/data/real_pakistan_sentinel2.csv (1,786 observations, 99
sampling locations), derives the Healthy/Stressed/Diseased tertile proxy
target exactly as described in the paper, and evaluates five classifiers
under a location-grouped train/test split plus nested location-grouped
cross-validation.

Outputs go to paper_results/: metric tables (CSV + JSON) and the four
figures used in the manuscript (JPEG, no baked-in titles since the LaTeX
\\caption already provides them).
"""
import json
import os
import warnings

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
from sklearn.ensemble import GradientBoostingClassifier, RandomForestClassifier
from sklearn.metrics import (
    accuracy_score,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
)
from sklearn.model_selection import GridSearchCV, GroupShuffleSplit, StratifiedGroupKFold
from sklearn.neighbors import KNeighborsClassifier
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import LabelEncoder, StandardScaler
from sklearn.svm import SVC
from xgboost import XGBClassifier

warnings.filterwarnings("ignore")
np.random.seed(42)

DATA_PATH = "app/ml/data/real_pakistan_sentinel2.csv"
OUT = "paper_results"
os.makedirs(OUT, exist_ok=True)

FEATURES = ["ndvi", "evi", "ndwi", "ndre", "lai", "bsi", "ndvi_std", "ndvi_min", "ndvi_max"]
FEATURE_LABELS = {
    "ndvi": "NDVI", "evi": "EVI", "ndwi": "NDWI", "ndre": "NDRE", "lai": "LAI",
    "bsi": "BSI", "ndvi_std": "NDVI_std", "ndvi_min": "NDVI_min", "ndvi_max": "NDVI_max",
}
CLASS_ORDER = ["Diseased", "Healthy", "Stressed"]  # alphabetical, matches LabelEncoder

plt.rcParams.update({
    "font.family": "serif",
    "font.serif": ["DejaVu Serif", "Times New Roman", "serif"],
    "axes.facecolor": "white",
    "figure.facecolor": "white",
    "savefig.facecolor": "white",
    "axes.grid": True,
    "grid.alpha": 0.3,
    "axes.spines.top": False,
    "axes.spines.right": False,
})

print("=" * 65)
print("STEP 1 -- Loading real Sentinel-2 dataset")
print("=" * 65)
df = pd.read_csv(DATA_PATH)
print(f"  Rows: {len(df)}  |  Unique locations: {df['location_id'].nunique()}")
print(f"  Seasons: {sorted(df['season'].unique())}")
crop_counts = df["crop_type"].value_counts()
print("  Crop distribution:")
for crop, n in crop_counts.items():
    print(f"    {crop:<10} {n:>5}  ({100*n/len(df):.1f}%)")

# ── Target construction (spectral rule) ────────────────────────────────────
composite = 0.5 * df["ndvi"] + 0.3 * df["ndre"] + 0.2 * df["evi"]
q33_full, q66_full = composite.quantile([1 / 3, 2 / 3])
print(f"\n  Full-dataset tertiles: q33={q33_full:.4f}  q66={q66_full:.4f}")

y_label = np.where(composite >= q66_full, "Healthy",
           np.where(composite >= q33_full, "Stressed", "Diseased"))
df["crop_stress"] = y_label
print("  Class counts:", {c: int((y_label == c).sum()) for c in CLASS_ORDER})

le = LabelEncoder()
y_all = le.fit_transform(df["crop_stress"].values)
class_names = list(le.classes_)
X_all = df[FEATURES].values
groups = df["location_id"].values

trivial_acc = accuracy_score(y_all, y_all)  # by construction == 1.0
trivial_f1 = f1_score(y_all, y_all, average="macro")

# ── STEP 2 -- Location-grouped train/test split ────────────────────────────
print("\n" + "=" * 65)
print("STEP 2 -- Location-grouped train/test split")
print("=" * 65)
gss = GroupShuffleSplit(n_splits=1, test_size=0.2, random_state=42)
train_idx, test_idx = next(gss.split(X_all, y_all, groups=groups))
X_train, X_test = X_all[train_idx], X_all[test_idx]
y_train, y_test = y_all[train_idx], y_all[test_idx]
groups_train = groups[train_idx]
n_train_loc = len(set(groups_train))
n_test_loc = len(set(groups[test_idx]))
print(f"  Train: {len(train_idx)} obs from {n_train_loc} locations")
print(f"  Test : {len(test_idx)} obs from {n_test_loc} locations")

# ── Spectral rule baseline: training-derived thresholds on held-out test ───
comp_train = composite.values[train_idx]
comp_test = composite.values[test_idx]
q33_tr, q66_tr = np.quantile(comp_train, [1 / 3, 2 / 3])
y_test_rule_label = np.where(comp_test >= q66_tr, "Healthy",
                     np.where(comp_test >= q33_tr, "Stressed", "Diseased"))
y_test_rule = le.transform(y_test_rule_label)
holdout_rule_acc = accuracy_score(y_test, y_test_rule)
holdout_rule_f1 = f1_score(y_test, y_test_rule, average="macro")
print(f"\n  Training-derived-threshold rule on held-out test:")
print(f"    q33_train={q33_tr:.4f}  q66_train={q66_tr:.4f}")
print(f"    accuracy={holdout_rule_acc:.4f}  macro F1={holdout_rule_f1:.4f}")

# 5-fold location-grouped rule evaluation
sgkf_rule = StratifiedGroupKFold(n_splits=5, shuffle=True, random_state=42)
rule_fold_f1 = []
for tr_i, te_i in sgkf_rule.split(X_all, y_all, groups=groups):
    q33_f, q66_f = np.quantile(composite.values[tr_i], [1 / 3, 2 / 3])
    pred_label = np.where(composite.values[te_i] >= q66_f, "Healthy",
                  np.where(composite.values[te_i] >= q33_f, "Stressed", "Diseased"))
    pred = le.transform(pred_label)
    rule_fold_f1.append(f1_score(y_all[te_i], pred, average="macro"))
rule_fold_f1 = np.array(rule_fold_f1)
print(f"\n  5-fold location-grouped rule macro F1: {rule_fold_f1.mean():.4f} +/- {rule_fold_f1.std():.4f}")

# ── STEP 3 -- Classifier definitions + small hyperparameter grids ──────────
print("\n" + "=" * 65)
print("STEP 3 -- Hyperparameter search + nested grouped CV")
print("=" * 65)

def make_models():
    return {
        "Random Forest": (
            RandomForestClassifier(random_state=42, n_jobs=-1),
            {"n_estimators": [200, 400], "max_depth": [None, 12]},
        ),
        "XGBoost": (
            XGBClassifier(random_state=42, eval_metric="mlogloss", n_jobs=-1),
            {"n_estimators": [200, 400], "max_depth": [3, 5], "learning_rate": [0.05, 0.1]},
        ),
        "Gradient Boosting": (
            GradientBoostingClassifier(random_state=42),
            {"n_estimators": [200], "max_depth": [2, 3], "learning_rate": [0.05, 0.1]},
        ),
        "SVM (RBF)": (
            Pipeline([("scaler", StandardScaler()), ("clf", SVC(kernel="rbf"))]),
            {"clf__C": [1, 10], "clf__gamma": ["scale", 0.1]},
        ),
        "k-NN": (
            Pipeline([("scaler", StandardScaler()), ("clf", KNeighborsClassifier())]),
            {"clf__n_neighbors": [5, 7, 9, 11]},
        ),
    }

INNER_SPLITS = 3
OUTER_SPLITS = 5

nested_results = {name: [] for name in make_models()}
for name, (est, grid) in make_models().items():
    print(f"\n  -- {name} -- nested CV")
    outer = StratifiedGroupKFold(n_splits=OUTER_SPLITS, shuffle=True, random_state=42)
    for fold_i, (tr_i, te_i) in enumerate(outer.split(X_all, y_all, groups=groups)):
        inner = StratifiedGroupKFold(n_splits=INNER_SPLITS, shuffle=True, random_state=42)
        gs = GridSearchCV(est, grid, scoring="f1_macro",
                           cv=list(inner.split(X_all[tr_i], y_all[tr_i], groups=groups[tr_i])),
                           n_jobs=-1)
        gs.fit(X_all[tr_i], y_all[tr_i])
        pred = gs.best_estimator_.predict(X_all[te_i])
        fold_f1 = f1_score(y_all[te_i], pred, average="macro")
        nested_results[name].append(fold_f1)
        print(f"    fold {fold_i+1}: macro F1={fold_f1:.4f}  best_params={gs.best_params_}")

nested_summary = {name: (float(np.mean(v)), float(np.std(v))) for name, v in nested_results.items()}

# ── STEP 4 -- Fit on grouped train split, evaluate held-out test ───────────
print("\n" + "=" * 65)
print("STEP 4 -- Fit on training split, evaluate held-out test set")
print("=" * 65)

fitted = {}
holdout_metrics = {}
for name, (est, grid) in make_models().items():
    inner = StratifiedGroupKFold(n_splits=INNER_SPLITS, shuffle=True, random_state=42)
    gs = GridSearchCV(est, grid, scoring="f1_macro",
                       cv=list(inner.split(X_train, y_train, groups=groups_train)),
                       n_jobs=-1)
    gs.fit(X_train, y_train)
    best = gs.best_estimator_
    fitted[name] = best
    pred = best.predict(X_test)
    acc = accuracy_score(y_test, pred)
    prec = precision_score(y_test, pred, average="macro")
    rec = recall_score(y_test, pred, average="macro")
    f1 = f1_score(y_test, pred, average="macro")
    holdout_metrics[name] = {
        "accuracy": acc, "precision": prec, "recall": rec, "f1_macro": f1,
        "best_params": gs.best_params_,
        "cv_f1_mean": nested_summary[name][0], "cv_f1_std": nested_summary[name][1],
    }
    print(f"  {name:<18} acc={acc:.4f}  prec={prec:.4f}  rec={rec:.4f}  f1={f1:.4f}"
          f"  nested_cv_f1={nested_summary[name][0]:.4f}+/-{nested_summary[name][1]:.4f}")

# pick production model: prefer a tree ensemble close to the top performer
ranked = sorted(holdout_metrics.items(), key=lambda kv: -kv[1]["f1_macro"])
best_name, best_metrics = ranked[0]
tree_models = [n for n in ["Random Forest", "Gradient Boosting", "XGBoost"]]
candidates = [n for n in tree_models if n in holdout_metrics]
production_name = min(candidates, key=lambda n: best_metrics["f1_macro"] - holdout_metrics[n]["f1_macro"])
print(f"\n  Best held-out F1: {best_name}  |  Selected production model: {production_name}")

# ── Per-class metrics for ALL models (for heatmap) + production model table ─
perclass_all = {}
for name, model in fitted.items():
    pred = model.predict(X_test)
    report = {}
    for ci, cname in enumerate(class_names):
        mask_true = y_test == ci
        p = precision_score(y_test, pred, labels=[ci], average="macro", zero_division=0)
        r = recall_score(y_test, pred, labels=[ci], average="macro", zero_division=0)
        f1c = f1_score(y_test, pred, labels=[ci], average="macro", zero_division=0)
        support = int(mask_true.sum())
        report[cname] = {"precision": float(p), "recall": float(r), "f1": float(f1c), "support": support}
    perclass_all[name] = report

# ── Feature importance (RF, XGBoost, GB) fit on training split ─────────────
importances = {}
for name in ["Random Forest", "XGBoost", "Gradient Boosting"]:
    model = fitted[name]
    imp = model.feature_importances_
    importances[name] = dict(zip(FEATURES, imp.tolist()))

# ── Save numeric results ────────────────────────────────────────────────────
results = {
    "n_obs": len(df), "n_locations": int(df["location_id"].nunique()),
    "q33_full": float(q33_full), "q66_full": float(q66_full),
    "trivial_rule_accuracy": float(trivial_acc), "trivial_rule_f1": float(trivial_f1),
    "train_size": len(train_idx), "test_size": len(test_idx),
    "train_locations": n_train_loc, "test_locations": n_test_loc,
    "holdout_rule_accuracy": float(holdout_rule_acc), "holdout_rule_f1": float(holdout_rule_f1),
    "q33_train": float(q33_tr), "q66_train": float(q66_tr),
    "rule_5fold_f1_mean": float(rule_fold_f1.mean()), "rule_5fold_f1_std": float(rule_fold_f1.std()),
    "holdout_metrics": holdout_metrics,
    "production_model": production_name,
    "perclass_all": perclass_all,
    "feature_importances": importances,
}
with open(os.path.join(OUT, "results.json"), "w") as f:
    json.dump(results, f, indent=2)
print(f"\n  Saved: {OUT}/results.json")

# ── CSV tables (match README-documented replication package outputs) ──────
order = ["Random Forest", "XGBoost", "Gradient Boosting", "SVM (RBF)", "k-NN"]
pd.DataFrame([
    {
        "Algorithm": n,
        "Accuracy_%": round(holdout_metrics[n]["accuracy"] * 100, 2),
        "Precision": round(holdout_metrics[n]["precision"], 4),
        "Recall": round(holdout_metrics[n]["recall"], 4),
        "F1_Macro": round(holdout_metrics[n]["f1_macro"], 4),
        "CV_F1_Macro": round(holdout_metrics[n]["cv_f1_mean"], 4),
        "CV_F1_Std": round(holdout_metrics[n]["cv_f1_std"], 4),
    }
    for n in order
]).to_csv(os.path.join(OUT, "table1_overall_comparison.csv"), index=False)

pd.DataFrame([
    {
        "Class": c,
        "Precision": round(perclass_all[production_name][c]["precision"], 4),
        "Recall": round(perclass_all[production_name][c]["recall"], 4),
        "F1_Score": round(perclass_all[production_name][c]["f1"], 4),
        "Support": perclass_all[production_name][c]["support"],
    }
    for c in CLASS_ORDER
]).to_csv(os.path.join(OUT, "table2_perclass_best_model.csv"), index=False)

feat_sorted_for_table = sorted(FEATURES, key=lambda f: -importances["Random Forest"][f])
pd.DataFrame([
    {
        "Rank": i + 1,
        "Feature": FEATURE_LABELS[f],
        "RF_Importance": round(importances["Random Forest"][f], 4),
        "XGBoost_Importance": round(importances["XGBoost"][f], 4),
        "GB_Importance": round(importances["Gradient Boosting"][f], 4),
    }
    for i, f in enumerate(feat_sorted_for_table)
]).to_csv(os.path.join(OUT, "table3_feature_importance.csv"), index=False)
print(f"  Saved: {OUT}/table1_overall_comparison.csv, table2_perclass_best_model.csv, table3_feature_importance.csv")

# ── STEP 5 -- Figures ───────────────────────────────────────────────────────
print("\n" + "=" * 65)
print("STEP 5 -- Generating figures")
print("=" * 65)

# Fig: accuracy vs macro F1 comparison
order = ["Random Forest", "XGBoost", "Gradient Boosting", "SVM (RBF)", "k-NN"]
accs = [holdout_metrics[n]["accuracy"] * 100 for n in order]
f1s = [holdout_metrics[n]["f1_macro"] * 100 for n in order]
fig, ax = plt.subplots(figsize=(10, 6))
x = np.arange(len(order))
w = 0.35
b1 = ax.bar(x - w / 2, accs, w, label="Accuracy (%)", color="#4C8C4A")
b2 = ax.bar(x + w / 2, f1s, w, label="Macro F1 (%)", color="#3B78B0")
for bars in (b1, b2):
    for bar in bars:
        h = bar.get_height()
        ax.annotate(f"{h:.1f}", (bar.get_x() + bar.get_width() / 2, h),
                    textcoords="offset points", xytext=(0, 4), ha="center", fontweight="bold")
ax.set_xticks(x)
ax.set_xticklabels(order)
ax.set_ylabel("Score (%)")
ax.set_ylim(0, max(max(accs), max(f1s)) * 1.2)
ax.legend()
fig.tight_layout()
fig.savefig(os.path.join(OUT, "fig5_accuracy_f1_comparison.jpg"), dpi=200, bbox_inches="tight")
plt.close(fig)
print("  Saved: fig5_accuracy_f1_comparison.jpg")

# Fig: confusion matrices, 2x3 grid (5 classifiers)
fig, axes = plt.subplots(2, 3, figsize=(16, 10))
axes = axes.flatten()
for i, name in enumerate(order):
    pred = fitted[name].predict(X_test)
    cm = confusion_matrix(y_test, pred, labels=range(len(class_names)))
    cm_norm = cm.astype(float) / cm.sum(axis=1, keepdims=True)
    acc = holdout_metrics[name]["accuracy"]
    ax = axes[i]
    sns.heatmap(cm_norm, annot=[[f"{cm_norm[r,c]:.2f}\n({cm[r,c]})" for c in range(len(class_names))]
                                 for r in range(len(class_names))],
                fmt="", cmap="Greens", vmin=0, vmax=1, cbar=True,
                xticklabels=class_names, yticklabels=class_names, ax=ax,
                annot_kws={"fontweight": "bold"})
    ax.set_title(f"{name}\nAcc = {acc:.3f}", fontweight="bold")
    ax.set_xlabel("Predicted Label")
    ax.set_ylabel("True Label")
axes[-1].axis("off")
fig.tight_layout()
fig.savefig(os.path.join(OUT, "fig3_confusion_matrices.jpg"), dpi=200, bbox_inches="tight")
plt.close(fig)
print("  Saved: fig3_confusion_matrices.jpg")

# Fig: feature importance grouped bar (sorted by RF importance)
rf_imp = importances["Random Forest"]
feat_sorted = sorted(FEATURES, key=lambda f: -rf_imp[f])
fig, ax = plt.subplots(figsize=(12, 6))
x = np.arange(len(feat_sorted))
w = 0.27
colors = {"Random Forest": "#4C8C4A", "XGBoost": "#E08A2C", "Gradient Boosting": "#3B78B0"}
for i, name in enumerate(["Random Forest", "XGBoost", "Gradient Boosting"]):
    vals = [importances[name][f] for f in feat_sorted]
    bars = ax.bar(x + (i - 1) * w, vals, w, label=name, color=colors[name])
    for bar in bars:
        h = bar.get_height()
        ax.annotate(f"{h:.3f}", (bar.get_x() + bar.get_width() / 2, h),
                    textcoords="offset points", xytext=(0, 3), ha="center", fontsize=8)
ax.set_xticks(x)
ax.set_xticklabels([FEATURE_LABELS[f] for f in feat_sorted])
ax.set_ylabel("Feature Importance Score")
ax.legend()
fig.tight_layout()
fig.savefig(os.path.join(OUT, "fig4_feature_importance.jpg"), dpi=200, bbox_inches="tight")
plt.close(fig)
print("  Saved: fig4_feature_importance.jpg")

# Fig: per-class F1 heatmap (models x classes)
heat = np.array([[perclass_all[name][c]["f1"] for c in CLASS_ORDER] for name in order])
fig, ax = plt.subplots(figsize=(8, 6))
sns.heatmap(heat, annot=True, fmt=".3f", cmap="YlOrRd", vmin=0, vmax=1,
            xticklabels=CLASS_ORDER, yticklabels=order, ax=ax,
            annot_kws={"fontweight": "bold", "fontsize": 12}, cbar_kws={"label": "F1-Score"})
ax.set_xlabel("Crop Stress Class")
ax.set_ylabel("Algorithm")
fig.tight_layout()
fig.savefig(os.path.join(OUT, "fig6_perclass_f1_heatmap.jpg"), dpi=200, bbox_inches="tight")
plt.close(fig)
print("  Saved: fig6_perclass_f1_heatmap.jpg")

print("\n" + "=" * 65)
print("DONE")
print("=" * 65)
