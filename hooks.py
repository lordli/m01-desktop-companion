"""Install or remove M-01's user-level hooks for Codex and Claude Code. Leaves every other hook alone."""
import json, os, shlex, sys, tempfile, time
from pathlib import Path
from shutil import copyfile

home = Path.home()
support = home / 'Library/Application Support/M-01'
relay = support / 'm01-event'
sources = [('codex',home/'.codex/hooks.json'),('claude',home/'.claude/settings.json')]
# event: (m01-event argument, suffix of the notifyutil hook used before 2.0)
events = dict(Stop=("done",""),UserPromptSubmit=("start",".start"),PreToolUse=("edit",".edit"),
              PermissionRequest=("ask",".ask"),PostToolUse=("resume",".resume"),
              Interrupt=("interrupt",".interrupt"),StopFailure=("error",".error"))

def update(source,path,remove):
    if path.is_symlink(): raise ValueError(f"Refusing to replace symlink {path}")
    old = path.read_bytes() if path.exists() else b'{}'
    data = json.loads(old)
    config = data.setdefault("hooks",{})
    before = json.dumps(data)
    for event,(kind,suffix) in events.items():
        if source=='codex' and kind=='error': continue
        def group(command):
            g = {"hooks":[{"type":"command","command":command}]}
            if kind=='edit': g["matcher"]="^(Edit|Write|MultiEdit|apply_patch|ApplyPatch)$"
            return g
        outdated = group(f"/bin/cat >/dev/null; /usr/bin/notifyutil -p local.desktop.m01.{source}{suffix}; /usr/bin/printf '{{}}'")
        current = group(f"{shlex.quote(str(relay))} {source} {kind}")
        groups = [g for g in config.get(event,[]) if g != outdated and not (remove and g == current)]
        if not remove and current not in groups: groups.append(current)
        if groups: config[event] = groups
        else: config.pop(event,None)
    if json.dumps(data)==before:
        print(source,"unchanged"); return
    if not config: del data["hooks"]
    if path.exists():
        # Settings may hold secrets, so the copy stays private.
        backup = support/f"{source}-{path.name}.{time.strftime('%Y%m%d-%H%M%S')}-{time.time_ns()%10**9:09d}.bak"
        with open(os.open(backup,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600),'wb') as f: f.write(old)
        print("backup:",backup)
    path.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as tmp:
        tmp.write((json.dumps(data,ensure_ascii=False,indent=2)+'\n').encode())
    if (path.read_bytes() if path.exists() else b'{}')!=old:
        os.unlink(tmp.name)
        raise RuntimeError("Settings changed, retry")
    os.replace(tmp.name,path)
    print(source,"removed" if remove else "installed")
    if source=='codex' and not remove: print("Codex trusts hooks by position. Run /hooks in Codex and trust the m01-event entries again.")

if __name__=='__main__':
    if sys.argv[1:] not in (['install'],['remove']): sys.exit("Use install or remove")
    remove = sys.argv[1]=='remove'
    support.mkdir(parents=True,exist_ok=True,mode=0o700)
    if not remove:
        with tempfile.NamedTemporaryFile(dir=support,delete=False) as tmp:
            copyfile(Path(__file__).parent/'M-01.app/Contents/MacOS/m01-event',tmp.name)
            os.chmod(tmp.name,0o700)
        os.replace(tmp.name,relay)
    for name,path in sources: update(name,path,remove)
