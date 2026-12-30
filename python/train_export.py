"""Train only on training split; export exact int8 inference and RTL ROMs."""
from pathlib import Path
import json,csv
import numpy as np
from sklearn.datasets import load_iris
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
ROOT=Path(__file__).resolve().parents[1]
def predict(q,w,b,lut,threshold=128):
    acc=int(b)+sum(int(a)*int(c) for a,c in zip(q,w))
    idx=max(0,min(255,(acc>>6)+128))
    p=int(lut[idx])
    return acc,p,int(p>=threshold)
def main():
    d=load_iris(); keep=d.target!=0
    X=d.data[keep]; y=d.target[keep]-1
    ids=np.arange(len(y)); tr,te=train_test_split(ids,test_size=.30,stratify=y,random_state=42)
    scaler=StandardScaler().fit(X[tr]); xs=scaler.transform(X)
    clf=LogisticRegression(C=1.0,random_state=42,max_iter=1000).fit(xs[tr],y[tr])
    w=np.clip(np.rint(clf.coef_[0]*32),-128,127).astype(int)
    b=int(np.rint(clf.intercept_[0]*1024))
    q=np.clip(np.rint(xs*32),-128,127).astype(int)
    lut=np.rint(255/(1+np.exp(-(np.arange(256)-128)/16))).astype(int)
    preds=np.array([predict(x,w,b,lut)[2] for x in q])
    m=dict(dataset='sklearn bundled Iris, classes versicolor=0 and virginica=1',split_seed=42,train_ids=tr.tolist(),test_ids=te.tolist(),mean=scaler.mean_.tolist(),std=scaler.scale_.tolist(),x_scale=32,w_scale=32,acc_scale=1024,feature_names=list(d.feature_names),float_weights=clf.coef_[0].tolist(),float_bias=float(clf.intercept_[0]),weights=w.tolist(),bias=b,threshold=128,lut=lut.tolist(),test_count=len(te),float_test_correct=int((clf.predict(xs[te])==y[te]).sum()),int8_test_correct=int((preds[te]==y[te]).sum()),status='Python reference metrics; XSim and FPGA not run')
    (ROOT/'model/model.json').write_text(json.dumps(m,indent=2))
    with (ROOT/'data/vectors.csv').open('w',newline='') as f:
        out=csv.writer(f);out.writerow(['id','split','x0','x1','x2','x3','label','acc','prob','pred'])
        for i in ids:out.writerow([i,'test' if i in te else 'train',*q[i],y[i],*predict(q[i],w,b,lut)])
    # Test vectors packed x3..x0, expected probability and accumulator.
    (ROOT/'data/x.mem').write_text(''.join(f'{sum((int(v)&255)<<(8*k) for k,v in enumerate(x)):08x}\n' for x in q))
    (ROOT/'data/p.mem').write_text(''.join(f'{predict(x,w,b,lut)[1]:02x}\n' for x in q))
    (ROOT/'data/a.mem').write_text(''.join(f'{predict(x,w,b,lut)[0]&0xffffffff:08x}\n' for x in q))
    wt='\n'.join(f"2'd{i}: weight = 8'sh{int(v)&255:02x};" for i,v in enumerate(w))
    (ROOT/'rtl/weights.vh').write_text(wt+'\n')
    (ROOT/'rtl/bias.vh').write_text(f"localparam signed [31:0] BIAS = 32'sh{b&0xffffffff:08x};\n")
    (ROOT/'rtl/sigmoid.vh').write_text('\n'.join(f"8'd{i}: sigmoid = 8'd{v};" for i,v in enumerate(lut))+'\n')
    (ROOT/'results/python_metrics.json').write_text(json.dumps({k:m[k] for k in ['test_count','float_test_correct','int8_test_correct','status']},indent=2))
    print(json.dumps({k:m[k] for k in ['weights','bias','test_count','float_test_correct','int8_test_correct','status']},indent=2))
if __name__=='__main__':main()
