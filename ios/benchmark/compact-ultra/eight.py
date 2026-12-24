import torch,numpy as np,sys,json,time,os
from safetensors.torch import load_file,save_file
torch.set_num_threads(6)
def pack(q,b):
 q=q.flatten()
 if b==8:return q
 if b==4:return q[::2]|(q[1::2]<<4)
 a,c,d,e=q.reshape(-1,4).T
 return torch.stack((a|(c<<6),(c>>2)|(d<<4),(d>>4)|(e<<2)),1).flatten()
def unpack(p,b):
 if b==8:return p
 if b==4:return torch.stack([p&15,p>>4],1).flatten()
 a,c,d=p.reshape(-1,3).T
 return torch.stack([a&63,(a>>6)|((c&15)<<2),(c>>4)|((d&3)<<4),d>>2],1).flatten()
def restore(d,k):
 if k in d:return d[k].float()
 l=d[k+'.lut'];shape=d[k+'.shape'].tolist();b=int(l.shape[1]).bit_length()-1
 return l.gather(1,unpack(d[k+'.codes'],b).reshape(len(l),-1).long()).view(shape).float()
def quant(w,b):
 # 16 output channels per palette. Lloyd iterations on a histogram for each group.
 x=w.float().reshape(w.shape[0]//16,-1)
 s=x.square().mean(1,keepdim=True).sqrt().clamp_min(1e-10)
 n=2**b
 ids=((x/s+8)*256).round().long().clamp(0,4095)
 counts=x.new_zeros(len(x),4096).scatter_add_(1,ids,torch.ones_like(x))
 sums=torch.zeros_like(counts).scatter_add_(1,ids,x)
 bins=(torch.arange(4096)/256-8)*s
 centers=torch.linspace(-2.75 if b==4 else -4,2.75 if b==4 else 4,n)*s
 for _ in range(32):
  idx=torch.searchsorted(((centers[:,:-1]+centers[:,1:])*0.5).contiguous(),bins)
  tot=torch.zeros_like(centers).scatter_add_(1,idx,counts)
  vals=torch.zeros_like(centers).scatter_add_(1,idx,sums)
  centers=torch.where(tot>0,vals/tot.clamp_min(1),centers).sort(1).values
 lut=centers.half()
 codes=torch.searchsorted(((lut[:,:-1].float()+lut[:,1:].float())*.5).contiguous(),x).byte()
 p=pack(codes,b)
 assert torch.equal(unpack(p,b),codes.flatten())
 return lut,p
if __name__=='__main__':
 t=time.time(); weights=load_file('../ultra/model.safetensors')
 out={}
 for i,(k,w) in enumerate(sorted(weights.items())):
  if not k.startswith('encoder.') or 'num_batches' in k:continue
  if w.numel()>=65536 and w.shape[0]%16==0:
   b=8
   out[k+'.lut'],out[k+'.codes']=quant(w,b);out[k+'.shape']=torch.tensor(w.shape)
  else:out[k]=w.half()
  if i%50==0:print(i,k,round(time.time()-t),flush=True)
 save_file(out,'eight.safetensors')
 print(os.path.getsize('eight.safetensors'))
