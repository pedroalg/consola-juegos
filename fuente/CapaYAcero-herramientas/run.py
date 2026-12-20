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
lua.execute(open(here + '/prueba.lua').read())
