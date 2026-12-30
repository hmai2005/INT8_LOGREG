"""Diagnostic repeated CV, each fold fits its own scaler/model. Does not select/export a model."""
import json,csv
from pathlib import Path
import numpy as np
from sklearn.datasets import load_iris
from sklearn.model_selection import RepeatedStratifiedKFold
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score,f1_score,confusion_matrix
r=Path(__file__).resolve().parents[1];d=load_iris();X=d.data[d.target!=0];y=d.target[d.target!=0]-1
rows=[]
for k,(tr,te) in enumerate(RepeatedStratifiedKFold(n_splits=5,n_repeats=20,random_state=2026).split(X,y)):
 sc=StandardScaler().fit(X[tr]);clf=LogisticRegression(C=1,max_iter=1000,random_state=42).fit(sc.transform(X[tr]),y[tr])
 w0=np.rint(clf.coef_[0]*32);w=np.clip(w0,-128,127).astype(int);b=int(np.rint(clf.intercept_[0]*1024));q=np.clip(np.rint(sc.transform(X[te])*32),-128,127).astype(int)
 a=q@w+b;lut=np.rint(255/(1+np.exp(-(np.arange(256)-128)/16))).astype(int);pi=lut[np.clip((a>>6)+128,0,255)]>=128;pf=clf.predict(sc.transform(X[te]))
 rows.append(dict(repeat=k//5,fold=k%5,n_test=len(te),float_accuracy=accuracy_score(y[te],pf),int8_accuracy=accuracy_score(y[te],pi),float_f1=f1_score(y[te],pf),int8_f1=f1_score(y[te],pi),weight_clips=int((w0!=w).sum()),disagreements=int((pf!=pi).sum())))
out=dict(protocol='5-fold stratified CV x20 repetitions on binary100 Iris; seed2026. Each fold fits preprocessing and LogisticRegression C1 only on its training partition. Diagnostic separate from fixed70/30 export; no tuning using CV. Fold scores are correlated, SD is not a confidence interval.',fold_count=len(rows),n_samples=100)
for key in ['float_accuracy','int8_accuracy','float_f1','int8_f1']:
 a=np.array([z[key] for z in rows]);out[key]=dict(mean=float(a.mean()),sd=float(a.std(ddof=1)),min=float(a.min()),max=float(a.max()))
(r/'results/cross_validation.json').write_text(json.dumps(out,indent=2))
with (r/'results/cross_validation_folds.csv').open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
np.savetxt(r/'data/iris_all150.csv',np.c_[d.data,d.target],delimiter=',',header='sepal_length_cm,sepal_width_cm,petal_length_cm,petal_width_cm,species_id',comments='',fmt='%.5g')
np.savetxt(r/'data/iris_binary100.csv',np.c_[X,y],delimiter=',',header='sepal_length_cm,sepal_width_cm,petal_length_cm,petal_width_cm,label',comments='',fmt='%.5g')
print(json.dumps(out,indent=2))
