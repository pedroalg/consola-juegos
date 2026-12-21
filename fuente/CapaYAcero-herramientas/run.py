import sys
try:
    import lupa.luajit21 as lupa
except ImportError:
    import lupa.luajit20 as lupa
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
print(lua.eval('jit and jit.version or _VERSION'))
here = sys.argv[1]; game = sys.argv[2]
lua.globals().HERE = here; lua.globals().DIR = game
lua.execute('arg = nil')
if len(sys.argv) > 3: lua.globals().ONLY = int(sys.argv[3])
if len(sys.argv) > 4: lua.globals().VERBOSE = True
if len(sys.argv) > 7: lua.globals().TRACE = int(sys.argv[5]); lua.globals().T0 = float(sys.argv[6]); lua.globals().T1 = float(sys.argv[7])
lua.execute(open(here + '/prueba.lua').read())
