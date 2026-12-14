import sys, re, json
h = open(sys.argv[1]).read()
i = h.index('{\\"sharedSource\\"')
# find enclosing JSON string literal: starts with '["string","' before i
start = h.rfind('["string","', 0, i) + len('["string",')
dec = json.JSONDecoder()
s, _ = dec.raw_decode(h[start:])
d = json.loads(s)
for m in d["messages"]:
    print(f"\n===== {m['role']} =====\n{m['content']}")
