#!/usr/bin/env python3
"""Inventory every lib/ callable/widget using the selected SDK's Dart AST.

Run after flutter pub get. Optional coverage/lcov.info annotates line execution;
this never treats line execution as proof that all branches/device paths passed.
"""
import json
from pathlib import Path
import subprocess
from urllib.parse import urljoin, urlparse, unquote

root = Path(__file__).resolve().parent.parent
config_path = root / '.dart_tool/package_config.json'
packages = json.loads(config_path.read_text())['packages']
flutter = next(p for p in packages if p['name'] == 'flutter')
flutter_root = Path(unquote(urlparse(urljoin(config_path.as_uri(), flutter['rootUri'])).path)).parent.parent
sdk_packages = flutter_root / 'packages/flutter_tools/.dart_tool/package_config.json'
runner = root / 'build/audit_source.dart'
runner.parent.mkdir(exist_ok=True)
runner.write_text((root / 'tool/source_inventory.dart.template').read_text())
try:
    raw = subprocess.check_output([str(flutter_root / 'bin/cache/dart-sdk/bin/dart'),
        '--packages=' + str(sdk_packages), str(runner)], cwd=root, text=True)
finally:
    runner.unlink(missing_ok=True)
files = json.loads(raw)
coverage = {}
trace = root / 'coverage/lcov.info'
if trace.exists():
    current = None
    for line in trace.read_text().splitlines():
        if line.startswith('SF:'):
            source = Path(line[3:])
            current = str(source.relative_to(root)) if source.is_absolute() and source.is_relative_to(root) else str(source)
            coverage.setdefault(current, {})
        elif line.startswith('DA:') and current:
            number, hits = line[3:].split(',')[:2]
            coverage[current][int(number)] = int(hits)
for item in files:
    counts = coverage.get(item['file'], {})
    item['instrumentedLines'] = len(counts)
    item['executedLines'] = sum(v > 0 for v in counts.values())
    for symbol in item['symbols']:
        inside = [v for n,v in counts.items() if symbol['line'] <= n <= symbol['endLine']]
        symbol['instrumentedLines'] = len(inside)
        symbol['executedLines'] = sum(v > 0 for v in inside)
out = root / 'docs'
out.mkdir(exist_ok=True)
(out / 'SOURCE_INVENTORY.json').write_text(json.dumps(files, indent=2) + '\n')
widgets = sum(sum(c['isWidgetOrState'] for c in f['classes']) for f in files)
symbols = sum(len(f['symbols']) for f in files)
lines = ['# Function and widget verification inventory', '',
    f'AST inventory: **{len(files)} Dart source files, {symbols} callables (including constructors/getters/closures), {widgets} widget/state classes**.', '',
    'Every symbol and source range is listed in `SOURCE_INVENTORY.json`. Static analysis checks the whole source tree. '
    'Coverage numbers describe executed instrumented lines; they do not certify every branch, network operation, permission outcome, or physical-device interaction. '
    'Files not loaded by tests are explicitly marked uninstrumented. The release audit records actual command outcomes and external gates.', '',
    '| File | Callables | Widget/state classes | Executed / instrumented lines |',
    '| --- | ---: | --- | ---: |']
for item in files:
    names = ', '.join(c['name'] for c in item['classes'] if c['isWidgetOrState']) or '—'
    measure = f"{item['executedLines']} / {item['instrumentedLines']}" if item['instrumentedLines'] else 'Not instrumented'
    lines.append(f"| `{item['file']}` | {len(item['symbols'])} | {names} | {measure} |")
lines += ['', '## Runtime boundaries', '',
    '- Automated fixtures exercise authentication layouts, every activity screen and station, activity transitions, camera review, recording/save coordination, editor history, startup recovery and shared navigation.',
    '- Production Firebase authorization, actual camera/microphone hardware, native model accuracy, store signing and native release packaging require the separate release checks. No fixture replaces these checks.',
    '- An uninstrumented function or widget is not reported as dynamically verified. Use the JSON source ranges to plan additional scenarios.', '']
(out / 'FUNCTION_WIDGET_AUDIT.md').write_text('\n'.join(lines))
print(f'Inventoried {len(files)} files, {symbols} callables and {widgets} widget/state classes.')
