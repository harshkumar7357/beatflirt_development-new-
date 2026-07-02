import os
import re

lib_dir = "lib"

# We want to replace width: 22 and height: 22 with width: 15 and height: 15 
# specifically inside the _actionItem method or where SvgPicture.asset is used for these icons.

pattern_action_item = re.compile(
    r"(Widget _actionItem\([^}]*?SvgPicture\.asset\([^)]*?width:\s*)22(,\s*height:\s*)22(.*?\})",
    re.MULTILINE | re.DOTALL
)

files_modified = 0

for root, dirs, files in os.walk(lib_dir):
    for file in files:
        if file.endswith(".dart"):
            path = os.path.join(root, file)
            with open(path, 'r', encoding='utf-8') as f:
                content = f.read()
            
            # Since the regex with DOTALL might be tricky if it spans too far,
            # Let's just find SvgPicture.asset( ... width: 22, height: 22 inside the actionItem
            # An easier way: just look for the specific block.
            
            # Let's just replace width: 22 with width: 15 and height: 22 with height: 15 
            # ONLY if it's right after iconPath.replaceAll
            
            pattern = re.compile(
                r"(iconPath\.replaceAll\('assets/img/icons/', 'assets/icons/'\)\.replaceAll\('\.png', '\.svg'\),\s*width:\s*)22(,\s*height:\s*)22",
                re.MULTILINE
            )
            
            if pattern.search(content):
                new_content = pattern.sub(r"\g<1>15\g<2>15", content)
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(new_content)
                files_modified += 1
                print(f"Fixed icon sizes in: {path}")

print(f"Done. Modified {files_modified} files.")
