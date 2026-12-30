"""PC preprocessing plus exact fixed point inference, not FPGA communication."""
import argparse,json
from pathlib import Path
import numpy as np
from train_export import predict
p=argparse.ArgumentParser();p.add_argument('features',type=float,nargs=4);p.add_argument('--threshold',type=int,default=128)
a=p.parse_args()
if not 0<=a.threshold<=255:p.error('threshold must be 0..255')
m=json.loads((Path(__file__).resolve().parents[1]/'model/model.json').read_text())
q=np.clip(np.rint((np.array(a.features)-m['mean'])/m['std']*32),-128,127).astype(int)
acc,prob,cls=predict(q,m['weights'],m['bias'],m['lut'],a.threshold)
print(dict(mode='PC fixed-point reference; NOT FPGA',int8=q.tolist(),acc=acc,probability_u8=prob,probability=prob/255,prediction=cls,label=['versicolor','virginica'][cls]))
