# Check the sample and frame budgets used by ChunkProcessor with fixed encoders.
for span in [5,10,15]:
 cap=span*16000
 for context in [0,1280]:
  chunk=(cap-context-160)//1280*1280
  stride=chunk-32000
  assert (chunk+context+159)//160<=100*span
  for n in list(range(1,960001,160))+[cap-1,cap,cap+1,960000,410624]:
   end=0
   for start in range(0,n,stride):
    assert start<=end
    end=min(n,start+chunk)
    assert end-start+(context if start>0 else 0)<=cap
    if end==n:break
   assert end==n
  print(span,context,'seconds per nominal window',chunk/16000,'stride',stride/16000)
