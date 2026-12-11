from bench import *
stop()
for part in ['qa-state','qa-cache']:
 d=base/part
 for p in [d/'quickshell',d/'thumbnails']:
  if p.exists() and p.resolve()==p:shutil.rmtree(p)
