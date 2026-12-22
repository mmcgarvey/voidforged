"""Runs sim.lua (the tier 501+ affix/pylon mock test) under Lua 5.1 via lupa: python run_sim.py"""
import os, sys, lupa.lua51 as l
here = os.path.dirname(os.path.abspath(__file__))
os.environ["RIFT"] = os.path.normpath(os.path.join(here, "..", "..")).replace("\\", "/")
L = l.LuaRuntime()
f = L.eval('function(p) local f, e = loadfile(p) if not f then error(e) end return f() end')
f(os.path.join(here, "sim.lua").replace("\\", "/"))
