#!/usr/bin/env python3
"""Capture a real test run and create a self-contained offline terminal player.

The .cast file stores actual elapsed times and captured output. The HTML is a
replay of this simulation recording, not camera footage or physical board data.
"""
from pathlib import Path
import datetime, json, subprocess, time

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'recordings'
OUT.mkdir(exist_ok=True)
command=['bash','scripts/run_tests.sh']
start=time.monotonic();events=[[0,'o','$ '+' '.join(command)+'\r\n']];output=[]
proc=subprocess.Popen(command,cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,bufsize=1)
for line in proc.stdout:
    output.append(line);events.append([round(time.monotonic()-start,4),'o',line.rstrip('\n')+'\r\n'])
code=proc.wait();duration=round(time.monotonic()-start,4)
events.append([duration,'o',f'\r\nProcess exit code: {code}\r\n'])
header={'version':2,'width':120,'height':36,'timestamp':int(time.time()),'duration':duration,
    'title':'DE2-115: actual simulation run (not physical-board footage)',
    'env':{'SHELL':'/bin/bash','TERM':'xterm-256color'}}
(OUT/'simulation.cast').write_text('\n'.join(json.dumps(x) for x in [header]+events)+'\n')
log=''.join(output)
(ROOT/'results/simulation.log').write_text(log)
summary={'command':' '.join(command),'exit_code':code,'passed_suites':log.count('PASS:'),
    'duration_seconds':duration,'recorded_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'kind':'Actual captured simulation terminal output; rendered replay, not physical-board video'}
(OUT/'metadata.json').write_text(json.dumps(summary,indent=2)+'\n')
payload=json.dumps({'header':header,'events':events}).replace('</',r'<\/')
player='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>DE2-115 simulation run recording</title><style>
body{margin:0;background:#edf3f7;color:#10243a;font:16px system-ui,sans-serif}main{max-width:1120px;margin:36px auto;padding:0 24px}h1{font-size:32px;margin-bottom:8px}.sub{color:#46586b;line-height:1.6}button,select{border:1px solid #b5c9d8;border-radius:7px;padding:9px 14px;background:white;color:#10243a;font:inherit;cursor:pointer}.controls{display:flex;align-items:center;gap:12px;margin:22px 0}pre{height:510px;overflow:auto;background:#10243a;color:#e4f3fa;border-radius:12px;padding:24px;font:14px/1.5 ui-monospace,monospace;white-space:pre-wrap}progress{width:100%;accent-color:#087f9c}.tag{font-weight:650;color:#087f9c}a{color:#087f9c}</style>
<main><h1>DE2-115 simulation run</h1><p class="sub">Actual output captured from <code>bash scripts/run_tests.sh</code>. This is a simulation terminal replay. Physical-board observations are documented separately.</p>
<div class="controls"><button id="play">Play</button><button id="restart">Restart</button><select id="speed"><option value="0.25">0.25x</option><option value="1" selected>1x</option><option value="2">2x</option></select><span id="time"></span><span class="tag" id="status"></span></div>
<progress id="bar" value="0" max="1"></progress><pre id="terminal"></pre><p class="sub"><a href="simulation.cast" download>Download original timed recording (.cast)</a> · <a href="metadata.json">Run metadata</a><br>Source: <a href="https://github.com/ahesh-dilhan/de2-115-configurable-arithmetic">project repository</a>. The original log includes simulator warnings and all seven suite results.</p></main>
<script>const data=__PAYLOAD__;let t=0,playing=false,last=0;const end=Math.max(data.header.duration,0.01),el=document.getElementById('terminal');
function render(){el.textContent=data.events.filter(e=>e[0]<=t).map(e=>e[2]).join('').replaceAll('\\r','');el.scrollTop=el.scrollHeight;document.getElementById('bar').value=t/end;document.getElementById('time').textContent=t.toFixed(2)+' / '+end.toFixed(2)+' s';document.getElementById('status').textContent=t>=end?'Run complete — inspect PASS lines':'';}
function frame(now){if(playing){t=Math.min(end,t+(now-last)/1000*Number(document.getElementById('speed').value));render();if(t>=end){playing=false;document.getElementById('play').textContent='Replay';}}last=now;requestAnimationFrame(frame);}
document.getElementById('play').onclick=()=>{if(t>=end)t=0;playing=!playing;document.getElementById('play').textContent=playing?'Pause':'Play';};document.getElementById('restart').onclick=()=>{t=0;render();};render();requestAnimationFrame(frame);</script></html>'''
(OUT/'simulation_run.html').write_text(player.replace('__PAYLOAD__',payload))
print(json.dumps(summary,indent=2))
if code!=0 or summary['passed_suites']!=7:raise SystemExit('Test run failed; inspect results/simulation.log')
