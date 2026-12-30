"""Independent numeric/export checks. This does not simulate Verilog."""
from pathlib import Path
import json,csv,math,random,re
from train_export import predict
r=Path(__file__).resolve().parents[1];m=json.loads((r/'model/model.json').read_text())
assert not set(m['train_ids'])&set(m['test_ids'])
lut=m['lut'];assert len(lut)==256 and all(a<=b for a,b in zip(lut,lut[1:]))
rows=list(csv.DictReader((r/'data/vectors.csv').open()))
for row in rows:
 q=[int(row[f'x{i}']) for i in range(4)]
 acc,p,y=predict(q,m['weights'],m['bias'],lut)
 assert (acc,p,y)==tuple(int(row[k]) for k in ['acc','prob','pred'])
rng=random.Random(42)
for _ in range(10000):
 q=[rng.randint(-128,127) for i in range(4)]
 acc,p,y=predict(q,m['weights'],m['bias'],lut)
 bucket=math.floor(acc/64);index=min(127,max(-128,bucket))
 assert p==round(255/(1+math.exp(-index/16)))
 assert -(2**31)<=acc<2**31
 for t in [0,1,128,254,255]:assert predict(q,m['weights'],m['bias'],lut,t)[2]==int(p>=t)
assert len(rows)==100
xs=(r/'data/x.mem').read_text().splitlines()
ps=(r/'data/p.mem').read_text().splitlines()
aa=(r/'data/a.mem').read_text().splitlines()
assert len(xs)==len(ps)==len(aa)==len(rows)
for row,x,p,a in zip(rows,xs,ps,aa):
 packed=sum((int(row[f'x{i}'])&255)<<(8*i) for i in range(4))
 assert int(x,16)==packed and int(p,16)==int(row['prob']) and int(a,16)==(int(row['acc'])&0xffffffff)
assert [int(x,16) for x in re.findall(r"8'sh([0-9a-f]{2})",(r/'rtl/weights.vh').read_text())]==[w&255 for w in m['weights']]
assert int(re.search(r"32'sh([0-9a-f]{8})",(r/'rtl/bias.vh').read_text()).group(1),16)==(m['bias']&0xffffffff)
assert [int(x) for x in re.findall(r"sigmoid = 8'd(\d+)",(r/'rtl/sigmoid.vh').read_text())]==lut
print('PYTHON CHECK PASS: 100 exported vectors, 10000 random vectors, 5 thresholds. This command does not run RTL.')
