"""Pack verified AGM keys from a JSON file. No default graph keys."""
import json, struct, sys, pathlib
def num(x):
    return int(x,0) if isinstance(x,str) else int(x)
data=json.loads(pathlib.Path(sys.argv[1]).read_text())
for name in ('device','stream','link'):
    if name=='link' and name not in data:
        continue
    entry=data[name]
    words=[]
    for field in ('gkv','ckv'):
        pairs=entry.get(field,[])
        if len(pairs)>48: raise ValueError(field)
        words.append(len(pairs))
        for key,value in pairs: words.extend([num(key),num(value)])
    props=entry.get('props',[])
    words.extend([num(entry.get('prop_id',0)),len(props),*map(num,props)])
    if len(words)>256: raise ValueError(name)
    pathlib.Path(name+'.bin').write_bytes(struct.pack('<%dI'%len(words),*words))
