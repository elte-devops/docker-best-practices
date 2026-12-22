"""Check local documentation links and the shell syntax of examples."""
from pathlib import Path
import re
import subprocess
from urllib.parse import unquote, urlsplit

root = Path(__file__).resolve().parents[1]
pages = [root / "README.md"]
for folder in ("guide", "rules", "tests", "examples"):
    pages.extend((root / folder).rglob("*.md"))

def strip_fenced_code(text: str) -> str:
    return re.sub(r"^(`{3,}).*?^\1[ \t]*$", "", text, flags=re.M | re.S)


errors = []
links = 0
for page in pages:
    body = page.read_text()
    for block in re.findall(r"^```bash\n(.*?)^```", body, re.M | re.S):
        subprocess.run(["bash", "-n"], input=block, text=True, check=True)
    for link in re.findall(r"\[[^\]]+\]\(([^)]+)\)", strip_fenced_code(body)):
        url = urlsplit(link)
        if url.scheme:
            continue
        links += 1
        target = (page.parent / unquote(url.path)).resolve() if url.path else page
        if not target.is_file() or root not in target.parents:
            errors.append(f"{page.name} -> {link}")
        elif url.fragment:
            headings = re.findall(r"^#+ (.+)$", strip_fenced_code(target.read_text()), re.M)
            anchors = {re.sub(r"[^\w -]", "", h.lower()).replace(" ", "-") for h in headings}
            if unquote(url.fragment) not in anchors:
                errors.append(f"{page.name} -> {link}")
for script in [*root.glob("examples/*/*.sh"), *root.glob("tests/*.sh")]:
    subprocess.run(["sh", "-n", script], check=True)

if errors:
    raise SystemExit("Broken local links:\n" + "\n".join(errors))
print(f"Checked {len(pages)} Markdown files, {links} local links and shell syntax.")
