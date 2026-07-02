import os
import glob
import re

dir_path = "/Users/apple/Documents/FlutterDev/sdk/beatflirt1/lib/screens/drawer_pages"
files = glob.glob(os.path.join(dir_path, "*.dart"))

regex = re.compile(r"Widget _genderIcons\([^)]+\)\s*\{.*?(?:return Row|return const SizedBox).*?\}", re.DOTALL)

for filepath in files:
    with open(filepath, 'r') as f:
        content = f.read()
    
    if "_genderIcons" not in content or "couple_male_female_swingers" not in content:
        continue
        
    print(f"Fixing {filepath}")
    
    # We will just replace the whole method if it looks like the standard _genderIcons
    
    def replacement(match):
        method_str = match.group(0)
        user_type = re.search(r"Widget _genderIcons\(([^ ]+)", method_str).group(1)
        
        new_method = f"""Widget _genderIcons({user_type} user) {{
    final icons = <String>[];
    if (user.flag('couple_male_female_swingers')) icons.add('assets/icons/couple-logo.svg');
    if (user.flag('couple_female_female_swingers')) icons.add('assets/icons/female-logo.svg');
    if (user.flag('couple_male_male_swingers')) icons.add('assets/icons/male-logo.svg');
    if (user.flag('couple_male_swingers')) icons.add('assets/icons/single-male.svg');
    if (user.flag('couple_female_swingers')) icons.add('assets/icons/single-female.svg');
    if (user.flag('couple_transgender_swingers')) icons.add('assets/icons/transgender-logo.svg');

    if (icons.isEmpty) return const SizedBox(height: 20);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: icons
          .map(
            (path) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: SvgPicture.asset(
                path,
                width: 20,
                height: 20,
                placeholderBuilder: (_) => const SizedBox(width: 20, height: 20),
              ),
            ),
          )
          .toList(),
    );
  }}"""
        return new_method
        
    new_content = regex.sub(replacement, content)
    
    if new_content != content:
        with open(filepath, 'w') as f:
            f.write(new_content)
        print(" -> Updated!")

