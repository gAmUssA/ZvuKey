from eight import *
from pathlib import Path
import struct,uuid,importlib
import coremltools as ct
from coremltools.converters.mil.mil import Builder as mb,types
backend=importlib.import_module('coremltools.converters.mil.backend.mil.load')
# Apple coremltools 9 MILBlob StorageFormat v2 for Linux ARM64 without libmilstoragepython.
class Storage:
 def __init__(self,path):
  self.f=open(path,'wb');self.f.write(bytes(64));self.n=0
 def __getattr__(self,name):
  key=name.split('_')[1]
  code={'fp16':1,'float':2,'uint8':3,'int8':4,'uint4':11,'uint6':13,'int32':14}[key]
  def write(v):
   if code in [11,13]:v=pack(torch.from_numpy(v.copy()),4 if code==11 else 6).numpy()
   data=v.tobytes()
   f=self.f;f.write(bytes(-f.tell()%64));offset=f.tell()
   f.write(struct.pack('<IIQQ40x',0xdeadbeef,code,len(data),offset+64));f.write(data)
   self.n+=1;f.seek(0);f.write(struct.pack('<II',self.n,2));f.seek(0,2);f.flush()
   return offset
  return write
backend.BlobWriter=Storage
mode=sys.argv[1]
D=load_file('small8.safetensors')
def val(k):
 k='encoder.'+k
 if k in D:return D[k].numpy()
 shape=D[k+'.shape'].tolist();l=D[k+'.lut'].numpy();b=int(l.shape[1]).bit_length()-1
 idx=unpack(D[k+'.codes'],b).reshape(shape).numpy().astype(types.nptype_from_builtin(types.uint8))
 return mb.constexpr_lut_to_dense(indices=idx,lut=l.reshape([len(l)]+[1]*(len(shape)-1)+[2**b,1]))
def lin(x,k,bias=False):return mb.linear(x=x,weight=val(k+'.weight'),bias=val(k+'.bias') if bias else None)
def add(x,y):return mb.add(x=x,y=y)
def mul(x,y):return mb.mul(x=x,y=y)
def tr(x,*p):return mb.transpose(x=x,perm=list(p))
def rs(x,*s):return mb.reshape(x=x,shape=list(s))
def norm(x,k):return mb.layer_norm(x=x,axes=[-1],gamma=val(k+'.weight'),beta=val(k+'.bias'),epsilon=np.float16(1e-5))
def silu(x):return mul(x,mb.sigmoid(x=x))
def half(x):return mb.cast(x=x,dtype='fp16')
def mask(n,t):return half(mb.less(x=np.arange(t,dtype=np.int32),y=n))
@mb.program(input_specs=[mb.TensorSpec(shape=(1,128,501)),mb.TensorSpec(shape=(1,),dtype=types.int32)],opset_version=ct.target.iOS18)
def prog(mel,mel_length):
 x=rs(tr(half(mel),0,2,1),1,1,501,128)
 n=mel_length
 for i in [0,2,3,5,6]:
  k='subsampling.layers.'+str(i)
  p=int(i in [0,2,5]);s=1+p
  x=mb.conv(x=x,weight=val(k+'.weight'),bias=val(k+'.bias'),groups=256 if i in (2,5) else 1,strides=[s,s],pad_type='custom',pad=[p]*4)
  if p:n=mb.floor_div(x=add(n,np.int32(1)),y=np.int32(2))
  x=mul(x,rs(mask(n,x.shape[2]),1,1,-1,1))
  if i in [0,3,6]:x=mb.relu(x=x)
 x=lin(rs(tr(x,0,2,1,3),1,63,4096),'subsampling.linear',True)
 valid=mask(n,63)
 neg=mul(add(valid,np.float16(-1)),np.float16(10000))
 pos=torch.arange(62,-63,-1)[:,None]*(1/10000**(torch.arange(0,1024,2)/1024))
 pos=torch.stack((pos.sin(),pos.cos()),-1).view(1,125,1024).half().numpy()
 for i in range(24):
  root=f'layers.{i}.'
  def ff(x,j):
   y=norm(x,root+'norm_feed_forward'+j)
   f=root+'feed_forward'+j+'.linear'
   return add(x,mul(lin(silu(lin(y,f+'1')),f+'2'),np.float16(.5)))
  x=ff(x,'1')
  y=norm(x,root+'norm_self_att')
  a=root+'self_attn.'
  def heads(inp,k):return tr(rs(lin(inp,a+k+'_proj'),1,-1,8,128),0,2,1,3)
  q=heads(y,'q');k=heads(y,'k');v=heads(y,'v')
  def dot(b,key):
   return mb.matmul(x=add(q,val(a+'bias_'+b).reshape(1,8,1,128)),y=key,transpose_y=True)
  # Fixed context. Precompute the 125 positions against the reconstructed LUT.
  weight=restore(D,'encoder.'+a+'relative_k_proj.weight')
  pos_keys=torch.nn.functional.linear(torch.from_numpy(pos).float(),weight).half().reshape(1,125,8,128).permute(0,2,1,3).contiguous().numpy()
  ac=dot('u',k);bd=dot('v',pos_keys)
  bd=mb.pad(x=bd,pad=[1,0],constant_val=np.float16(0))
  bd=mb.slice_by_size(x=rs(bd,1,8,126,63),begin=[0,0,1,0],size=[1,8,125,63])
  bd=mb.slice_by_size(x=rs(bd,1,8,63,125),begin=[0,0,0,0],size=[1,8,63,63])
  score=add(mul(add(ac,bd),np.float16(128**-.5)),neg)
  att=mb.matmul(x=mb.softmax(x=score,axis=-1),y=v)
  x=add(x,lin(rs(tr(att,0,2,1,3),1,63,1024),a+'o_proj'))
  c=root+'conv.'
  y=tr(norm(x,root+'norm_conv'),0,2,1)
  left,right=mb.split(x=mb.conv(x=y,weight=val(c+'pointwise_conv1.weight')),num_splits=2,axis=1)
  y=mul(mul(left,mb.sigmoid(x=right)),valid)
  y=mb.conv(x=y,weight=val(c+'depthwise_conv.weight'),groups=1024,pad_type='custom',pad=[4,4])
  y=mb.batch_norm(x=y,mean=val(c+'norm.running_mean'),variance=val(c+'norm.running_var'),gamma=val(c+'norm.weight'),beta=val(c+'norm.bias'),epsilon=np.float16(1e-5))
  y=mb.conv(x=silu(y),weight=val(c+'pointwise_conv2.weight'))
  x=norm(ff(add(x,tr(y,0,2,1)),'2'),root+'norm_out')
  print('layer',i,flush=True)
 return mb.cast(x=tr(x,0,2,1),dtype='fp32',name='encoder'),mb.identity(x=n,name='encoder_length')
prog.validate()
dest=Path(mode+'.mlpackage');core=dest/'Data/com.apple.CoreML';weights=core/'weights';weights.mkdir(parents=True,exist_ok=True)
spec=backend.load(prog,str(weights),specification_version=9,convert_from='milinternal',convert_to='mlprogram')
(core/'model.mlmodel').write_bytes(spec.SerializeToString())
uid=str(uuid.uuid4()).upper();wid=str(uuid.uuid4()).upper()
def entry(name):return dict(author='com.apple.CoreML',description='CoreML Model Specification' if name!='weights' else 'CoreML Model Weights',name=name,path='com.apple.CoreML/'+name)
(dest/'Manifest.json').write_text(json.dumps(dict(fileFormatVersion='1.0.0',rootModelIdentifier=uid,itemInfoEntries={uid:entry('model.mlmodel'),wid:entry('weights')}),indent=2))
print(spec.description)
