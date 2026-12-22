"""Usage: python3 tools/extract_data.py docs/BRIEF.md
Writes every fenced block that starts with a 'FILE: path' line."""
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
root = pathlib.Path.cwd().resolve()
found = re.findall(r"^```\w+\n(?:#|//) FILE: (\S+)\n(.*?)^```$", text, re.M | re.S)
for name, body in found:
    path = (root / name).resolve()
    if root not in path.parents:
        sys.exit(f"Refusing to write outside the project: {name}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(body, encoding="utf-8")
    print("wrote", name)
print(len(found), "files")
