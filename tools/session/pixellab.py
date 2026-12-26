import os,json,urllib.request,sys
def rpc(method,params,id=1):
    r=urllib.request.Request("https://api.pixellab.ai/mcp",json.dumps({"jsonrpc":"2.0","id":id,"method":method,"params":params}).encode(),
      {"Authorization":"Bearer "+os.environ.get("PIXELLAB_TOKEN", "placeholder"),"Content-Type":"application/json","Accept":"application/json, text/event-stream"})
    t=urllib.request.urlopen(r,timeout=100).read().decode()
    if t.lstrip().startswith("{"): return json.loads(t)
    return json.loads([l[5:] for l in t.splitlines() if l.startswith("data:")][-1])
def call(tool_,**a):
    r=rpc("tools/call",{"name":tool_,"arguments":a}); return r.get("result",r)
def text(r): return "\n".join(c.get("text","<%s>"%c["type"]) for c in r.get("content",[])) or json.dumps(r)[:1500]
