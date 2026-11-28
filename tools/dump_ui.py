import re
from pathlib import Path

p = Path(r"C:\DNS\Work Space\Courses\Y4\1st Sem\APT3065 MIDTERM\mlinzi_sos\build\uidump.xml")
text = p.read_text(encoding="utf-8")
for m in re.finditer(r'text="([^"]*)".*?bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', text):
    label = m.group(1)
    if label:
        print(f"{label!r}  [{m.group(2)},{m.group(3)}][{m.group(4)},{m.group(5)}]")
