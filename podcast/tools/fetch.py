import sys
from curl_cffi import requests
r = requests.get(sys.argv[1], impersonate="chrome", timeout=60)
print(r.status_code, len(r.text), file=sys.stderr)
open(sys.argv[2],"w").write(r.text)
