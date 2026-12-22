"""MSVC /Zs syntax check of the patched Heist hook files against the Voidforged tree (no build, no link)."""
# Usage (Windows, from the repo root): python -I utils/scripts/rift/heist/cpp/check_hooks.py <Release-NMS-Server> <dir with patched zone/> lua_client.cpp special_attacks.cpp spells.cpp
# Patched dir: copy zone/lua_client.h, lua_client.cpp, special_attacks.cpp, spells.cpp into <dir>/zone, then run `git apply heist-hooks.patch` in <dir>.
import os, pathlib, shutil, subprocess, sys, tempfile
root=pathlib.Path(sys.argv[1])          # Release-NMS-Server (repo checkout)
patched=pathlib.Path(sys.argv[2])       # dir holding patched zone/*.cpp|h
vc=pathlib.Path(os.environ.get("VCPKG_INCLUDE","C:/EQEMU/build/vcpkg_installed/x64-windows/include"))  # any EQEmu vcpkg build
vcvars=os.environ.get("VCVARS","C:/Program Files/Microsoft Visual Studio/18/Community/VC/Auxiliary/Build/vcvars64.bat")
env=os.environ.copy()
for line in subprocess.check_output(f'call "{vcvars}" >nul && set',shell=True,text=True,errors='replace').splitlines():
    k,sep,val=line.partition('=')
    if sep and k: env[k.upper()]=val
cl=shutil.which("cl.exe",path=env["PATH"]); assert cl
with tempfile.TemporaryDirectory() as tmp:
    wd=pathlib.Path(tmp)
    shutil.copytree(root/"zone",wd/"zone")
    for f in (patched/"zone").iterdir(): shutil.copyfile(f,wd/"zone"/f.name)
    inc=[wd/"zone",root,root/"common",root/"libs/luabind",root/"submodules/websocketpp",root/"submodules/glm",root/"submodules/cereal/include",root/"submodules/fmt/include",root/"submodules/recastnavigation/Detour/Include",vc,vc/"luajit",vc/"mysql"]
    defs="_MBCS WIN32 _WINDOWS NDEBUG _CRT_SECURE_NO_WARNINGS NOMINMAX WIN32_LEAN_AND_MEAN ZONE BOOST_BIND_GLOBAL_PLACEHOLDERS GLM_FORCE_RADIANS GLM_FORCE_CTOR_INIT GLM_ENABLE_EXPERIMENTAL LUA_EQEMU _HAS_AUTO_PTR_ETC=1".split()
    rc=0
    for f in sys.argv[3:]:
        args=[cl,"/Zs","/nologo","/std:c++20","/EHsc","/MD","/bigobj","/utf-8","/W0","/permissive"]+["/I"+str(p) for p in inc]+["/D"+d for d in defs]
        r=subprocess.run(args+[str(wd/"zone"/f)],env=env,cwd=wd/"zone",capture_output=True,text=True,errors="replace")
        out=[l for l in (r.stdout+r.stderr).splitlines() if "error" in l.lower()]
        print(f, "OK" if r.returncode==0 else "FAIL", *out[:15], sep="\n  ")
        rc|=r.returncode
    sys.exit(rc)
