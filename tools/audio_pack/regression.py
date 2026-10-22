"""Run existing suites through the project's mandated quiet runner, no source edits."""
from pathlib import Path
import subprocess, concurrent.futures, json, uuid, re
root=Path(__file__).resolve().parents[2]
out=root/'validation'/('sfx-regression-'+uuid.uuid4().hex)
out.mkdir()
def run(path):
    p=subprocess.run(['powershell','-NoProfile','-ExecutionPolicy','Bypass','-File',str(root/'tests/Run-QuietTest.ps1'),'-TestScript',path.name,'-TimeoutSeconds','30'],cwd=root,capture_output=True,text=True,encoding='utf-8',errors='replace',creationflags=subprocess.CREATE_NO_WINDOW)
    text=p.stdout+p.stderr
    (out/(path.stem+'.log')).write_text(text,encoding='utf-8')
    summary={'test':path.name,'exit':p.returncode,'script_error':'SCRIPT ERROR:' in text,'result_lines':[line for line in text.splitlines() if re.search(r'checks=|failures=|PASS|FAIL|QUIET_TEST',line)][-4:]}
    print(json.dumps(summary,ensure_ascii=False),flush=True)
    return summary
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
    results=list(pool.map(run,sorted((root/'tests').glob('*_test.gd'))))
(out/'summary.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf-8')
print('SUMMARY',out,'suites',len(results),'nonzero',sum(r['exit']!=0 for r in results),flush=True)
