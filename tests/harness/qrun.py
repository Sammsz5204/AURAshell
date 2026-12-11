from pathlib import Path
if not Path(__file__).resolve().with_name('.aura-test-session').is_file():
 raise SystemExit("Use tests/session.py in a temporary directory")

import os,sys,json
base=Path(__file__).resolve().parent
env={**os.environ,**json.loads((base/'qa-env.json').read_text())}
env.pop('DISPLAY',None)
if __name__=='__main__':os.execvpe(sys.argv[1],sys.argv[1:],env)
