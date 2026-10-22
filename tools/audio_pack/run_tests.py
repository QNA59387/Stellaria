"""Quiet owned subprocess only; bounded, Dummy audio, unique logs."""
from pathlib import Path
import subprocess, uuid, json, sys
root=Path(__file__).resolve().parents[2]
godot=root.parent/'.tools/godot-4.6.3/Godot_v4.6.3-stable_win64.exe'
log=root/'validation'/('sfx-test-'+uuid.uuid4().hex+'.log')
cmd=[str(godot),'--no-window' if '--render' in sys.argv else '--headless','--audio-driver','Dummy','--path',str(root),'--log-file',str(log),'--script','res://tools/audio_pack/audio_test.gd','--','--sfx-test']
try:
    result=subprocess.run(cmd,cwd=root,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=45,creationflags=subprocess.CREATE_NO_WINDOW)
    output=result.stdout+result.stderr
    print(output)
    ok=result.returncode==0 and 'SCRIPT ERROR:' not in output and 'failures=0' in output and 'leaked at exit' not in output
except subprocess.TimeoutExpired as error:
    output=str(error); ok=False; print(output)
print('LOG:',log)
raise SystemExit(0 if ok else 1)
