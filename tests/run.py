"""Compile every BazLoot Lua file as Lua 5.1, then run the smoke test.

    python -m pip install lupa
    python tests/run.py
"""
from pathlib import Path
from xml.etree import ElementTree
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

lua = LuaRuntime(unpack_returned_tuples=True)
compile_check = lua.eval("function(code, name) local f, e = loadstring(code, name); return f ~= nil, e end")
for file in sorted(ROOT.rglob("*.lua")):
    ok, error = compile_check(file.read_text(encoding="utf-8"), str(file.relative_to(ROOT)))
    assert ok, error

run = lua.eval("""function(code, name, private)
    local f = assert(loadstring(code, name))
    return f("BazLoot", private)
end""")
lua.execute((ROOT / "tests/stubs.lua").read_text(encoding="utf-8"))
private = lua.table()
toc = (ROOT / "BazLoot.toc").read_text(encoding="utf-8")
for line in toc.splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    path = ROOT / line.replace("\\", "/")
    assert path.exists(), f"{line} is listed in the TOC but missing"
    run(path.read_text(encoding="utf-8"), line, private)
lua.execute((ROOT / "tests/smoke.lua").read_text(encoding="utf-8"))
lua.execute((ROOT / "tests/notifications.lua").read_text(encoding="utf-8"))
binding = ElementTree.parse(ROOT / "Bindings.xml").find("Binding[@name='BAZLOOT_SWAP']")
assert binding is not None and binding.text
lua.execute((ROOT / "tests/swap.lua").read_text(encoding="utf-8"), binding.text)

lua.execute((ROOT / "tests/upgrades.lua").read_text(encoding="utf-8"))
