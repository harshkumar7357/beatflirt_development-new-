import re

file_path = 'lib/Api_services/api_service.dart'

with open(file_path, 'r') as f:
    content = f.read()

# Regex to match Future<...> methodName(...) async {
# It captures the full match (group 0) and the method name (group 2)
# We use re.DOTALL implicitly because [^)]* matches newlines anyway.
# But just in case, we'll use a robust regex.
pattern = re.compile(r'(Future<[^>]+>\s+(\w+)\s*\([^)]*\)\s*async\s*\{)')

def replacer(match):
    full_signature = match.group(1)
    method_name = match.group(2)
    # Check if a debugPrint for this method already exists right after
    # To avoid double printing if run multiple times
    
    return f"{full_signature}\n    debugPrint('🔵 [METHOD CALLED] -> {method_name}');"

new_content = pattern.sub(replacer, content)

with open(file_path, 'w') as f:
    f.write(new_content)

print("Added print statements to all methods.")
