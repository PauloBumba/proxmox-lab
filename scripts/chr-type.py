#!/usr/bin/env python3
"""Type into a PVE VM VGA console via qm sendkey — one key event per call."""
import subprocess, sys, time

VMID = sys.argv[1]
TEXT = sys.argv[2] if len(sys.argv) > 2 else ''
DELAY = float(sys.argv[3]) if len(sys.argv) > 3 else 0.1

PLAIN = {'/':'slash','.':'dot','-':'minus','=':'equal',',':'comma',';':'semicolon',
         "'":'apostrophe','[':'bracket_left',']':'bracket_right','\\':'backslash',
         '`':'backquote',' ':'spc'}
SHIFTED = {'!':'1','@':'2','#':'3','$':'4','%':'5','^':'6','&':'7','*':'8','(':'9',')':'0',
           '_':'minus','+':'equal',':':'semicolon','"':'apostrophe','{':'bracket_left',
           '}':'bracket_right','|':'backslash','<':'comma','>':'dot','?':'slash','~':'backquote'}

def send(*keys):
    for k in keys:
        subprocess.run(['qm','sendkey',VMID,k],capture_output=True)
        time.sleep(DELAY)

def type_text(s, enter=True):
    for ch in s:
        if ch.isalpha():
            if ch.isupper():
                send('shift', ch.lower())
            else:
                send(ch.lower())
        elif ch.isdigit():
            send(ch)
        elif ch in PLAIN:
            send(PLAIN[ch])
        elif ch in SHIFTED:
            send('shift', SHIFTED[ch])
        else:
            print(f'WARN no key for {ch!r}')
    if enter:
        send('ret')

if __name__ == '__main__':
    type_text(TEXT)
