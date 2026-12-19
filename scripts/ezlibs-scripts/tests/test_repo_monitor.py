from pathlib import Path
import os, subprocess, tempfile, textwrap, re, shutil
script=Path('install_server_repo_monitor.sh').read_text()
helper=script.split("<<'MONITOR_SH'\n",1)[1].split("\nMONITOR_SH\n",1)[0]
def run(cmd,cwd=None,env=None,check=True):
    return subprocess.run(cmd,cwd=cwd,env=env,check=check,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
def git(cwd,*args): return run(['git','-C',str(cwd),*args]).stdout.strip()
def write(path,s): path.parent.mkdir(parents=True,exist_ok=True);path.write_text(s)
def scenario(name,setup=None,mutate=None,expected_stop=True,expected_exit=0,expected_remote=True,expect_stash=False,ack=True,mode='stash',change=True,fail_merge=False,initial_on=True,tracked_memory=False,ack_lost=False):
    with tempfile.TemporaryDirectory(prefix='onb-monitor-') as d:
        root=Path(d); remote=root/'remote.git'; src=root/'src'; dst=root/'server'; rt=root/'runtime';rt.mkdir()
        run(['git','init','--bare','-q','--initial-branch=main',str(remote)])
        run(['git','clone','-q',str(remote),str(src)])
        git(src,'config','user.name','Remote');git(src,'config','user.email','remote@local')
        write(src/'script.lua','old code\n');write(src/'other.lua','old other\n');write(src/'.gitignore','local.cache\n');write(src/'scripts'/'ezlibs-config.lua','shared config')
        if tracked_memory:write(src/'memory'/'players.json','old data')
        git(src,'add','.');git(src,'commit','-qm','base');git(src,'push','-qu','origin','main')
        run(['git','clone','-q',str(remote),str(dst)])
        base=git(dst,'rev-parse','HEAD')
        if setup:setup(dst,src)
        if change:
            write(src/'script.lua','upstream code\n')
            if mutate:mutate(src)
            git(src,'add','-A');git(src,'commit','-qm','upstream');git(src,'push','-q')
        target=git(src,'rev-parse','HEAD')
        # Simulate service lifecycle and monotonic elapsed time. Mock only
        # external side effects, not Git's stash, status, diff or merge.
        b=root/'bin';b.mkdir()
        def exe(name,body):
            p=b/name;p.write_text('#!/bin/sh\nset -eu\n'+body);p.chmod(0o755)
        exe('systemctl','''case "$1" in
        is-active) [ "$(cat "$STATE")" = on ];;
        stop) echo stop >> "$EVENTS"; echo off > "$STATE";;
        start) echo start >> "$EVENTS"; echo on > "$STATE";;
        *) exit 1;;
        esac''')
        exe('runuser','''[ "$1" = -u ]; shift 2; [ "$1" = -- ]; shift; exec "$@"''')
        exe('date','''cat "$CLOCK"''')
        exe('sleep','''now=$(cat "$CLOCK"); now=$((now+$1)); printf '%s\\n' "$now" > "$CLOCK"
        printf 'sleep %s\\n' "$1" >> "$EVENTS"
        if [ "$DO_ACK" = yes ] && { [ "$ACK_LOST" = no ] || [ "$1" -lt 300 ]; } && [ -f "$RUNTIME_TEST/notice" ] && [ "$(sed -n '3p' "$RUNTIME_TEST/notice")" = pending ]; then
          token=$(sed -n '2p' "$RUNTIME_TEST/notice"); printf '%s %s\\n' "$token" "$now" > "$RUNTIME_TEST/ack/ack"
        fi''')
        # Installation mkdir normally root; mock only owner setting.
        # actual command arguments: -d -o USER -m 0700 PATH
        exe('install','''[ "$1" = -d ]; mkdir -p "$6"; chmod 0700 "$6"''')
        exe('git',f'''if [ "${{FAIL_MERGE:-no}}" = yes ]; then
          for arg do [ "$arg" != merge ] || exit 1; done
        fi
        exec "{shutil.which('git')}" "$@"''')
        h=root/'helper';h.write_text(helper.replace('PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin','PATH="'+str(b)+':/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"').replace('RUNTIME="/run/${SERVER_UNIT%.service}-repo-monitor"','RUNTIME="'+str(rt)+'"'))
        h.chmod(0o755); env=dict(os.environ,STATE=str(root/'state'),EVENTS=str(root/'events'),CLOCK=str(root/'clock'),RUNTIME_TEST=str(rt),DO_ACK='yes' if ack else 'no',ACK_LOST='yes' if ack_lost else 'no',FAIL_MERGE='yes' if fail_merge else 'no')
        write(root/'state','on\n' if initial_on else 'off\n');write(root/'events','');write(root/'clock','1766000000\n')
        write(root/'helper.conf','\n'.join(['# Managed by install_server_repo_monitor.sh','net-battle-server.service',str(dst),os.environ.get('USER','agent'),'main','refs/remotes/origin/main','origin','120',mode,'300','5',os.environ.get('USER','agent'),':(glob)**/memory/**',':(glob)**/_DEBUGGING/**',':(glob)**/*.log','local::(glob)**/ezlibs-config.lua'])+'\n')
        result=run([str(h)],env=env,check=False)
        events=(root/'events').read_text()
        try:
            assert result.returncode==expected_exit, result.stdout
            assert ('stop\n' in events)==expected_stop,(events,result.stdout)
            if expected_stop:
                assert 'start\n' in events and events.index('sleep 300')<events.index('stop\n'),events
            assert git(dst,'rev-parse','HEAD')==(target if expected_remote else base)
            assert (root/'state').read_text().strip()==('on' if initial_on else 'off')
            assert not (rt/'notice').exists()
            stash=git(dst,'stash','list')
            assert bool(stash)==expect_stash,(stash,result.stdout)
            if expect_stash:
                assert 'Retained stash:' in result.stdout and 'Stashed working-tree:' in result.stdout,result.stdout
            print('PASS',name, '\n',result.stdout.strip().replace('\n',' | '))
            if name=='dirty staged/unstaged':
                assert (dst/'memory'/'player.json').read_text()=='LIVE'
                assert (dst/'script.lua').read_text()=='upstream code\n'
                assert 'other.lua' in result.stdout and 'script.lua' in result.stdout
            if name=='merge failure':
                assert (dst/'script.lua').read_text()=='local code\n'
                assert 'Local modifications restored' in result.stdout
            if name=='ignored collision':
                assert (dst/'local.cache').read_text()=='keep ignored data'
            if name=='protected local data':
                assert (dst/'memory'/'players.json').read_text()=='LIVE'
            if name=='unsafe staged deletion':
                assert (dst/'script.lua').read_text()=='untracked replacement'
        except Exception:
            print('FAIL',name,'\n',result.stdout,'\nevents',events);raise
def dirty(d,s):
    write(d/'script.lua','local code\n');write(d/'other.lua','local other\n');git(d,'add','other.lua');write(d/'memory'/'player.json','LIVE')
def unsafe(d,s):
    git(d,'rm','--cached','script.lua');write(d/'script.lua','untracked replacement')
scenario('clean update')
scenario('no changes',change=False,expected_stop=False)
scenario('dirty staged/unstaged',setup=dirty,expect_stash=True)
scenario('skip local mode',setup=dirty,mode='skip',expected_stop=False,expected_remote=False)
scenario('merge failure',setup=dirty,expect_stash=True,expected_remote=False,expected_exit=1,fail_merge=True)
scenario('no Lua acknowledgment',ack=False,expected_stop=False,expected_remote=False,expected_exit=1)
scenario('protected incoming',mutate=lambda s:write(s/'memory'/'player.json','incoming'),expected_stop=False,expected_remote=False)
scenario('unsafe staged deletion',setup=unsafe,expected_stop=False,expected_remote=False,expected_exit=1)

scenario('manually stopped',initial_on=False,expected_stop=False,expected_remote=False)
scenario('ack lost during warning',ack_lost=True,expected_stop=False,expected_remote=False,expected_exit=1)
scenario('protected local data',tracked_memory=True,setup=lambda d,s:write(d/'memory'/'players.json','LIVE'),expected_stop=False,expected_remote=False)
scenario('ignored collision',setup=lambda d,s:write(d/'local.cache','keep ignored data'),mutate=lambda s:(write(s/'local.cache','remote cache'),git(s,'add','-f','local.cache')),expected_stop=True,expected_remote=False,expected_exit=1)

scenario('dirty server configuration',setup=lambda d,s:write(d/'scripts'/'ezlibs-config.lua','server override'),expected_stop=False,expected_remote=False)
scenario('clean upstream config change',mutate=lambda s:write(s/'scripts'/'ezlibs-config.lua','updated shared config'))
