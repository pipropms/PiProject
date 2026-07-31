import sys

with open('pubspec.yaml', 'r') as f:
    content = f.read()

# Find dependencies section
lines = content.split('\n')
in_deps = False
in_dev_deps = False
result = []

for line in lines:
    stripped = line.strip()
    if stripped.startswith('dependencies:'):
        in_deps = True
        result.append(line)
        continue
    if stripped.startswith('dev_dependencies:'):
        in_dev_deps = True
        result.append(line)
        continue
    if in_deps and not in_dev_deps and stripped and not stripped.startswith('#') and not line.startswith('  '):
        in_deps = False
    if in_dev_deps and stripped and not stripped.startswith('#') and not line.startswith('  '):
        in_dev_deps = False
    
    if in_deps and not in_dev_deps and stripped.startswith('- ') or (in_deps and not in_dev_deps and stripped and not stripped.startswith('#') and ':' in stripped and not any(stripped.startswith(x) for x in ['flutter:', 'sdk:', 'get:', 'http:', 'flutter_localizations:', 'cupertino_icons:'])):
        pass
    
    result.append(line)

