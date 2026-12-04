#!/usr/bin/env python3
"""Run Simple-CDD without its obsolete Debian Trixie i386 installer fetch."""

from pathlib import Path
import shutil
import sys


_OBSOLETE_I386_FETCH = """                    # For amd64 builds: debian-cd (>= 3.1.36) needs the i386 installer images,
                    # cf. https://salsa.debian.org/images-team/debian-cd/-/commit/8a8e6238.
                    if a == "amd64" and "i386" not in self.env.get("ARCHES"):
                        self.env.append("checksum_files",
                                        os.path.join("dists", self.env.format("{DI_CODENAME}/main/installer-{a}/{di_release}/images/{checksum_file_type}", a="i386")))
"""
_OBSOLETE_I386_GUARD = 'if a == "amd64" and "i386" not in self.env.get("ARCHES"):'


def main() -> None:
    command = shutil.which("build-simple-cdd")
    if command is None:
        raise SystemExit("build-simple-cdd is not installed")

    executable = Path(command).resolve()
    source = executable.read_text()
    if _OBSOLETE_I386_FETCH in source:
        source = source.replace(_OBSOLETE_I386_FETCH, "", 1)
    elif _OBSOLETE_I386_GUARD in source:
        raise SystemExit("unsupported Simple-CDD i386-installer compatibility block")

    sys.argv[0] = str(executable)
    namespace = {"__name__": "__main__", "__file__": str(executable)}
    exec(compile(source, str(executable), "exec"), namespace)


if __name__ == "__main__":
    main()
