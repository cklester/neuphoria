"""Times the programs that people know in several languages, for COMPARISON.md.

    python python/compare.py --neu ../source/build/neu.exe --neuc ../source/build/neuc.exe
        --neuc-options "-lib .../eu.a" --luajit luajit --cc "zig cc" --runs 7

Run it in the folder bench. Leave out a language and it is not measured. Each program is
run once for each round, all in turn, so that a slow moment of the computer does not hit
one language alone. It prints Markdown tables: the median time that each program reports
for its own work, and the most memory that its process used. All must report the same
check value, or it stops.
"""
import argparse
import os
import shlex
import statistics
import subprocess
import sys
import tempfile

PROGRAMS = [
    ("spell", "Spelling corrector"),
    ("lisp", "Small Lisp"),
    ("chip8", "CHIP-8 emulator"),
    ("rows", "Rows, half a million"),
    ("fp_nbody", "n-body"),
    ("spectral", "Spectral norm"),
    ("trees", "Binary trees"),
]


def run(command):
    """Runs a program, and gives the most memory it used, in bytes."""
    process = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
    if os.name == "nt":
        import ctypes
        from ctypes import wintypes

        class Counters(ctypes.Structure):
            _fields_ = [("cb", wintypes.DWORD), ("faults", wintypes.DWORD)] + [
                (name, ctypes.c_size_t) for name in (
                    "peak", "now", "peak_paged", "paged", "peak_nonpaged", "nonpaged", "pagefile", "peak_pagefile")]

        process.wait()
        counters = Counters()
        counters.cb = ctypes.sizeof(counters)
        ask = ctypes.windll.psapi.GetProcessMemoryInfo
        ask.argtypes = [wintypes.HANDLE, ctypes.POINTER(Counters), wintypes.DWORD]
        if not ask(int(process._handle), ctypes.byref(counters), counters.cb):
            raise ctypes.WinError()
        memory, status = counters.peak, process.returncode
    else:
        _, status, usage = os.wait4(process.pid, 0)
        process.returncode = status
        memory = usage.ru_maxrss * (1 if sys.platform == "darwin" else 1024)
    if status != 0:
        sys.exit("failed: " + " ".join(command))
    return memory


def table(title, languages, cells):
    print("\n" + title + "\n")
    print("| Program | " + " | ".join(languages) + " |")
    print("| --- |" + " ---: |" * len(languages))
    for name, called in PROGRAMS:
        print("| %s | %s |" % (called, " | ".join(cells.get((name, language), "") for language in languages)))


def main():
    parser = argparse.ArgumentParser()
    for option in ("neu", "neuc", "luajit", "cc"):
        parser.add_argument("--" + option)
    parser.add_argument("--neuc-options", default="")
    parser.add_argument("--runs", type=int, default=7)
    options = parser.parse_args()

    with tempfile.TemporaryDirectory() as folder:
        folder = folder.replace("\\", "/")
        out = folder + "/result.csv"
        languages, commands = [], {}

        def add(language, name, command):
            if language not in languages:
                languages.append(language)
            commands[name, language] = command + [out]

        for name, _ in PROGRAMS:
            source = "b_%s.ex" % name
            if options.neu:
                add("`neu`", name, [options.neu, "-batch", source])
            if options.neuc:
                exe = "%s/%s.exe" % (folder, name)
                subprocess.run([options.neuc, "-batch", "-con", "-silent", *shlex.split(options.neuc_options),
                                "-build-dir", "%s/build-%s" % (folder, name), "-o", exe, source],
                               check=True, stdin=subprocess.DEVNULL)
                add("`neuc`", name, [exe])
            add("Python", name, [sys.executable, "python/b_%s.py" % name])
            if options.luajit:
                add("LuaJIT", name, [options.luajit, "lua/b_%s.lua" % name])
                add("LuaJIT, JIT off", name, [options.luajit, "-joff", "lua/b_%s.lua" % name])
            if options.cc and os.path.exists("c/b_%s.c" % name):
                exe = "%s/c_%s.exe" % (folder, name)
                subprocess.run([*shlex.split(options.cc), "-O2", "-o", exe, "c/b_%s.c" % name, "-lm"], check=True)
                add("C", name, [exe])

        seconds, memory, checks = {}, {}, {}
        for _ in range(options.runs):
            for key, command in commands.items():
                used = run(command)
                with open(out) as f:
                    *_, took, check = f.read().strip().split(",")
                os.remove(out)
                seconds.setdefault(key, []).append(float(took))
                memory.setdefault(key, []).append(used)
                if checks.setdefault(key[0], check) != check:
                    sys.exit("%s in %s gives %s, not %s" % (*key, check, checks[key[0]]))

        table("Time in seconds", languages, {k: "%.3f" % statistics.median(v) for k, v in seconds.items()})
        table("Most memory in MB", languages, {k: "%.0f" % (statistics.median(v) / 1e6) for k, v in memory.items()})


main()
