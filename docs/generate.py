"""Export Godot XML and render the project's offline HTML reference."""

import argparse
from html import escape
from pathlib import Path
import re
import shutil
from string import Template
import subprocess
from tempfile import TemporaryDirectory
from urllib.parse import quote
import xml.etree.ElementTree as ET


DOCS = Path(__file__).resolve().parent
PROJECT = DOCS.parent / "2d-platformer"
SECTIONS = {"scn": "Игровые скрипты", "test": "Тесты"}


def markup(text):
    """Render the subset of Godot's BBCode used in this project."""
    text = escape(" ".join(text.split()))
    text = re.sub(r"\[(code|kbd)\](.*?)\[/\1\]", r"<\1>\2</\1>", text)
    text = re.sub(r"\[(?:param|member|method|signal) ([^\]]+)\]", r"<code>\1</code>", text)
    return re.sub(r"\[([A-Z]\w*)\]", r"<code>\1</code>", text)


def parameters(element):
    values = []
    for parameter in element.findall("param"):
        label = f"{parameter.get('name')}: {parameter.get('type') or 'Variant'}"
        if "default" in parameter.attrib:
            label += f" = {parameter.get('default')}"
        values.append(label)
    return ", ".join(values)


def entry(signature, description, css_class=""):
    return (
        f'<div class="entry {css_class}"><dt><code>{escape(signature)}</code></dt>'
        f'<dd>{markup(description)}</dd></div>'
    )


def subsection(title, entries):
    return f"<h4>{title}</h4><dl>{''.join(entries)}</dl>" if entries else ""


def class_section(document, xml_path, anchor):
    heading = escape(document.get("name", "").replace('"', ""))
    parent = escape(document.get("inherits", ""))
    methods = []
    for method in document.findall("./methods/method"):
        return_type = method.find("return").get("type")
        signature = f"{method.get('name')}({parameters(method)}) → {return_type}"
        methods.append(entry(signature, method.findtext("description", ""), "method"))

    signals = [
        entry(f"{signal.get('name')}({parameters(signal)})", signal.findtext("description", ""))
        for signal in document.findall("./signals/signal")
    ]
    members = [
        entry(f"{member.get('name')}: {member.get('type')}", member.text or "")
        for member in document.findall("./members/member")
        if (member.text or "").strip()
    ]
    descriptions = [
        f'<p class="description">{markup(document.findtext(field, ""))}</p>'
        for field in ("brief_description", "description")
        if document.findtext(field, "").strip()
    ]
    article = (
        f'<article class="script" id="{anchor}">'
        f'<header class="script-header"><div><h3>{heading}</h3>'
        f'<p>Наследует <code>{parent}</code></p></div>'
        f'<a class="xml-link" href="{quote(xml_path.as_posix())}">XML <span aria-hidden="true">↗</span></a>'
        f'</header>{"".join(descriptions)}'
        f'{subsection("Функции", methods)}{subsection("Сигналы", signals)}'
        f'{subsection("Свойства", members)}</article>'
    )
    return f'<li><a href="#{anchor}">{heading}</a></li>', article, len(methods)


def export_documents(godot, build_dir):
    command = [godot, "--headless", "--path", str(PROJECT)]
    if not (PROJECT / ".godot" / "uid_cache.bin").exists():
        subprocess.run([*command, "--import"], check=True)

    for group in SECTIONS:
        target = build_dir / group
        target.mkdir()
        subprocess.run(
            [*command, "--doctool", str(target), "--no-docbase", "--gdscript-docs", f"res://{group}"],
            check=True,
        )
        xml_files = sorted(target.rglob("*.xml"))
        if not xml_files:
            raise RuntimeError(f"Godot не экспортировал XML для res://{group}")
        yield group, xml_files


def generate(godot):
    template = Template((DOCS / "template.html").read_text(encoding="utf-8"))
    with TemporaryDirectory(prefix="platformer-docs-") as directory:
        navigation = []
        content = []
        files = {}
        function_count = 0
        for group, xml_files in export_documents(godot, Path(directory)):
            links = []
            articles = []
            for index, xml in enumerate(xml_files, start=1):
                relative_path = Path("xml", group, xml.name)
                document = ET.parse(xml).getroot()
                link, article, count = class_section(document, relative_path, f"{group}-{index}")
                links.append(link)
                articles.append(article)
                files[relative_path] = xml
                function_count += count
            title = SECTIONS[group]
            navigation.append(f"<h2>{title}</h2><ul>{''.join(links)}</ul>")
            content.append(f'<section class="group"><h2>{title}</h2>{"".join(articles)}</section>')

        page = template.substitute(
            navigation="".join(navigation),
            content="".join(content),
            document_count=len(files),
            function_count=function_count,
        )
        for target, source in files.items():
            path = DOCS / target
            path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, path)
        for group in SECTIONS:
            for xml in (DOCS / "xml" / group).glob("*.xml"):
                if xml.relative_to(DOCS) not in files:
                    xml.unlink()
        (DOCS / "index.html").write_text(page, encoding="utf-8", newline="\n")
        print(f"Generated {len(files)} XML files and {function_count} functions. {DOCS / 'index.html'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Путь к исполняемому файлу Godot 4.")
    options = parser.parse_args()
    generate(options.godot)
