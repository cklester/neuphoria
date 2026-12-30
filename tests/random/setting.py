# what compare.py and shorten.py have in common
import os,subprocess,sys
HERE=os.path.dirname(os.path.abspath(__file__)); TOP=os.path.dirname(os.path.dirname(HERE))
WINDOWS=os.name=='nt'; EXE='.exe' if WINDOWS else ''
BUILD=os.path.abspath(os.environ.get('NEU_BUILD',os.path.join(TOP,'source','build')))
INCLUDE=os.path.join(TOP,'include'); JOBS=int(os.environ.get('JOBS',max(1,(os.cpu_count() or 2)//3)))
NEU=[os.path.join(BUILD,'neu'+EXE),'-batch','-i',INCLUDE]
NEUC=[os.path.join(BUILD,'neuc'+EXE),'-batch','-con','-i',INCLUDE,'-lib',os.path.join(BUILD,'eu.a'),'-zig']+os.environ.get('OPTIONS','').split()
sys.stdout.reconfigure(encoding='utf-8',errors='replace')

def run(command,folder,seconds,out):
    # the exit code, or 'timeout'. What it prints goes to the file
    with open(out,'wb') as f:
        p=subprocess.Popen(command,cwd=folder,stdin=subprocess.DEVNULL,stdout=f,stderr=subprocess.STDOUT,start_new_session=not WINDOWS)
        try: return p.wait(seconds)
        except subprocess.TimeoutExpired:
            if WINDOWS: subprocess.run(['taskkill','/T','/F','/PID',str(p.pid)],capture_output=True)
            else: os.killpg(p.pid,9)
            p.wait(); return 'timeout'
