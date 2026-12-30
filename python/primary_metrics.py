from pathlib import Path
import csv,json
import numpy as np
from sklearn.metrics import confusion_matrix,classification_report
from sklearn.datasets import load_iris
r=Path(__file__).resolve().parents[1];m=json.loads((r/'model/model.json').read_text());d=load_iris();X=d.data[d.target!=0];y=d.target[d.target!=0]-1;te=m['test_ids']
Z=(X-m['mean'])/m['std'];pf=(Z@np.array(m['float_weights'])+m['float_bias']>=0).astype(int);q=np.clip(np.rint(Z*32),-128,127).astype(int);acc=q@np.array(m['weights'])+m['bias'];p=np.array(m['lut'])[np.clip((acc>>6)+128,0,255)];pi=(p>=128).astype(int)
res={'classes':['versicolor','virginica'],'test_ids':te,'float':classification_report(y[te],pf[te],output_dict=True),'int8':classification_report(y[te],pi[te],output_dict=True),'float_confusion':confusion_matrix(y[te],pf[te]).tolist(),'int8_confusion':confusion_matrix(y[te],pi[te]).tolist(),'test_float_int8_disagreements':int((pf[te]!=pi[te]).sum()),'status':'PC only; hardware pending'}
(r/'results/holdout_metrics.json').write_text(json.dumps(res,indent=2))
with (r/'results/holdout_predictions.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['id','label','float_pred','int8_pred','prob_u8','acc'])
 for i in te:w.writerow([i,y[i],pf[i],pi[i],p[i],acc[i]])
print(json.dumps(res,indent=2))
