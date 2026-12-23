"""Run Gas City's standard headless suites on macOS with per-test homes.

Use the folder staged for a Mac export. APFS clones share the read-only
import data while keeping test code, profiles and caches out of the app.
"""
from pathlib import Path
import os, re, subprocess, sys, time

root = Path(__file__).resolve().parents[2]
tools = root/'.build-tools'
stage = tools/'native/release'
engine = tools/'native/Godot.app/Contents/MacOS/Godot'
manifest = (root/'Test-GasCity.ps1').read_text()
suites = re.findall(r"'([a-z_]+)'", re.search(r"\$suites = @\(([^)]+)\)", manifest).group(1))

def prepare(tag):
    if not re.fullmatch('[a-zA-Z0-9_-]+', tag):
        raise ValueError('Use an alphanumeric run name')
    folder = tools/'overnight'/tag
    folder.mkdir()
    if (stage/'project.godot').read_bytes() != (root/'project.godot').read_bytes():
        raise ValueError('Stage the current project version before testing')
    subprocess.run(['cp','-cR',*(stage/s for s in ('.godot','scripts','assets','project.godot','main.tscn')),
                    root/'tests',folder],check=True)
    return folder

def exercise(path,suite):
    test = 'lighting' if suite=='lighting_forward' else suite
    method = 'forward_plus' if suite=='lighting_forward' else 'gl_compatibility'
    profile=path/'.build-tools/test-runs'/suite
    home=profile/'rush/appdata' if test=='rush' else profile
    (home/'Library/Application Support').mkdir(parents=True)
    env=dict(os.environ,HOME=str(home),CFFIXED_USER_HOME=str(home))
    log=profile/'results.txt'
    args=[engine,'--headless','--single-threaded-scene','--path',path,'--audio-driver','Dummy',
          '--log-file',profile/'engine.log','--max-fps','60','--quit-after','3200',
          '--rendering-method',method,'--script',f'res://tests/{test}.gd','--','--skip-warmup',
          f'--expected-renderer={method}']
    try:
        with log.open('w') as output:
            result=subprocess.run(args,env=env,stdout=output,stderr=subprocess.STDOUT,timeout=200)
    except subprocess.TimeoutExpired:
        return False,'timeout'
    text=log.read_text(errors='replace')
    # Headless Godot reports a missing macOS keychain in a sandbox profile.
    errors=[s for s in text.splitlines() if re.match(r'^(?:SCRIPT ERROR:|SHADER ERROR:|ERROR:|FAIL )',s)
            and 'ret != noErr' not in s]
    ok=result.returncode==0 and not errors and f'PASS {test}' in text.splitlines()
    return ok, (errors[0][:140] if errors else '')

def run(tag,requested):
    chosen=requested or suites
    if not chosen or not set(chosen)<=set(suites) or len(set(chosen))!=len(chosen):
        raise ValueError('Select standard headless suites from Test-GasCity.ps1')
    path=prepare(tag)
    failed=[]
    with (path/'regression.log').open('w') as log:
        for i,suite in enumerate(chosen):
            t=time.monotonic()
            ok,reason=exercise(path,suite)
            if not ok:failed.append(suite)
            line=f'{i+1}/{len(chosen)} {"PASS" if ok else "FAIL"} {suite} {time.monotonic()-t:.1f}s {reason}'.rstrip()
            print(line,flush=True)
            print(line,file=log,flush=True)
        print('Failures',failed,file=log)
    return int(bool(failed))

if __name__=='__main__':
    sys.exit(run(sys.argv[1],sys.argv[2:]))
