"""Project-specific checks. Uses only Python's standard library."""
import json
import plistlib
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def without_comments(text):
    # Preserve string literals and line numbers for diagnostics.
    pattern = r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*.*?\*/'
    return re.sub(pattern, lambda m: m[0] if m[0].startswith('"')
                  else ' ' + '\n' * m[0].count('\n'), text, flags=re.S)


def render_bridge(rust):
    rust = without_comments(rust)
    layout = re.search(r'#\[repr\(C\)\]\s*pub struct PulseReading\s*\{([^}]*)}', rust)
    if not layout or not re.search(
        r'#\[no_mangle\]\s*pub extern "C" fn pulse_read\(\) -> PulseReading\s*\{', rust
    ):
        raise ValueError('src/lib.rs: expected repr(C) PulseReading and pulse_read export')
    fields = []
    for field in layout[1].strip().rstrip(',').split(','):
        match = re.fullmatch(r'\s*(\w+)\s*:\s*f64\s*', field)
        if not match:
            raise ValueError(f'src/lib.rs: unsupported bridge field {field.strip()}')
        first, *rest = match[1].split('_')
        fields.append(first + ''.join(word.capitalize() for word in rest))
    expected = ('#pragma once\ntypedef struct {\n'
                + ''.join(f'    double {name};\n' for name in fields)
                + '} PulseReading;\nPulseReading pulse_read(void);')
    return expected + '\n'


def check_bridge(rust, header):
    expected = render_bridge(rust)
    if without_comments(header).split() != expected.split():
        raise ValueError(f'include/Pulse.h: expected Rust layout and signature:\n{expected}')


def swift_issues(path, text):
    if not re.fullmatch(r'(?:(?:Model|Services|Views)/)?[^/]+\.swift', path):
        yield f'app/{path}: source outside supported build directories'
    stable = path in {'Pulselet.swift', 'Views/Panel.swift', 'Views/SettingsBar.swift'}
    rules = [
        (r'\b(MenuBarExtra|Menu)\s*[(\{]', 'keep menu tracking separate from live updates', stable),
        (r'@(ObservedObject|StateObject)\s+(?:private\s+)?(?:let|var)\s+\w+\s*[:=]\s*Meter\b',
         'keep sample subscriptions out of settings and the scene', stable),
        (r'\.filter\s*\{[^{}]*\}\s*\.count\b', 'avoid allocating filtered arrays to count', True),
        (r'\b(DateFormatter|NumberFormatter|JSONDecoder|Data\s*\(\s*contentsOf)\b',
         'avoid setup or synchronous I/O in views', path.startswith('Views/')),
        (r'\b(try!|fatalError\(|preconditionFailure\()', 'avoid runtime traps', True),
        (r'\bpulse_read\s*\(', 'sample only in Services/Meter.swift', path != 'Services/Meter.swift'),
        (r'@AppStorage\s*\(\s*"|forKey:\s*"', 'use Preference keys', True),
        (r'\b(SwiftUI|AppKit|Combine|ServiceManagement|UserDefaults|NSWorkspace)\b',
         'keep model independent of UI and services', path.startswith('Model/')),
        (r'\b(SMAppService|UserDefaults|Thread|DispatchQueue|Timer|Process)\b',
         'move service work out of views', path.startswith('Views/')),
    ]
    for n, line in enumerate(without_comments(text).splitlines(), 1):
        code = re.sub(r'"(?:\\.|[^"\\])*"', '""', line)
        if path != 'Model/Copy.swift' and re.search(r'[\u4e00-\u9fff]', line):
            yield f'app/{path}:{n}: move Chinese copy to Model/Copy.swift'
        for pattern, message, active in rules:
            if active and re.search(pattern, code):
                yield f'app/{path}:{n}: {message}'


def check_versions(version, plist):
    if version != plist['CFBundleShortVersionString']:
        raise ValueError(f'app/Info.plist: expected Cargo version {version}')


def check_keys(source):
    body = re.search(r'enum Preference\s*\{([^}]*)}', without_comments(source))
    if not body:
        raise ValueError('app/Model/Settings.swift: missing Preference')
    keys = re.findall(r'static let \w+\s*=\s*"([^"]+)"', body[1])
    if not keys or len(keys) != len(set(keys)):
        raise ValueError('app/Model/Settings.swift: missing or duplicate preference keys')


def unused_copy(catalog, consumers):
    used = set(re.findall(r'\bCopy\.(\w+)', without_comments(consumers)))
    declared = set(re.findall(r'static (?:let|func) (\w+)', without_comments(catalog)))
    return declared - used


def main():
    metadata = json.loads(subprocess.check_output(
        ['cargo', 'metadata', '--locked', '--no-deps', '--format-version', '1'], cwd=ROOT))
    check_versions(metadata['packages'][0]['version'],
                   plistlib.loads((ROOT / 'app/Info.plist').read_bytes()))
    check_bridge((ROOT / 'src/lib.rs').read_text(), (ROOT / 'include/Pulse.h').read_text())
    check_keys((ROOT / 'app/Model/Settings.swift').read_text())
    issues = []
    consumers = []
    for file in sorted((ROOT / 'app').rglob('*.swift')):
        path = file.relative_to(ROOT / 'app').as_posix()
        source = file.read_text()
        issues.extend(swift_issues(path, source))
        if path != 'Model/Copy.swift':
            consumers.append(source)
    unused = unused_copy((ROOT / 'app/Model/Copy.swift').read_text(), '\n'.join(consumers))
    issues.extend(f'app/Model/Copy.swift: unused entry {key}' for key in sorted(unused))
    if issues:
        raise ValueError('\n'.join(issues))


if __name__ == '__main__':
    try:
        main()
    except ValueError as error:
        raise SystemExit(str(error))
