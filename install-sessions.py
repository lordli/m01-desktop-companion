"""Add a second hook alongside each existing M-01 notification, preserving its trust."""
import json, os, shlex, sys, tempfile
from pathlib import Path
from shutil import copyfile

home = Path.home()
support = home / 'Library/Application Support/M-01'
relay = support / 'm01-event'
sources = [('codex',home/'.codex/hooks.json'),('claude',home/'.claude/settings.json')]
mapping = dict(Stop="done",UserPromptSubmit="start",PreToolUse="edit",
               PermissionRequest="ask",PostToolUse="resume",Interrupt="interrupt",StopFailure="error")
def update(source,path,remove):
    if path.is_symlink(): raise ValueError("Unexpected symlink")
    old = path.read_bytes()
    data = json.loads(old)
    changes = 0
    for event,kind in mapping.items():
        if source=='codex' and kind=='error': continue
        groups = data['hooks'].get(event,[])
        item = {"hooks":[{"type":"command","command":f"{shlex.quote(str(relay))} {source} {kind}"}]}
        if kind=='edit': item['matcher']='^(Edit|Write|MultiEdit|apply_patch|ApplyPatch)$'
        if remove and item in groups:
            groups.remove(item)
            changes+=1
        elif not remove and item not in groups:
            if not any('local.desktop.m01.'+source in h.get("command","") for g in groups for h in g["hooks"]):
                raise ValueError("Run hooks.py install first")
            groups.append(item)
            changes+=1
    if changes:
        with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as tmp:
            tmp.write((json.dumps(data,ensure_ascii=False,indent=2)+'\n').encode())
        if path.read_bytes()!=old:raise RuntimeError("Concurrent settings change")
        os.replace(tmp.name,path)
    print(source, changes, "changes")
if __name__=='__main__':
    if sys.argv[1:] not in (['install'],['remove']):sys.exit("Specify install or remove")
    remove = sys.argv[1]=='remove'
    if not remove:
        support.mkdir(parents=True,exist_ok=True,mode=0o700)
        with tempfile.NamedTemporaryFile(dir=support,delete=False) as tmp:
            copyfile(Path(__file__).parent/'M-01.app/Contents/MacOS/m01-event',tmp.name)
            os.chmod(tmp.name,0o700)
        os.replace(tmp.name,relay)
    for name,path in sources:update(name,path,remove)
