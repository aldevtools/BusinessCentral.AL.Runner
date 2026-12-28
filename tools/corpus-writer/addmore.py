#!/usr/bin/env python3
"""usage: addmore.py <al file> <test> <n>   adds n continuation tests after <test>"""
import re, sys
path, test, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
s = open(path).read()
i = s.index('procedure %s(' % test)
j = s.index('\n    end;\n', i) + len('\n    end;\n')
if re.search(r'\bObserver\s*:', s[i:s.index('\n    begin\n', i)]):
    sys.exit('refused: %s declares a local Observer; declare it as a global variable of the test codeunit (the rest of a cut observation lives in it)' % test)
add = ''
for k in range(1, n + 1):
    # Observer is the GLOBAL variable of the test codeunit (the rest of a cut observation lives in it): a local one is a new, empty instance
    add += '\n    [Test]\n    procedure %s_More%d()\n    begin\n        Observer.More();\n    end;\n' % (test, k)
open(path, 'w').write(s[:j] + add + s[j:])
