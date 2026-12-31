#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
import re
import sys
from pathlib import Path

REQUIRED_SECTIONS = ["map", "obstacle", "scope", "refmap"]
MATH_OR_CODE = re.compile(
    r"\$\$.*?\$\$|\$[^$\n]*\$|```.*?```|`[^`\n]*`|<(script|style|code|pre)\b.*?</\1>", re.S
)
SVG_TEX = re.compile(r"\$|\\[A-Za-z]+")


def check(path: Path) -> list[str]:
    errs = []
    text = path.read_text(encoding="utf-8")
    html = path.suffix == ".html"
    prose = MATH_OR_CODE.sub("", text)

    if path.parent.name != "notes" or not re.fullmatch(r"\d{4}-?\d{2}-?\d{2}_.+_study_note\.(md|html)", path.name):
        errs.append("置き場所と名前がnotes/YYYYMMDD_<topic>_study_note.{md,html}でない（日付はYYYY-MM-DDでもよい）")
    for m in re.finditer(r"\[\d+(?:\s*[,\-–]\s*\d+)*\]", prose):
        errs.append(f"番号だけの文献参照{m.group()}がある．著者・年・短い論文名で書く")
    for m in re.finditer(r"図\d+[a-z′']", prose):
        errs.append(f"枝番の図番号{m.group()}がある．文書順の通し番号で振り直す")
    caps = [int(n) for n in re.findall(r"図(\d+)(?:\*\*|</b>|</strong>)?\s*[:：]", prose)]
    if caps != list(range(1, len(caps) + 1)):
        errs.append(f"キャプションの図番号が1からの通し番号でない（重複・欠番・順の入れ替わり）: {caps}")
    if re.search(r"\\mathbb\s*(?:\{\s*E\s*\}|E)\s*(?:\\(?:left|[bB]igg?l?)\s*)?[\[(]", text):
        errs.append("添字の無い期待値\\mathbb{E}[がある．\\mathbb{E}_{x\\sim p}[と書く")
    for svg in re.findall(r"<svg.*?</svg>", text, re.S):
        if SVG_TEX.search(svg):
            errs.append("SVGの中に生のTeXがある．SVGの文字はTeXを組まない．記号は数式用のフォントの<tspan>で組み，式は図の外に書く")
    link = r'(?:href|src)="([^"#]*)' if html else r"\]\(([^)#\s]*)"
    for target in re.findall(link, text):
        if target and ":" not in target and not (path.parent / target).exists():
            errs.append(f"相対リンク{target}が解決しない")
    if html:
        for sec in REQUIRED_SECTIONS:
            if not re.search(rf'<section\b[^>]*\bid="{sec}"', text):
                errs.append(f'<section id="{sec}">が無い（層の地図map・障害obstacle・言えること／言えないことscope・参照マップrefmapは落とさない）')
        for tag in re.findall(r'<script\b[^>]*\bsrc="https?://[^>]*>', text):
            if "integrity=" not in tag:
                errs.append(f"外部のscriptにintegrityが無い: {tag[:80]}")
        operable = r"<(input|button|select)\b"
        for fig in re.findall(r"<figure\b.*?</figure>", text, re.S):
            if re.search(operable, fig) and "初期状態" not in fig:
                errs.append("操作できる図に「初期状態」の説明が無い．操作しなくても読める結論をキャプションに書く")
        if re.search(r"<!--fig:[\w.]+-->\s*<!--/fig-->", text):
            errs.append("図の初期状態が埋め込まれていない．scripts/embed_figs.jsを流す")
        if re.search(operable + r"|<details\b", text) and "@media print" not in text:
            errs.append("畳む要素か操作部があるのに@media printが無い．印刷では開いて出し，操作部は消す")
    return errs


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: check_note.py <note>...", file=sys.stderr)
        return 2
    bad = 0
    for arg in sys.argv[1:]:
        for e in check(Path(arg)):
            print(f"NG {arg}: {e}", file=sys.stderr)
            bad = 1
    return bad


if __name__ == "__main__":
    sys.exit(main())
