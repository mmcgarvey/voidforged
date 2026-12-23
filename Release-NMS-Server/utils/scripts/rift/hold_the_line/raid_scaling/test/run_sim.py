"""Offline test for Hold the Line raid scaling (Lua 5.1 via lupa: pip install lupa).

    python run_sim.py <rift folder>

<rift folder> = utils/scripts/rift of a tree WITHOUT this change (it holds lua_modules/ and hold_the_line/).
The new files are read from this package (../hold_the_line). Party sizes 7-72 are split over a few processes."""
import os, subprocess, sys

here = os.path.dirname(os.path.abspath(__file__))


def worker(rift, lo, hi, misc):
    import lupa.lua51 as l
    rift = os.path.abspath(rift).replace("\\", "/")
    L = l.LuaRuntime()
    g = L.globals()
    g.SIM_RIFT, g.SIM_OLD = rift, rift + "/hold_the_line"
    g.SIM_NEW = os.path.normpath(os.path.join(here, "..", "hold_the_line")).replace("\\", "/")
    g.SIM_LO, g.SIM_HI, g.SIM_MISC = int(lo), int(hi), misc == "1"
    f = L.eval('function(p) local f, e = loadfile(p) if not f then error(e) end return f() end')
    f(os.path.join(here, "sim.lua").replace("\\", "/"))


def main(rift):
    n = max(1, min(6, (os.cpu_count() or 2) // 2))
    cuts = [7 + 66 * i // n for i in range(n + 1)]
    procs = [subprocess.Popen([sys.executable, os.path.abspath(__file__), rift, str(cuts[i]), str(cuts[i + 1] - 1),
                               "1" if i == 0 else "0"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
             for i in range(n)]
    checks = fails = 0
    rows, crashed = [], False
    for p in procs:
        out, summed = p.communicate()[0], False
        for line in out.splitlines():
            if line.startswith("ROW "):
                rows.append(line[4:])
            elif line.startswith("SUM "):
                c, f = line.split()[1:]
                checks, fails, summed = checks + int(c), fails + int(f), True
            else:
                print(line)
        crashed = crashed or p.returncode != 0 or not summed   # a part that never reported is a failure
    print(f"{checks} checks, {fails} failed" + (", and a part CRASHED" if crashed else ""))
    print("\nMobs and mob HP by raid size (waves 10, 30 and 60 are champion waves: escort only)")
    print("players " + "".join(f"{'wave ' + str(w):>13}" for w in (1, 10, 15, 30, 45, 60, 78)))
    print("\n".join(rows))
    return 1 if fails or crashed else 0


if __name__ == "__main__":
    if len(sys.argv) == 5:
        worker(*sys.argv[1:])
    elif len(sys.argv) == 2:
        sys.exit(main(sys.argv[1]))
    else:
        sys.exit(__doc__)
