"""Arma el documento del parcial (.docx) a partir de los capitulos en Markdown de docs/parcial/.

Solo biblioteca estandar (sin python-docx). Despues, tools/build_docs.ps1 abre el .docx con Word para
actualizar la tabla de contenido y las listas de tablas y figuras, y lo exporta a PDF.

Markdown que entiende (subconjunto fijo, ver docs/parcial/LEEME.md):
  # / ## / ### / ####       titulos (los numeros se escriben a mano: "## 1.2 Interesados")
  parrafos, **negrita**, *cursiva*, `codigo`, [texto](url), [PENDIENTE: ...] (resaltado)
  - lista, "  - " segundo nivel, "1. " lista numerada
  Tabla: Titulo {#tab:id}    linea justo antes de una tabla con | (formato APA 7)
  ![Titulo](../diagramas/x.png){#fig:id}   figura (titulo APA 7 encima)
  Nota. texto              nota de tabla o figura
  @tab:id / @fig:id        referencia: "Tabla 7" / "Figura 3"
  ```lenguaje ... ```      bloque de codigo
  \\newpage                salto de pagina

Uso: python -I tools/docs/build_doc.py <salida.docx>
Escribe avisos (referencias rotas, imagenes que faltan) en stderr y sale con 0.
"""

from __future__ import annotations

import os
import re
import struct
import sys
import zipfile
from dataclasses import dataclass, field
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[2]
# DOCS_SRC permite probar el conversor con otra carpeta (por defecto docs/parcial).
SRC = Path(os.environ.get("DOCS_SRC", str(ROOT / "docs" / "parcial")))

# Orden del documento (Tabla 6 de la guia): todos los .md de docs/parcial que empiezan por dos digitos,
# en orden de nombre (02_gdd.md, 02b_gdd.md, ...). portada.md y LEEME.md no entran.
def chapter_files() -> list[Path]:
    return sorted(p for p in SRC.glob("*.md") if re.match(r"^\d\d", p.name))

PAGE_W = 12240  # carta, en twips
PAGE_H = 15840
MARGIN = 1440  # 2,54 cm
TEXT_W = PAGE_W - 2 * MARGIN  # 9360 twips = 6,5 in
EMU_PER_IN = 914400
MAX_IMG_W_IN = 6.5
MAX_IMG_H_IN = 7.8

warnings: list[str] = []


def warn(msg: str) -> None:
    warnings.append(msg)


def x(text: str) -> str:
    return escape(text, {'"': "&quot;"})


# ---------------------------------------------------------------------------------------------
# Texto en linea
# ---------------------------------------------------------------------------------------------


@dataclass
class Fmt:
    b: bool = False
    i: bool = False
    code: bool = False
    hl: bool = False
    link: str = ""
    size: int = 0  # medios puntos; 0 = el del estilo


INLINE = re.compile(
    r"(?P<code>`[^`]+`)"
    r"|(?P<pend>\[(?:PENDIENTE|DESCONOCIDO)[^\]]*\])"
    r"|(?P<link>\[(?P<ltext>[^\]]+)\]\((?P<lurl>[^)\s]+)\))"
    r"|(?P<bold>\*\*(?P<btext>.+?)\*\*)"
    r"|(?P<ital>(?<![\*\w])\*(?![\s\*])(?P<itext>.+?)(?<![\s\*])\*(?![\*\w]))"
    r"|(?P<ref>@(?:tab|fig):[\w\-]+)"
)


class Doc:
    def __init__(self) -> None:
        self.body: list[str] = []
        self.rels: list[tuple[str, str, str, bool]] = []  # id, type, target, external
        self.media: list[tuple[str, bytes]] = []
        self.labels: dict[str, str] = {}
        self.n_tab = 0
        self.n_fig = 0
        self._rid = 10
        self._img = 0

    def rel(self, kind: str, target: str, external: bool = False) -> str:
        self._rid += 1
        rid = f"rId{self._rid}"
        self.rels.append((rid, kind, target, external))
        return rid

    # -- runs ---------------------------------------------------------------------------------
    def runs(self, text: str, fmt: Fmt | None = None) -> str:
        fmt = fmt or Fmt()
        out: list[str] = []
        pos = 0
        for m in INLINE.finditer(text):
            if m.start() > pos:
                out.append(self.run(text[pos : m.start()], fmt))
            if m.group("code"):
                out.append(self.run(m.group("code")[1:-1], replace(fmt, code=True)))
            elif m.group("pend"):
                out.append(self.run(m.group("pend"), replace(fmt, hl=True)))
            elif m.group("link"):
                url = m.group("lurl")
                if url.startswith("http"):
                    rid = self.rel(
                        "http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink",
                        url,
                        external=True,
                    )
                    inner = self.runs(m.group("ltext"), replace(fmt, link=rid))
                    out.append(f'<w:hyperlink r:id="{rid}" w:history="1">{inner}</w:hyperlink>')
                else:
                    out.append(self.runs(m.group("ltext"), fmt))
            elif m.group("bold"):
                out.append(self.runs(m.group("btext"), replace(fmt, b=True)))
            elif m.group("ital"):
                out.append(self.runs(m.group("itext"), replace(fmt, i=True)))
            elif m.group("ref"):
                key = m.group("ref")[1:]
                label = self.labels.get(key)
                if label is None:
                    warn(f"referencia sin destino: @{key}")
                    label = f"[REF ROTA: {key}]"
                    out.append(self.run(label, replace(fmt, hl=True)))
                else:
                    out.append(self.run(label, fmt))
            pos = m.end()
        if pos < len(text):
            out.append(self.run(text[pos:], fmt))
        return "".join(out)

    @staticmethod
    def run(text: str, fmt: Fmt) -> str:
        if not text:
            return ""
        props: list[str] = []
        if fmt.link:
            props.append('<w:rStyle w:val="Hyperlink"/>')
        if fmt.code:
            props.append('<w:rFonts w:ascii="Consolas" w:hAnsi="Consolas" w:cs="Consolas"/>')
            props.append('<w:sz w:val="19"/>')
        if fmt.b:
            props.append("<w:b/>")
        if fmt.i:
            props.append("<w:i/>")
        if fmt.size and not fmt.code:
            props.append(f'<w:sz w:val="{fmt.size}"/><w:szCs w:val="{fmt.size}"/>')
        if fmt.hl:
            props.append('<w:highlight w:val="yellow"/>')
        rpr = f"<w:rPr>{''.join(props)}</w:rPr>" if props else ""
        parts = text.split("\n")
        chunks = []
        for k, part in enumerate(parts):
            if k:
                chunks.append("<w:br/>")
            chunks.append(f'<w:t xml:space="preserve">{x(part)}</w:t>')
        return f"<w:r>{rpr}{''.join(chunks)}</w:r>"

    # -- parrafos -----------------------------------------------------------------------------
    def para(self, inner: str, style: str = "", ppr_extra: str = "") -> None:
        ppr = ""
        if style or ppr_extra:
            st = f'<w:pStyle w:val="{style}"/>' if style else ""
            ppr = f"<w:pPr>{st}{ppr_extra}</w:pPr>"
        self.body.append(f"<w:p>{ppr}{inner}</w:p>")

    def page_break(self) -> None:
        self.body.append('<w:p><w:r><w:br w:type="page"/></w:r></w:p>')

    def field(self, instr: str, placeholder: str = "") -> str:
        res = ""
        if placeholder:
            res = (
                '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
                f'<w:r><w:t xml:space="preserve">{x(placeholder)}</w:t></w:r>'
            )
        return (
            '<w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r>'
            f'<w:r><w:instrText xml:space="preserve"> {x(instr)} </w:instrText></w:r>'
            f'{res}<w:r><w:fldChar w:fldCharType="end"/></w:r>'
        )

    # -- imagen -------------------------------------------------------------------------------
    def image(self, path: Path, title: str) -> str:
        data = path.read_bytes()
        if data[:8] != b"\x89PNG\r\n\x1a\n":
            warn(f"no es PNG: {path}")
            return self.run(f"[IMAGEN NO VALIDA: {path.name}]", Fmt(hl=True))
        w_px, h_px = struct.unpack(">II", data[16:24])
        w_in, h_in = w_px / 96.0, h_px / 96.0
        scale = min(1.0, MAX_IMG_W_IN / w_in, MAX_IMG_H_IN / h_in)
        cx, cy = int(w_in * scale * EMU_PER_IN), int(h_in * scale * EMU_PER_IN)
        self._img += 1
        name = f"image{self._img}.png"
        self.media.append((name, data))
        rid = self.rel(
            "http://schemas.openxmlformats.org/officeDocument/2006/relationships/image",
            f"media/{name}",
        )
        n = self._img
        return (
            "<w:r><w:drawing>"
            f'<wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="{cx}" cy="{cy}"/>'
            f'<wp:docPr id="{n}" name="Imagen {n}" descr="{x(title)}"/>'
            '<wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1"/></wp:cNvGraphicFramePr>'
            '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            f'<pic:pic><pic:nvPicPr><pic:cNvPr id="{n}" name="{name}"/><pic:cNvPicPr/></pic:nvPicPr>'
            f'<pic:blipFill><a:blip r:embed="{rid}"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
            f'<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm>'
            '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
            "</a:graphicData></a:graphic></wp:inline></w:drawing></w:r>"
        )


def replace(fmt: Fmt, **kw: object) -> Fmt:
    d = dict(fmt.__dict__)
    d.update(kw)
    return Fmt(**d)  # type: ignore[arg-type]


# ---------------------------------------------------------------------------------------------
# Bloques
# ---------------------------------------------------------------------------------------------

RE_HEAD = re.compile(r"^(#{1,4})\s+(.*?)\s*$")
RE_TABCAP = re.compile(r"^Tabla:\s*(.*?)\s*\{#(tab:[\w\-]+)\}\s*$")
RE_FIG = re.compile(r"^!\[(.*?)\]\((.*?)\)\s*\{#(fig:[\w\-]+)\}\s*$")
RE_BULLET = re.compile(r"^(\s*)[-*]\s+(.*)$")
RE_NUM = re.compile(r"^(\s*)(\d+)[.)]\s+(.*)$")


def split_row(line: str) -> list[str]:
    s = line.strip()
    if s.startswith("|"):
        s = s[1:]
    if s.endswith("|") and not s.endswith("\\|"):
        s = s[:-1]
    cells, cur, in_code, k = [], [], False, 0
    while k < len(s):
        ch = s[k]
        if ch == "\\" and k + 1 < len(s) and s[k + 1] == "|":
            cur.append("|")
            k += 2
            continue
        if ch == "`":
            in_code = not in_code
        if ch == "|" and not in_code:
            cells.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
        k += 1
    cells.append("".join(cur).strip())
    return cells


def is_sep(line: str) -> bool:
    cells = split_row(line)
    return bool(cells) and all(re.fullmatch(r":?-{2,}:?", c.replace(" ", "")) for c in cells)


def prescan(texts: list[str], doc: Doc) -> None:
    """Numera tablas y figuras en orden para resolver @tab:/@fig: antes de escribir."""
    nt = nf = 0
    for text in texts:
        in_code = False
        for line in text.splitlines():
            if line.strip().startswith("```"):
                in_code = not in_code
                continue
            if in_code:
                continue
            m = RE_TABCAP.match(line.strip())
            if m:
                nt += 1
                if m.group(2) in doc.labels:
                    warn(f"etiqueta repetida: {m.group(2)}")
                doc.labels[m.group(2)] = f"Tabla {nt}"
            m = RE_FIG.match(line.strip())
            if m:
                nf += 1
                if m.group(3) in doc.labels:
                    warn(f"etiqueta repetida: {m.group(3)}")
                doc.labels[m.group(3)] = f"Figura {nf}"


def emit_table(doc: Doc, rows: list[list[str]]) -> None:
    ncols = max(len(r) for r in rows)
    for r in rows:
        while len(r) < ncols:
            r.append("")
    small = ncols >= 6
    size = 16 if small else 18  # medios puntos: 8 o 9 pt
    weights = []
    for c in range(ncols):
        longest = max(max((len(w) for w in r[c].split()), default=1) for r in rows)
        total = max(len(r[c]) for r in rows)
        weights.append(max(6, min(total, 60) * 0.6 + min(longest, 25) * 0.8))
    tot = sum(weights)
    widths = [int(TEXT_W * w / tot) for w in weights]
    # Minimo por columna: que quepa su palabra mas larga (hasta 8 letras), para que un ID corto como "D-07" no se
    # parta letra a letra en una tabla ancha. Lo que falta se quita de las columnas que sobran.
    char_tw = 85 if small else 95
    mins = []
    for c in range(ncols):
        longest = max(max((len(w) for w in r[c].split()), default=1) for r in rows)
        mins.append(min(longest, 8) * char_tw + 160)
    short = sum(max(0, mins[c] - widths[c]) for c in range(ncols))
    if short > 0:
        spare = sum(max(0, widths[c] - mins[c]) for c in range(ncols))
        if spare > short:
            widths = [
                mins[c] if widths[c] < mins[c] else widths[c] - int(short * (widths[c] - mins[c]) / spare)
                for c in range(ncols)
            ]
    grid = "".join(f'<w:gridCol w:w="{w}"/>' for w in widths)
    out = [
        "<w:tbl><w:tblPr>"
        '<w:tblStyle w:val="TablaAPA"/>'
        f'<w:tblW w:w="{TEXT_W}" w:type="dxa"/><w:tblLayout w:type="fixed"/>'
        '<w:tblLook w:val="04A0" w:firstRow="1" w:lastRow="0" w:firstColumn="0" w:lastColumn="0" '
        'w:noHBand="1" w:noVBand="1"/>'
        f"</w:tblPr><w:tblGrid>{grid}</w:tblGrid>"
    ]
    for ri, row in enumerate(rows):
        trpr = "<w:trPr><w:tblHeader/><w:cantSplit/></w:trPr>" if ri == 0 else "<w:trPr><w:cantSplit/></w:trPr>"
        cells = []
        for ci, cell in enumerate(row):
            shade = '<w:shd w:val="clear" w:color="auto" w:fill="E7E6E6"/>' if ri == 0 else ""
            mbg = re.match(r"^\{bg:([0-9A-Fa-f]{6})\}\s*", cell)
            if mbg:
                shade = f'<w:shd w:val="clear" w:color="auto" w:fill="{mbg.group(1).upper()}"/>'
                cell = cell[mbg.end():]
            fmt = Fmt(b=(ri == 0), size=size)
            paras = []
            for piece in cell.split("<br>"):
                paras.append(f'<w:p><w:pPr><w:pStyle w:val="TextoTabla"/></w:pPr>{doc.runs(piece, fmt)}</w:p>')
            cells.append(
                f'<w:tc><w:tcPr><w:tcW w:w="{widths[ci]}" w:type="dxa"/>{shade}</w:tcPr>{"".join(paras)}</w:tc>'
            )
        out.append(f"<w:tr>{trpr}{''.join(cells)}</w:tr>")
    out.append("</w:tbl>")
    doc.body.append("".join(out))
    # Parrafo vacio pequeno detras para separar tablas seguidas.
    doc.para("", "Espacio")


def emit_caption(doc: Doc, kind: str, number: str, title: str, tc_flag: str) -> None:
    entry = f"{number}. {strip_md(title)}"
    tc = doc.field(f'TC "{entry}" \\f {tc_flag} \\l 1')
    doc.para(doc.run(number, Fmt(b=True)) + tc, "RotuloNumero")
    doc.para(doc.runs(title, Fmt(i=True)), "RotuloTitulo")


def strip_md(text: str) -> str:
    t = re.sub(r"`([^`]+)`", r"\1", text)
    t = re.sub(r"\*\*(.+?)\*\*", r"\1", t)
    t = re.sub(r"(?<![\*\w])\*(.+?)\*(?![\*\w])", r"\1", t)
    t = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", t)
    return t.replace('"', "'")


def convert(doc: Doc, text: str, src: Path) -> None:
    lines = text.splitlines()
    k = 0
    para_buf: list[str] = []

    def flush() -> None:
        if para_buf:
            joined = " ".join(s.strip() for s in para_buf)
            if joined.startswith("Nota.") or joined.startswith("*Nota.*"):
                rest = joined.split(".", 1)[1] if joined.startswith("Nota.") else joined[7:]
                doc.para(doc.run("Nota.", Fmt(i=True)) + doc.runs(rest), "NotaAPA")
            else:
                doc.para(doc.runs(joined))
            para_buf.clear()

    while k < len(lines):
        line = lines[k]
        s = line.strip()
        if s.startswith("<!--"):
            while k < len(lines) and "-->" not in lines[k]:
                k += 1
            k += 1
            continue
        if not s:
            flush()
            k += 1
            continue
        if s == "\\newpage":
            flush()
            doc.page_break()
            k += 1
            continue
        if s.startswith("```"):
            flush()
            k += 1
            code: list[str] = []
            while k < len(lines) and not lines[k].strip().startswith("```"):
                code.append(lines[k].replace("\t", "    "))
                k += 1
            k += 1
            for cl in code or [""]:
                doc.para(doc.run(cl or " ", Fmt()), "Codigo")
            continue
        m = RE_HEAD.match(line)
        if m:
            flush()
            level = len(m.group(1))
            doc.para(doc.runs(m.group(2)), f"Heading{level}")
            k += 1
            continue
        m = RE_TABCAP.match(s)
        if m:
            flush()
            title, key = m.group(1), m.group(2)
            emit_caption(doc, "Tabla", doc.labels[key], title, "t")
            k += 1
            while k < len(lines) and not lines[k].strip():
                k += 1
            rows: list[list[str]] = []
            while k < len(lines) and lines[k].strip().startswith("|"):
                if not is_sep(lines[k]):
                    rows.append(split_row(lines[k]))
                k += 1
            if rows:
                emit_table(doc, rows)
            else:
                warn(f"{src.name}: rotulo de tabla sin tabla: {key}")
            continue
        if s.startswith("|") and k + 1 < len(lines) and is_sep(lines[k + 1]):
            flush()
            warn(f"{src.name}: tabla sin rotulo 'Tabla: ... {{#tab:id}}' (linea {k + 1})")
            rows = []
            while k < len(lines) and lines[k].strip().startswith("|"):
                if not is_sep(lines[k]):
                    rows.append(split_row(lines[k]))
                k += 1
            emit_table(doc, rows)
            continue
        m = RE_FIG.match(s)
        if m:
            flush()
            title, rel, key = m.groups()
            emit_caption(doc, "Figura", doc.labels[key], title, "f")
            path = (src.parent / rel).resolve()
            if path.exists():
                doc.para(doc.image(path, strip_md(title)), "Figura")
            else:
                warn(f"{src.name}: falta la imagen {rel}")
                doc.para(doc.run(f"[FALTA LA IMAGEN: {rel}]", Fmt(hl=True)), "Figura")
            k += 1
            continue
        mb = RE_BULLET.match(line)
        mn = RE_NUM.match(line)
        if mb or mn:
            flush()
            while k < len(lines):
                mb = RE_BULLET.match(lines[k])
                mn = RE_NUM.match(lines[k])
                if not (mb or mn):
                    if lines[k].startswith("  ") and lines[k].strip():
                        # Continuacion del elemento anterior.
                        doc.body[-1] = doc.body[-1].replace("</w:p>", doc.runs(" " + lines[k].strip()) + "</w:p>")
                        k += 1
                        continue
                    break
                indent = len((mb or mn).group(1))  # type: ignore[union-attr]
                level = 2 if indent >= 2 else 1
                if mb:
                    marker, content = ("•" if level == 1 else "–"), mb.group(2)
                else:
                    marker, content = mn.group(2) + ".", mn.group(3)  # type: ignore[union-attr]
                doc.para(
                    doc.run(marker + "\t", Fmt()) + doc.runs(content),
                    "Lista1" if level == 1 else "Lista2",
                )
                k += 1
            continue
        para_buf.append(line)
        k += 1
    flush()


# ---------------------------------------------------------------------------------------------
# Portada y preliminares
# ---------------------------------------------------------------------------------------------


def read_cover() -> dict[str, list[str]]:
    data: dict[str, list[str]] = {}
    path = SRC / "portada.md"
    if not path.exists():
        warn("falta docs/parcial/portada.md")
        return data
    for line in path.read_text(encoding="utf-8").splitlines():
        if ":" in line and not line.lstrip().startswith("#"):
            key, val = line.split(":", 1)
            data.setdefault(key.strip().lower(), []).append(val.strip())
    return data


def emit_cover(doc: Doc) -> None:
    c = read_cover()

    def one(key: str, default: str = "") -> str:
        return (c.get(key) or [default])[0]

    doc.para(doc.runs(one("institucion")), "PortadaCentro")
    doc.para(doc.runs(one("programa")), "PortadaCentro")
    doc.para(doc.runs(one("asignatura")), "PortadaCentro")
    doc.para("", "PortadaEspacio")
    doc.para(doc.runs(one("titulo", "Super Stick Brawl")), "Title")
    doc.para(doc.runs(one("subtitulo")), "Subtitle")
    doc.para("", "PortadaEspacio")
    doc.para(doc.runs(one("grupo")), "PortadaCentro")
    for member in c.get("integrante", []):
        doc.para(doc.runs(member), "PortadaCentro")
    doc.para("", "PortadaEspacio")
    doc.para(doc.runs("Docente: " + one("docente")), "PortadaCentro")
    doc.para(doc.runs(one("fecha")), "PortadaCentro")
    if one("version"):
        doc.para(doc.runs("Versión del documento: " + one("version")), "PortadaCentro")
    doc.para("", "PortadaEspacio")
    for key, label in (
        ("repositorio", "Repositorio"),
        ("release", one("release_etiqueta", "Release v1.0.0")),
        ("descarga", "Descarga del juego (itch.io)"),
        ("video", "Video demo"),
        ("tablero", "Tablero"),
    ):
        if key == "tablero" and not one(key):
            continue
        doc.para(doc.run(label + ": ", Fmt(b=True)) + doc.runs(one(key, "[PENDIENTE]")), "PortadaCentro")
    # Fin de la seccion de portada: sin encabezado ni numero.
    doc.body.append(
        '<w:p><w:pPr><w:sectPr>'
        f'<w:pgSz w:w="{PAGE_W}" w:h="{PAGE_H}"/>'
        f'<w:pgMar w:top="{MARGIN}" w:right="{MARGIN}" w:bottom="{MARGIN}" w:left="{MARGIN}" '
        'w:header="708" w:footer="708" w:gutter="0"/>'
        '<w:vAlign w:val="center"/>'
        "</w:sectPr></w:pPr></w:p>"
    )


def emit_indexes(doc: Doc) -> None:
    doc.para(doc.run("Tabla de contenido", Fmt()), "TituloIndice")
    doc.para(doc.field('TOC \\o "1-3" \\h \\z \\u', "Actualizar con Word (tools/build_docs.ps1)."))
    doc.page_break()
    doc.para(doc.run("Lista de tablas", Fmt()), "TituloIndice")
    doc.para(doc.field("TOC \\f t \\h \\z", "Actualizar con Word."))
    doc.page_break()
    doc.para(doc.run("Lista de figuras", Fmt()), "TituloIndice")
    doc.para(doc.field("TOC \\f f \\h \\z", "Actualizar con Word."))


# ---------------------------------------------------------------------------------------------
# Paquete OOXML
# ---------------------------------------------------------------------------------------------

NS = (
    'xmlns:wpc="http://schemas.microsoft.com/office/word/2010/wordprocessingCanvas" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
    'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"'
)


def styles_xml() -> str:
    def pstyle(sid: str, name: str, ppr: str = "", rpr: str = "", based: str = "Normal", nxt: str = "Normal") -> str:
        b = f'<w:basedOn w:val="{based}"/>' if based else ""
        return (
            f'<w:style w:type="paragraph" w:styleId="{sid}"><w:name w:val="{name}"/>{b}'
            f'<w:next w:val="{nxt}"/><w:qFormat/><w:pPr>{ppr}</w:pPr><w:rPr>{rpr}</w:rPr></w:style>'
        )

    font = '<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/>'
    heading_color = '<w:color w:val="1F3864"/>'
    styles = [
        '<w:docDefaults><w:rPrDefault><w:rPr>'
        f'{font}<w:sz w:val="22"/><w:szCs w:val="22"/><w:lang w:val="es-CO" w:eastAsia="es-CO" w:bidi="ar-SA"/>'
        '</w:rPr></w:rPrDefault><w:pPrDefault><w:pPr>'
        '<w:spacing w:after="120" w:line="276" w:lineRule="auto"/>'
        "</w:pPr></w:pPrDefault></w:docDefaults>",
        '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/>'
        '<w:pPr><w:jc w:val="both"/></w:pPr></w:style>',
        pstyle(
            "Heading1",
            "heading 1",
            '<w:keepNext/><w:keepLines/><w:pageBreakBefore/><w:spacing w:before="240" w:after="240"/>'
            '<w:jc w:val="left"/><w:outlineLvl w:val="0"/>',
            f"<w:b/>{heading_color}<w:sz w:val='32'/><w:szCs w:val='32'/>".replace("'", '"'),
        ),
        pstyle(
            "Heading2",
            "heading 2",
            '<w:keepNext/><w:keepLines/><w:spacing w:before="280" w:after="120"/><w:jc w:val="left"/>'
            '<w:outlineLvl w:val="1"/>',
            f'<w:b/>{heading_color}<w:sz w:val="26"/><w:szCs w:val="26"/>',
        ),
        pstyle(
            "Heading3",
            "heading 3",
            '<w:keepNext/><w:keepLines/><w:spacing w:before="200" w:after="80"/><w:jc w:val="left"/>'
            '<w:outlineLvl w:val="2"/>',
            f'<w:b/><w:i/>{heading_color}<w:sz w:val="23"/><w:szCs w:val="23"/>',
        ),
        pstyle(
            "Heading4",
            "heading 4",
            '<w:keepNext/><w:spacing w:before="160" w:after="60"/><w:jc w:val="left"/><w:outlineLvl w:val="3"/>',
            "<w:b/>",
        ),
        pstyle("Title", "Title", '<w:jc w:val="center"/><w:spacing w:before="240" w:after="120"/>',
               f'<w:b/>{heading_color}<w:sz w:val="56"/><w:szCs w:val="56"/>'),
        pstyle("Subtitle", "Subtitle", '<w:jc w:val="center"/><w:spacing w:after="240"/>',
               '<w:i/><w:sz w:val="28"/><w:szCs w:val="28"/>'),
        pstyle("PortadaCentro", "Portada centro", '<w:jc w:val="center"/><w:spacing w:after="60"/>'),
        pstyle("PortadaEspacio", "Portada espacio", '<w:spacing w:after="480"/>'),
        pstyle("TituloIndice", "Titulo de indice", '<w:keepNext/><w:jc w:val="center"/><w:spacing w:after="240"/>',
               f'<w:b/>{heading_color}<w:sz w:val="32"/><w:szCs w:val="32"/>'),
        pstyle("RotuloNumero", "Rotulo numero", '<w:keepNext/><w:jc w:val="left"/><w:spacing w:before="200" w:after="0"/>'),
        pstyle("RotuloTitulo", "Rotulo titulo", '<w:keepNext/><w:jc w:val="left"/><w:spacing w:after="80"/>'),
        pstyle("NotaAPA", "Nota APA", '<w:jc w:val="left"/><w:spacing w:before="40" w:after="200"/>',
               '<w:sz w:val="19"/><w:szCs w:val="19"/>'),
        pstyle("Figura", "Figura", '<w:jc w:val="center"/><w:spacing w:after="120"/>'),
        pstyle("TextoTabla", "Texto de tabla", '<w:jc w:val="left"/><w:spacing w:before="20" w:after="20" w:line="240" w:lineRule="auto"/>'),
        pstyle("Espacio", "Espacio", '<w:spacing w:after="0" w:line="120" w:lineRule="exact"/>'),
        pstyle("Codigo", "Codigo",
               '<w:spacing w:after="0" w:line="240" w:lineRule="auto"/><w:jc w:val="left"/>'
               '<w:shd w:val="clear" w:color="auto" w:fill="F2F2F2"/><w:ind w:left="284"/>',
               '<w:rFonts w:ascii="Consolas" w:hAnsi="Consolas" w:cs="Consolas"/><w:sz w:val="18"/><w:szCs w:val="18"/>'),
        pstyle("Lista1", "Lista 1", '<w:tabs><w:tab w:val="left" w:pos="567"/></w:tabs><w:ind w:left="567" w:hanging="283"/><w:spacing w:after="60"/>'),
        pstyle("Lista2", "Lista 2", '<w:tabs><w:tab w:val="left" w:pos="1134"/></w:tabs><w:ind w:left="1134" w:hanging="283"/><w:spacing w:after="40"/>'),
        pstyle("TOC1", "toc 1", '<w:spacing w:before="60" w:after="20"/><w:jc w:val="left"/>', "<w:b/>"),
        pstyle("TOC2", "toc 2", '<w:ind w:left="284"/><w:spacing w:after="0"/><w:jc w:val="left"/>'),
        pstyle("TOC3", "toc 3", '<w:ind w:left="567"/><w:spacing w:after="0"/><w:jc w:val="left"/>'),
        pstyle("TableofFigures", "table of figures", '<w:spacing w:after="20"/><w:jc w:val="left"/>'),
        '<w:style w:type="paragraph" w:styleId="Header"><w:name w:val="header"/><w:basedOn w:val="Normal"/>'
        '<w:pPr><w:jc w:val="right"/><w:spacing w:after="0"/></w:pPr></w:style>',
        '<w:style w:type="character" w:styleId="Hyperlink"><w:name w:val="Hyperlink"/>'
        '<w:rPr><w:color w:val="0563C1"/><w:u w:val="single"/></w:rPr></w:style>',
        '<w:style w:type="table" w:default="1" w:styleId="TableNormal"><w:name w:val="Normal Table"/>'
        '<w:tblPr><w:tblInd w:w="0" w:type="dxa"/><w:tblCellMar><w:top w:w="0" w:type="dxa"/>'
        '<w:left w:w="108" w:type="dxa"/><w:bottom w:w="0" w:type="dxa"/><w:right w:w="108" w:type="dxa"/>'
        "</w:tblCellMar></w:tblPr></w:style>",
        '<w:style w:type="table" w:styleId="TablaAPA"><w:name w:val="Tabla APA"/><w:basedOn w:val="TableNormal"/>'
        '<w:tblPr><w:tblBorders><w:top w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        '<w:bottom w:val="single" w:sz="8" w:space="0" w:color="000000"/>'
        '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/>'
        '<w:insideV w:val="single" w:sz="4" w:space="0" w:color="BFBFBF"/></w:tblBorders>'
        '<w:tblCellMar><w:left w:w="70" w:type="dxa"/><w:right w:w="70" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style>',
    ]
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">{"".join(styles)}</w:styles>'
    )


def build(out: Path) -> None:
    doc = Doc()
    texts: list[tuple[Path, str]] = []
    for path in chapter_files():
        texts.append((path, path.read_text(encoding="utf-8")))
    names = [p.name[:2] for p, _ in texts]
    for want in ("00", "01", "02", "03", "04", "05", "06", "07", "08", "09"):
        if want not in names:
            warn(f"falta el capitulo {want}_*.md")
    # Control de cambios del documento (guia del parcial final, 7.3): va despues de la portada y antes
    # de la tabla de contenido, asi que no entra en el orden de los capitulos.
    changes_path = SRC / "control_cambios.md"
    changes = changes_path.read_text(encoding="utf-8") if changes_path.exists() else ""
    prescan(([changes] if changes else []) + [t for _, t in texts], doc)
    doc.n_tab = sum(1 for v in doc.labels.values() if v.startswith("Tabla"))
    doc.n_fig = sum(1 for v in doc.labels.values() if v.startswith("Figura"))

    emit_cover(doc)
    if changes:
        convert(doc, changes, changes_path)
        # Seccion propia, sin encabezado: la numeracion empieza en la tabla de contenido (guia, Tabla 6).
        doc.body.append(
            '<w:p><w:pPr><w:sectPr>'
            f'<w:pgSz w:w="{PAGE_W}" w:h="{PAGE_H}"/>'
            f'<w:pgMar w:top="{MARGIN}" w:right="{MARGIN}" w:bottom="{MARGIN}" w:left="{MARGIN}" '
            'w:header="708" w:footer="708" w:gutter="0"/>'
            "</w:sectPr></w:pPr></w:p>"
        )
    emit_indexes(doc)
    for path, text in texts:
        convert(doc, text, path)

    header_rid = doc.rel("http://schemas.openxmlformats.org/officeDocument/2006/relationships/header", "header1.xml")
    sect = (
        f'<w:sectPr><w:headerReference w:type="default" r:id="{header_rid}"/>'
        f'<w:pgSz w:w="{PAGE_W}" w:h="{PAGE_H}"/>'
        f'<w:pgMar w:top="{MARGIN}" w:right="{MARGIN}" w:bottom="{MARGIN}" w:left="{MARGIN}" '
        'w:header="708" w:footer="708" w:gutter="0"/><w:pgNumType w:start="1"/></w:sectPr>'
    )
    document = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<w:document {NS}><w:body>{"".join(doc.body)}{sect}</w:body></w:document>'
    )
    header = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<w:hdr {NS}><w:p><w:pPr><w:pStyle w:val="Header"/></w:pPr>{doc.field("PAGE", "1")}</w:p></w:hdr>'
    )
    rels = ['<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>',
            '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/settings" Target="settings.xml"/>']
    for rid, kind, target, external in doc.rels:
        mode = ' TargetMode="External"' if external else ""
        rels.append(f'<Relationship Id="{rid}" Type="{kind}" Target="{x(target)}"{mode}/>')
    doc_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">{"".join(rels)}</Relationships>'
    )
    settings = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:settings xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
        '<w:defaultTabStop w:val="708"/><w:hyphenationZone w:val="425"/>'
        '<w:characterSpacingControl w:val="doNotCompress"/><w:compat>'
        '<w:compatSetting w:name="compatibilityMode" w:uri="http://schemas.microsoft.com/office/word" w:val="15"/>'
        "</w:compat></w:settings>"
    )
    content_types = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Default Extension="png" ContentType="image/png"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '<Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/>'
        '<Override PartName="/word/header1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"/>'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        "</Types>"
    )
    root_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        "</Relationships>"
    )
    core = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        "<dc:title>Super Stick Brawl: documentación de ingeniería y build</dc:title>"
        "<dc:language>es-CO</dc:language></cp:coreProperties>"
    )
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("[Content_Types].xml", content_types)
        z.writestr("_rels/.rels", root_rels)
        z.writestr("docProps/core.xml", core)
        z.writestr("word/document.xml", document)
        z.writestr("word/styles.xml", styles_xml())
        z.writestr("word/settings.xml", settings)
        z.writestr("word/header1.xml", header)
        z.writestr("word/_rels/document.xml.rels", doc_rels)
        for name, data in doc.media:
            z.writestr(f"word/media/{name}", data)
    print(f"docx: {out} | tablas {doc.n_tab} | figuras {doc.n_fig} | avisos {len(warnings)}")


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / ".out" / "docs" / "parcial.docx"
    build(target)
    for w in warnings:
        print("AVISO: " + w, file=sys.stderr)
