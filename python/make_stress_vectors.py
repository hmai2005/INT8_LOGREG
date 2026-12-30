from pathlib import Path
import json
import numpy as np
from train_export import predict
r=Path(__file__).resolve().parents[1];m=json.loads((r/'model/model.json').read_text());rng=np.random.default_rng(42)
edge=np.array([[-128]*4,[127]*4,[0]*4,[-128,127,-128,127],[127,-128,127,-128],[1,0,0,0],[0,0,1,0],[0,0,0,-1]])
X=np.vstack([edge,rng.integers(-128,128,size=(1000,4))]);th=np.r_[np.array([0,255,128,128,128,1,254,128]),rng.integers(0,256,size=1000)]
res=[predict(x,m['weights'],m['bias'],m['lut'],int(t)) for x,t in zip(X,th)]
for name,values,width in [('stress_x',[sum((int(v)&255)<<(8*k) for k,v in enumerate(x)) for x in X],8),('stress_t',th,2),('stress_a',[a&0xffffffff for a,p,c in res],8),('stress_p',[p for a,p,c in res],2)]:
 (r/'data'/f'{name}.mem').write_text(''.join(f'{int(v):0{width}x}\n' for v in values))
print('1008 synthetic arithmetic vectors exported. These are NOT additional Iris measurements.')
