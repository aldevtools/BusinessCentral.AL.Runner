#!/usr/bin/env python3
"""Writes hosts.txt: the host matrix of hosts.tsv (see UriHosts.cs). `{c*n}` is the character c, n times."""
import itertools

NUMBERS = "0 1 9 10 255 256 257 999 65535 65536 16777215 16777216 4294967295 4294967296".split()
FORMS = "00 01 010 0377 0400 08 0x0 0x1 0xff 0x100 0x7f 0X1F 0x".split()
NAMES = "a test a- -a a_b _a A loopback localhost LoopBack".split()
ALL = NUMBERS + FORMS + NAMES
hosts = []
hosts += ALL
hosts += [a + "." + b for a, b in itertools.product(ALL, repeat=2)]
for n, chosen in ((3, "0 1 255 256 65535 65536 010 0x1 08 a"), (4, "0 1 255 256 0x7f 010 a"), (5, "1 256 a")):
    hosts += [".".join(p) for p in itertools.product(chosen.split(), repeat=n)]
# empty labels, leading and trailing dots, hyphens and underscores alone
hosts += [f for h in ALL for f in (h + ".", h + "..", "." + h)]
hosts += [h + "." for h in ("1.2", "1.2.3", "1.2.3.4", "a.test", "256.1", "0x7f.0.0.1")]
hosts += "a..test a-..test -a..test a..-b.test b..web.test . .. - _ -. _. 1- a.- a.-b a._ 1.2..3".split()
hosts += "18446744073709551617 0000000000000000001 0x00000001 0x100000000 0xg 09.1 1.09 0.0.0.00000".split()
# label and host lengths
for n in (1, 63, 64, 255, 256, 257, 1000, 1001, 4000):
    for c in ("a", "A", "1"):
        for h in ("{%s*%d}" % (c, n),):
            hosts += [h, h + ".test", h + ".", "-" + h, h + "-", "_" + h, "test." + h]
    hosts += ["{0*%d}1" % n, "0x{0*%d}1" % n]
dot = lambda k: ".".join(["{a*63}"] * k)
for k in (1, 3, 4, 8, 31, 62):
    hosts += [dot(k), dot(k) + ".", "-a." + dot(k), "{a*64}." + dot(k), dot(k) + ".a"]
# the 256 characters of a name that is no DNS name
for total in (255, 256, 257):
    hosts += ["{a*64}.{a*%d}" % (total - 65), "-a.{a*63}.{a*63}.{a*63}.{a*%d}" % (total - 195), "{a*64}.{a*63}.{a*%d}." % (total - 130)]
# every label kind at every position of one to four labels: letters, digits, a leading hyphen or underscore, valid and invalid
# punycode, empty. A name with one of the odd labels or a label above 63 is no DNS name, so both readings occur. Also upper case,
# and each name after a label of 64 characters (never a DNS name).
KINDS = ["a", "1", "-a", "_a", "xn--nxasmq6b", "xn--a", ""]
for n in (1, 2, 3, 4):
    for labels in itertools.product(KINDS, repeat=n):
        name = ".".join(labels)
        hosts += [name, name.upper()]
        if n < 4:
            hosts += ["{a*64}." + name, "{A*64}." + name.upper()]
# other spellings of punycode, at every position
XN = "xn-- xn--a xn--0 xn--- xn---a xn--a- xn--_ xn--a_b xn--999999999 xn--zzzzzzzz xn--ls8h xn--nxasmq6b xn--maana-pta Xn--a xN--nxasmq6b XN-- xn-a xn- axn--a -xn--a _xn--a XN--nxasmq6b".split()
for x in XN:
    for name in (x, x + ".test", "a." + x, "a." + x + ".test", "a.a." + x, "a.a.a." + x):
        hosts += [name, name + ".", "-a." + name, "{a*64}." + name]
for h in dict.fromkeys(hosts):
    if h:
        print(h)
