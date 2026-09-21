#!/usr/bin/env python3
"""Split a BEMSH .blst listing into .lst / .sym / .xref."""

from __future__ import annotations

import re
import sys
from pathlib import Path


def err(msg: str) -> None:
    print(f"{Path(sys.argv[0]).name}: {msg}", file=sys.stderr)
    sys.exit(1)


def chop(s: str) -> str:
    return s.strip()


def read_blst(path: Path) -> list[str]:
    data = path.read_bytes()
    if data.startswith(b"\xef\xbb\xbf"):
        data = data[3:]
    return data.decode("utf-8").splitlines()


def validate(lines: list[str], path: Path) -> None:
    flags = 0
    for line in lines:
        if re.match(r"^0-0", line):
            flags |= 1
        if re.match(r"^ТПС", line):
            flags |= 2
        if re.match(r"^ЧИСЛО ОШИБОК=0000", line):
            flags |= 4
        if re.match(r"^ПЕЧМАК", line):
            flags |= 8
        if re.match(r"^БТМАЛФ", line):
            err(f"{path} is not a conforming BEMSH listing file.")
    if flags != 15:
        err(f"{path} is not a conforming BEMSH listing file.")


def extract_lst(lines: list[str], mdl_name: str) -> list[str]:
    i = 0
    while i < len(lines):
        hit = bool(re.match(r"^ОШИБКИ", lines[i]))
        i += 1
        if hit:
            break
    out: list[str] = []
    while i < len(lines):
        line = lines[i]
        if line.startswith(mdl_name):
            break
        i += 1
        if re.search(r"МАКРО-БЕМШ ВЕР", line):
            continue
        if re.match(r"^ОШИБКИ", line):
            continue
        out.append(line)
    return out


def extract_sym(lines: list[str]) -> list[str]:
    i = 0
    while i < len(lines):
        hit = "*МЕТ*" in lines[i]
        i += 1
        if hit:
            break
    out: list[str] = []
    while i < len(lines):
        line = lines[i]
        if re.search(r"МАКРО-БЕМШ ВЕР", line):
            break
        out.append(line)
        i += 1
    return out


def extract_xref(lines: list[str]) -> list[str]:
    i = 0
    while i < len(lines):
        hit = bool(re.match(r"^МЕТКА  ЗНАЧ", lines[i]))
        i += 1
        if hit:
            break
    out: list[str] = []
    while i < len(lines):
        line = lines[i]
        if re.match(r"^ ?\*+$", line):
            break
        out.append(line)
        i += 1
    return out


class LineReader:
    """One-line pushback, matching the shell _next_* helpers."""

    def __init__(self, lines: list[str]) -> None:
        self._lines = list(lines)
        self._pushed: str | None = None
        self._have_push = False

    def next_lst(self) -> str | None:
        if not self._have_push:
            if not self._lines:
                return None
            line = self._lines.pop(0)
        else:
            line = self._pushed
            self._have_push = False
            if line is None:
                return None
        while True:
            if not self._lines:
                break
            cur = self._lines.pop(0)
            if len(cur) >= 61 and cur[60] == "+":
                line += cur[61:]
            else:
                self._pushed = cur
                self._have_push = True
                break
        return line

    def next_xref(self) -> str | None:
        if not self._have_push:
            if not self._lines:
                return None
            line = self._lines.pop(0)
        else:
            line = self._pushed
            self._have_push = False
            if line is None:
                return None
        while True:
            if not self._lines:
                break
            cur = self._lines.pop(0)
            if cur[:1] == " ":
                line += cur[18:]
            else:
                self._pushed = cur
                self._have_push = True
                break
        return line


# Source field parse (unanchored, like bash [[ =~ ]])
_SRC_RE = re.compile(
    r"([^\W\d_]*[^\W_]*)\s+"
    r"(\S+)\s*"
    r"(\S*)\s*"
    r"(.*)$",
    re.UNICODE,
)

_MAIN_RE = re.compile(r"^.{24}(.)(.{5})(.{18}).(.{4}).(.)(.{4}).(.*)$")
_SHORT_RE = re.compile(r"^.{24}(.)(.{5})(.*)$")
_CODE22_RE = re.compile(r"^ +00 22$")
_BLANK_RE = re.compile(r"^\s*$")
_SYM_RE = re.compile(r"(.{6}) ([0-7]{5})(.*)")


def lst_format(lines: list[str]) -> str:
    out = [
        "lineNo`lineGen`lineSrc`isGen`align`addr`code`"
        "label`opcode`operands`comment`commentLine`rawLine\n"
    ]
    reader = LineReader(lines)
    line_no = 0
    while True:
        line = reader.next_lst()
        if line is None:
            break
        align = code = source = addr = label = opcode = operands = comment = comment_line = ""
        line_src = 0
        line_gen = 0
        is_gen = "n"
        line_no += 1

        m = _MAIN_RE.match(line)
        if m:
            a, ad, cd, lg, ig, ls, src = m.groups()
            if a == " ":
                align = ""
            elif a == "_":
                align = "r"
            else:
                align = "l"
            addr = chop(ad)
            code = chop(cd)
            # bash `lineGen=10#${field}` aborts the lst loop on blank/invalid
            if not lg.strip().isdigit() or not ls.strip().isdigit():
                break
            line_gen = int(lg)
            if ig == "+":
                is_gen = "y"
            line_src = int(ls)
            source = src
            if source[:1] == "*":
                comment_line = source
            else:
                sm = _SRC_RE.search(source)  # unanchored, like bash [[ =~ ]]
                if not sm:
                    err(f"Source line not parsed({line_no}): {source}")
                label, opcode, operands, comment = sm.groups()
        elif _CODE22_RE.match(line):
            code = "00 22"
        elif len(line) <= 60:
            sm = _SHORT_RE.match(line)
            if sm:
                a, ad, cd = sm.groups()
                if a == "^":
                    align = "l"
                elif a == "_":
                    align = "r"
                addr = chop(ad)
                code = chop(cd)
            elif _BLANK_RE.match(line):
                pass
            else:
                err(f"Code line not parsed({line_no}): {line}")
        else:
            err(f"Code line not parsed({line_no}): {line}")

        if addr != "":
            addr = str(int(addr, 8))

        out.append(
            "`".join(
                [
                    str(line_no),
                    str(line_gen),
                    str(line_src),
                    is_gen,
                    align,
                    addr,
                    code,
                    label,
                    opcode,
                    operands,
                    comment,
                    comment_line,
                    source,
                ]
            )
            + "\n"
        )
    return "".join(out)


def sym_format(lines: list[str]) -> str:
    rows: list[str] = []
    for line in lines:
        if line == "":
            continue
        for col in range(8):
            pos = col * 16
            symdef = line[pos : pos + 16]
            if len(symdef) < 16:
                symdef = symdef + " " * (16 - len(symdef))
            m = _SYM_RE.match(symdef)
            if not m:
                err(f"Unable to decode symbol in column {col}: {line}")
            symbol = chop(m.group(1))
            addr_oct = m.group(2)
            # declare -i addr=0NNNNN → decimal string of octal value
            addr = int("0" + addr_oct, 8)
            # bash: [[ -z $symbol || $symbol == [0-9]* || $addr == 00000 ]]
            # with declare -i, "$addr == 00000" is "0" == "00000" → never true
            if symbol == "" or re.match(r"^[0-9]", symbol):
                continue
            flags = "x" + chop(m.group(3))
            imp = exp = "n"
            reloc = "y"
            abs_ = "n"
            if flags == "xА":
                reloc, abs_ = "n", "y"
            elif flags == "xВ":
                exp = "y"
            elif flags == "xВА":
                reloc, abs_, exp = "n", "y", "y"
            elif flags == "xСА":
                imp, abs_, reloc = "y", "n", "n"
            elif flags == "x":
                pass
            else:
                err(f"Unknown symbol attributes in column {col}: {line}")
            rows.append(f"{symbol},{addr},{reloc},{imp},{exp},{abs_}")
    rows.sort()
    return "symbol,addr,reloc,import,export,abs\n" + "\n".join(rows) + ("\n" if rows else "")


def xref_format(lines: list[str]) -> str:
    out = ["symbol,value,defLine\n"]
    reader = LineReader(lines)
    while True:
        line = reader.next_xref()
        if line is None:
            break
        padded = line + " " * 13
        symbol = chop(padded[:6])
        if re.match(r"^[0-9]ЛИТ$", symbol):
            continue
        value = int("0" + padded[7:12], 8)
        rest = line[13:] if len(line) > 13 else ""
        row = f"{symbol},{value} {rest}"
        row = re.sub(r"\s+", ",", row)
        out.append(row + "\n")
    return "".join(out)


def main(argv: list[str]) -> None:
    if len(argv) != 2:
        err("Must specify one input file")
    path = Path(argv[1])
    if not path.is_file():
        err(f"{path} is not a conforming BEMSH listing file.")

    lines = read_blst(path)
    validate(lines, path)

    mdl_name = path.name
    if mdl_name.endswith(".blst"):
        mdl_name = mdl_name[: -len(".blst")]
    out_dir = path.parent

    (out_dir / f"{mdl_name}.lst").write_text(
        lst_format(extract_lst(lines, mdl_name)), encoding="utf-8"
    )
    (out_dir / f"{mdl_name}.sym").write_text(
        sym_format(extract_sym(lines)), encoding="utf-8"
    )
    (out_dir / f"{mdl_name}.xref").write_text(
        xref_format(extract_xref(lines)), encoding="utf-8"
    )


if __name__ == "__main__":
    main(sys.argv)
