"""Summarize source and QML relationships without copying personal state."""
from collections import Counter
import json
import os
from pathlib import Path
import re
import sys

EXTENSIONS = {'.qml','.js','.py','.lua','.sh','.java','.c'}

def inventory(root):
    source = []
    for parent, dirs, names in os.walk(root):
        here = Path(parent)
        dirs[:] = [n for n in dirs if n not in {'.git','build','__pycache__','.cache'} and
                   not (here/n/'.git').exists() and here/n != root/'tests/results']
        for name in names:
            p = here/name
            if p.suffix in EXTENSIONS and not p.is_symlink() and '.generated.' not in name:
                source.append(p)
    source.sort()
    qml = {p.stem for p in source if p.suffix=='.qml'}
    totals = Counter()
    components = {}
    for p in source:
        path = str(p.relative_to(root))
        data = p.read_bytes()
        text = data.decode()
        lines = len(data.splitlines())
        totals['source_bytes'] += len(data)
        totals['code_lines'] += lines
        if path.startswith("tests/") or p.name.startswith('test_'):
            totals['test_lines'] += lines
        if p.suffix != '.qml':
            continue
        counts = dict(timers=len(re.findall(r'\bTimer\s*{',text)),frames=text.count('FrameAnimation {'),
                      processes=len(re.findall(r'\bProcess\s*{',text)),lines=lines)
        totals.update(counts)
        components[path] = dict(**counts,singleton='pragma Singleton' in text,
            imports=sorted(set(re.findall('^import (.*)',text,re.M))),
            references=sorted((set(re.findall(r'\b[A-Z]\w*',text)) & qml)-{p.stem}),
            resources=sorted(set(re.findall(r'Quickshell.shellPath\("([^"]*)"',text))))
    totals['qml'] = len(components)
    return dict(total=totals,components=components)


if __name__=='__main__':
    root = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).resolve().parents[1]
    print(json.dumps(inventory(root), indent=2))
