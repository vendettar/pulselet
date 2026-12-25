"""Treat unknown paths and missing baselines as requiring the full build."""
import sys


def needs_macos(paths):
    return not paths or any(not (p.startswith('docs/') or p in ('LICENSE', 'README.md'))
                            for p in paths)


if __name__ == '__main__':
    changed = sys.stdin.buffer.read().decode(errors='replace').rstrip('\0')
    print('macos=' + str(needs_macos(changed.split('\0') if changed else [])).lower())
