"""Install or remove only M-01's two user-level task notifications."""
import json, os, tempfile, sys
from pathlib import Path

def change(path, provider, remove):
    if path.is_symlink():
        raise ValueError(f"Refusing to replace symlink {path}")
    old = path.read_bytes() if path.exists() else b'{}'
    settings = json.loads(old)
    config = settings.setdefault("hooks",{})
    changed = False
    events = {"Stop":"","UserPromptSubmit":".start","PermissionRequest":".ask",
              "PostToolUse":".resume","Interrupt":".interrupt","PreToolUse":".edit"}
    if provider == "claude":
        events["StopFailure"] = ".error"
    for name,suffix in events.items():
        command = "/bin/cat >/dev/null; /usr/bin/notifyutil -p local.desktop.m01."+provider+suffix+"; /usr/bin/printf '{}'"
        hook = {"hooks":[{"type":"command","command":command}]}
        if name == "PreToolUse": hook["matcher"] = "^(Edit|Write|MultiEdit|apply_patch|ApplyPatch)$"
        entries = config.get(name,[])
        if remove:
            if hook not in entries: continue
            entries.remove(hook)
            if not entries: del config[name]
        else:
            if hook in entries: continue
            config.setdefault(name,[]).append(hook)
        changed = True
    if not changed: return
    if not config: del settings["hooks"]
    path.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as f:
        f.write((json.dumps(settings, ensure_ascii=False,indent=2)+"\n").encode())
    if (path.read_bytes() if path.exists() else b'{}') != old:
        os.unlink(f.name)
        raise RuntimeError("Settings changed, retry")
    os.replace(f.name,path)
    print(path, "removed" if remove else "installed")

if __name__ == '__main__':
    if sys.argv[1:] not in (['install'],['remove']): sys.exit("Use install or remove")
    for folder,file,source in [('.codex','hooks.json','codex'),('.claude','settings.json','claude')]:
        change(Path.home()/folder/file,source,sys.argv[1]=='remove')
