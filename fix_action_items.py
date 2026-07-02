import os
import re

lib_dir = "lib"

# We want to replace SvgPicture.network(_webAsset(iconPath), ...)
# with SvgPicture.asset(iconPath.replaceAll('assets/img/icons/', 'assets/icons/'), ...)

pattern = re.compile(
    r"SvgPicture\.network\s*\(\s*_webAsset\s*\(\s*iconPath\s*\)\s*,",
    re.MULTILINE
)

replacement = """SvgPicture.asset(
          iconPath.replaceAll('assets/img/icons/', 'assets/icons/').replaceAll('.png', '.svg'),"""

files_modified = 0

for root, dirs, files in os.walk(lib_dir):
    for file in files:
        if file.endswith(".dart"):
            path = os.path.join(root, file)
            with open(path, 'r', encoding='utf-8') as f:
                content = f.read()
            
            if pattern.search(content):
                new_content = pattern.sub(replacement, content)
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(new_content)
                files_modified += 1
                print(f"Fixed: {path}")

print(f"Done. Modified {files_modified} files.")
