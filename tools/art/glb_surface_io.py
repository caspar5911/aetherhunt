"""Minimal GLB accessor utilities; preserve original buffers, nodes, skins and animations."""
import json,struct,copy
from pathlib import Path
TYPES={5120:('b',1),5121:('B',1),5122:('h',2),5123:('H',2),5125:('I',4),5126:('f',4)}
DIMS={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def read(path):
 data=Path(path).read_bytes();assert data[:4]==b'glTF'
 length=struct.unpack_from('<I',data,12)[0]
 doc=json.loads(data[20:20+length]);start=20+length
 size,kind=struct.unpack_from('<II',data,start);assert kind==0x004e4942
 return doc,bytearray(data[start+8:start+8+size])
def accessor(doc,blob,index):
 a=doc['accessors'][index];assert 'sparse' not in a
 v=doc['bufferViews'][a['bufferView']];fmt,size=TYPES[a['componentType']];dim=DIMS[a['type']]
 offset=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',size*dim)
 return [struct.unpack_from('<'+fmt*dim,blob,offset+i*stride) for i in range(a['count'])]
def append(doc,blob,rows,template,target=34962):
 fmt,size=TYPES[template['componentType']];dim=DIMS[template['type']]
 while len(blob)%4:blob.append(0)
 start=len(blob)
 for row in rows:blob.extend(struct.pack('<'+fmt*dim,*row))
 doc['bufferViews'].append({'buffer':0,'byteOffset':start,'byteLength':len(blob)-start,'target':target})
 a=copy.deepcopy(template);a.update(bufferView=len(doc['bufferViews'])-1,byteOffset=0,count=len(rows))
 if 'min' in a:a['min']=[min(row[i] for row in rows) for i in range(dim)]
 if 'max' in a:a['max']=[max(row[i] for row in rows) for i in range(dim)]
 doc['accessors'].append(a);return len(doc['accessors'])-1
def write(path,doc,blob):
 doc['buffers'][0]['byteLength']=len(blob)
 raw=json.dumps(doc,separators=(',',':')).encode();raw+=b' '*((-len(raw))%4)
 blob=bytes(blob)+b'\0'*((-len(blob))%4)
 data=struct.pack('<III',0x46546c67,2,12+8+len(raw)+8+len(blob))+struct.pack('<II',len(raw),0x4e4f534a)+raw+struct.pack('<II',len(blob),0x004e4942)+blob
 Path(path).write_bytes(data)
