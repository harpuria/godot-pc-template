"""저장소 Markdown의 상대 링크와 heading anchor, 엔진·템플릿 버전 표기가 일치하는지 검사한다. 표준 라이브러리만 사용한다."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIP = {".git", ".godot", "build", "dist", "addons"}


def slug(heading: str) -> str:
    """GitHub heading anchor 규칙의 근사치: 소문자, 기호 제거, 공백→하이픈."""
    text = re.sub(r"[`*_]", "", heading.strip().lower())
    text = re.sub(r"[^\w\- ]", "", text, flags=re.UNICODE)
    return text.replace(" ", "-")


def anchors(path: pathlib.Path) -> set:
    content = path.read_text(encoding="utf-8")
    content = re.sub(r"```.*?```", "", content, flags=re.S)
    return {slug(match) for match in re.findall(r"^#+\s+(.*)$", content, re.M)}


def read_value(relative: str, pattern: str):
    """파일에서 pattern의 첫 그룹을 찾는다. 파일이나 값이 없으면 None."""
    path = ROOT / relative
    if not path.exists():
        return None
    match = re.search(pattern, path.read_text(encoding="utf-8"), re.M)
    return match.group(1) if match else None


def version_errors() -> list:
    """엔진·템플릿 버전 표기가 GameConfig와 같은지 확인한다. 파생 게임이 README를 바꿔 표기가 없으면 건너뛴다."""
    engine = read_value("autoload/game_config.gd", r'^const ENGINE_VERSION := "([^"]+)"')
    template = read_value("autoload/game_config.gd", r'^const TEMPLATE_VERSION := "([^"]+)"')
    if engine is None or template is None:
        return ["autoload/game_config.gd: ENGINE_VERSION or TEMPLATE_VERSION not found"]
    found = {
        ".godot-version": (read_value(".godot-version", r"^(\S+)"), engine),
        "project.godot config/features": (read_value("project.godot", r'^config/features=PackedStringArray\("([^"]+)"'), ".".join(engine.split(".")[:2])),
    }
    readme = {
        "README.md Godot": (read_value("README.md", r"^Godot: (\S+)"), engine),
        "README.md Template Version": (read_value("README.md", r"^Template Version: (\S+)"), template),
    }
    found.update({where: pair for where, pair in readme.items() if pair[0] is not None})
    return [f"{where}: {value} (expected {want} from GameConfig)" for where, (value, want) in found.items() if value != want]


def main() -> int:
    files = [p for p in ROOT.rglob("*.md") if not SKIP.intersection(p.relative_to(ROOT).parts)]
    errors = []
    for path in files:
        content = re.sub(r"```.*?```", "", path.read_text(encoding="utf-8"), flags=re.S)
        for link in re.findall(r"\]\(([^)\s]+)\)", content):
            if re.match(r"^[a-z]+:", link):
                continue
            target, _, anchor = link.partition("#")
            resolved = (path.parent / target).resolve() if target else path
            if not resolved.exists():
                errors.append(f"{path.relative_to(ROOT)}: missing {link}")
            elif anchor and resolved.suffix == ".md" and anchor not in anchors(resolved):
                errors.append(f"{path.relative_to(ROOT)}: missing anchor {link}")
    for error in errors:
        print(error)
    print(f"Checked {len(files)} Markdown files, {len(errors)} broken links")
    versions = version_errors()
    for error in versions:
        print(error)
    print(f"Checked engine and template versions, {len(versions)} mismatches")
    return 1 if errors or versions else 0


if __name__ == "__main__":
    sys.exit(main())
