
import itertools
import math
import platform
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
PREFIX = [] if platform.system() == 'Linux' else ['docker', '--context', 'colima-fasm-x86', 'exec', '-i', '-w', '/system_programming/Lab_8', 'system-programming-fasm']

def command(*args):
    return PREFIX + list(args)

def run(*args, expected=0):
    p = subprocess.run(command(*args), cwd=HERE, text=True, capture_output=True, timeout=120)
    assert p.returncode == expected, (args, p.returncode, p.stdout, p.stderr)
    return p.stdout

def start(*args):
    return subprocess.Popen(command(*args), cwd=HERE, text=True, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

LINES = [(0,1,2),(3,4,5),(6,7,8),(0,3,6),(1,4,7),(2,5,8),(0,4,8),(2,4,6)]

def game(moves, outcome, bad=False):
    server = start('./task1.out', 'server')
    first = server.stdout.readline()
    assert 'Waiting' in first, first
    client = start('./task1.out', 'client', '127.0.0.1')
    sx = ''.join(str(v+1)+'\n' for v in moves[::2])
    so = ''.join(str(v+1)+'\n' for v in moves[1::2])
    if bad:
        sx = '\n0\n10\nabc\n' + '9'*1000 + '\n' + sx[:2] + str(moves[0]+1)+'\n' + sx[2:]
    try:
        server.stdin.write(sx)
        server.stdin.close()
        server.stdin = None
        out_o, err_o = client.communicate(so, timeout=30)
        out_x, err_x = server.communicate(timeout=30)
        assert server.returncode == client.returncode == 0, (out_x, out_o, err_x, err_o)
        assert outcome in out_x and outcome in out_o, (out_x, out_o)
        final = ['1','2','3','4','5','6','7','8','9']
        for i,v in enumerate(moves): final[v] = 'XO'[i%2]
        board = ''.join(' '.join(final[i:i+3])+'\n' for i in [0,3,6])
        assert board+outcome+'\n' in out_x and board+outcome+'\n' in out_o
        if bad: assert out_x.count('Invalid move;') == 6, out_x
        return first+out_x, out_o
    finally:
        for p in (server, client):
            if p.poll() is None: p.kill(); p.wait()

def check_games():
    for line in LINES:
        others = [v for v in range(9) if v not in line]
        moves = [line[0],others[0],line[1],others[1],line[2]]
        game(moves, 'Winner: X')
        xs = next(c for c in itertools.combinations(others,3) if not any(set(w) <= set(c) for w in LINES))
        moves = [xs[0],line[0],xs[1],line[1],xs[2],line[2]]
        game(moves, 'Winner: O')
    game([0,1,2,4,3,5,7,6,8], 'Draw')
    demo = game([0,3,1,4,2], 'Winner: X', bad=True)
    for args in [(),('bad',),('server','extra'),('client',),('client','999.0.0.1')]:
        run('./task1.out', *args, expected=2)
    run('./task1.out', 'client', '127.0.0.1', expected=1)
    server = start('./task1.out','server')
    assert 'Waiting' in server.stdout.readline()
    client = start('./task1.out','client','127.0.0.1')
    try:
        server.stdin.close(); server.stdin = None
        client.stdin.close(); client.stdin = None
        ox, _ = server.communicate(timeout=30)
        oo, _ = client.communicate(timeout=30)
        assert server.returncode == client.returncode == 1, (ox,oo)
    finally:
        for p in (server,client):
            if p.poll() is None: p.kill(); p.wait()
    for token in ['0', '1']:
        server = start('./task1.out','server')
        assert 'Waiting' in server.stdout.readline()
        peer = start('bash','-c', 'exec 3<>/dev/tcp/127.0.0.1/39023; dd bs=1 count=1 <&3 >/dev/null 2>/dev/null; printf '+token+' >&3')
        try:
            server.stdin.write('1\n'); server.stdin.close(); server.stdin = None
            peer.communicate(timeout=30)
            out, _ = server.communicate(timeout=30)
            assert server.returncode == 1, out
        finally:
            for p in (server,peer):
                if p.poll() is None: p.kill(); p.wait()
    print('Games: 8 X wins + 8 O wins + draw + invalid input + EOF/disconnect + bad peer moves: OK')
    print('Demo (server):\n'+demo[0])

POINTS = [math.pi/5, 1.0, math.pi/2, 2.5, 3.1, math.pi]
TOLERANCES = [1e-2,1e-3,1e-4]

def check_series():
    import mpmath as mp
    mp.mp.dps = 60
    print('x              eps       n       sum               actual error')
    for x in POINTS:
        for eps in TOLERANCES:
            out = run('./task2.out',repr(x),str(eps))
            match = re.search(r'n=(\d+) sum=([-\d.]+)',out)
            assert match, out
            n = int(match[1]); reported = float(match[2])
            xx = mp.mpf(x)
            target = (xx*xx-mp.pi**2/3)/4
            total = mp.mpf(0)
            first = None
            for k in range(1,n+1):
                total += (-1)**k*mp.cos(k*xx)/(mp.mpf(k)**2)
                if abs(total-target) <= mp.mpf(eps) and first is None: first = k
            error = abs(total-target)
            assert first == n, (out, first)
            assert error <= mp.mpf(eps), (out,error)
            assert abs(total-reported) < mp.mpf('6e-13'), (out,total)
            print(f'{x:.12f}  {eps:.0e}  {n:6d}  {reported: .12f}  {float(error):.3e}')
    for args in [(),('1',),('0','0.001'),('4','0.001'),('nan','0.001'),('inf','0.001'),('1','0'),('1','nan'),('1','1e-10'),('1x','0.001'),('1','0.001x'),('','0.001')]:
        run('./task2.out',*args,expected=2)
    print('Series: 18 cases, independent 60-digit reference and first-hit N: OK')
    print('Argument validation: OK')

if __name__ == '__main__':
    check_games()
    check_series()
