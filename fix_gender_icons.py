import os
import re

lib_dir = "lib"

# In some older pages, _genderIcons might still use SvgPicture.network(_webAsset(...))
# or .png paths. Let's make sure they all use the local .svg paths.

pattern_network = re.compile(
    r"SvgPicture\.network\s*\(\s*_webAsset\s*\(\s*path\s*\)\s*,",
    re.MULTILINE
)
replacement_network = """SvgPicture.asset(
                path,"""

files_modified = 0

for root, dirs, files in os.walk(lib_dir):
    for file in files:
        if file.endswith(".dart"):
            path = os.path.join(root, file)
            with open(path, 'r', encoding='utf-8') as f:
                content = f.read()
            
            modified = False
            
            if pattern_network.search(content):
                content = pattern_network.sub(replacement_network, content)
                modified = True
                
            # Also replace any '.png' in the icons.add lines
            if "icons.add('assets/icons/" in content and ".png')" in content:
                content = content.replace(".png')", ".svg')")
                modified = True

            if modified:
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(content)
                files_modified += 1
                print(f"Fixed gender icons in: {path}")

print(f"Done. Modified {files_modified} files.")
