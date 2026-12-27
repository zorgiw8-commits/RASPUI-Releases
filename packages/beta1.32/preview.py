"""Build the personal 1.32 preview locally. No upload or release."""
from copy import copy
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile

source = Path(__file__).resolve().parent.parent / "beta1.31" / "module.zip"
if sha256(source.read_bytes()).hexdigest() != "de7aff43860642d616bd1f8674c090e7902642fb77ae6f9072f766ce2fc0b339":
    raise ValueError("Unexpected base package")
output = Path("RaspuMining-1.32-personal.zip")
ui = "RASPUI_Mining/Interface.lua"
toc = "RASPUI_Mining/RASPUI_Mining.toc"
with ZipFile(source) as base:
    lines = base.read(ui).splitlines(keepends=True)
    # Remove the two footer widgets only in the pinned 1.31 layout.
    del lines[1638]
    del lines[536:540]
    changes = {
        ui: b"".join(lines),
        toc: base.read(toc).replace(b"beta1.31", b"beta1.32"),
    }
    if b"Motor TMB" in changes[ui] or b"beta1.32" not in changes[toc]:
        raise ValueError("Preview validation failed")
    with ZipFile(output, "x") as preview:
        for name in base.namelist():
            preview.writestr(copy(base.getinfo(name)), changes.get(name, base.read(name)))
    with ZipFile(output) as preview:
        if preview.testzip() or preview.namelist() != base.namelist():
            raise ValueError("Archive verification failed")
        for name in preview.namelist():
            if preview.read(name) != changes.get(name, base.read(name)):
                raise ValueError(name)
