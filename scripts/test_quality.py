import unittest

from quality import check_bridge, check_keys, check_versions, swift_issues

RUST = '''#[repr(C)]
pub struct PulseReading { memory_used: f64, gpu: f64, }
#[no_mangle]
pub extern "C" fn pulse_read() -> PulseReading {}'''
HEADER = '''#pragma once
typedef struct { double memoryUsed; double gpu; } PulseReading;
PulseReading pulse_read(void);'''


class QualityTests(unittest.TestCase):
    def test_valid_bridge(self):
        check_bridge(RUST, HEADER)

    def test_incompatible_header(self):
        for bad in ('double gpu; double memoryUsed;', 'float memoryUsed; double gpu;',
                    'double memoryUsed;', 'double memoryUsed; double gpu; double extra;'):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                check_bridge(RUST, HEADER.replace('double memoryUsed; double gpu;', bad))

    def test_export_and_layout(self):
        for token in ('#[repr(C)]', '#[no_mangle]', 'f64', 'extern "C"'):
            with self.subTest(token=token), self.assertRaises(ValueError):
                check_bridge(RUST.replace(token, ''), HEADER)

    def test_version_drift(self):
        with self.assertRaises(ValueError):
            check_versions('1.2.3', {'CFBundleShortVersionString': '1.2.4'})

    def test_duplicate_keys(self):
        with self.assertRaises(ValueError):
            check_keys('enum Preference { static let a = "x"; static let b = "x" }')

    def test_boundaries(self):
        for path, text in [('Views/A.swift', 'Thread.sleep()'),
                           ('Model/B.swift', 'import SwiftUI'),
                           ('Views/A.swift', 'pulse_read()'),
                           ('A.swift', '@AppStorage("metric") var metric = 0')]:
            with self.subTest(text=text):
                self.assertTrue(list(swift_issues(path, text)))

    def test_comments_and_strings(self):
        text = '// pulse_read()\n/* Thread */\nText("UserDefaults")'
        self.assertFalse(list(swift_issues('Views/A.swift', text)))
        self.assertFalse(list(swift_issues('Services/Meter.swift', 'pulse_read()')))


class PracticeTests(unittest.TestCase):
    def test_refresh_scope(self):
        code = '@ObservedObject var meter: Meter'
        for path in ['Views/Panel.swift', 'Views/SettingsBar.swift', 'Pulselet.swift']:
            self.assertTrue(list(swift_issues(path, code)))
        self.assertFalse(list(swift_issues('Views/LiveReadings.swift', code)))

    def test_menu_tracking(self):
        for code in ['Menu {', 'MenuBarExtra {']:
            self.assertTrue(list(swift_issues('Views/SettingsBar.swift', code)))
        self.assertFalse(list(swift_issues('Views/SettingsBar.swift', 'Picker(title) {')))

    def test_hot_paths(self):
        for code in ['items.filter { $0.active }.count', 'let f = DateFormatter()',
                     'try! Data(contentsOf: url)']:
            with self.subTest(code=code):
                self.assertTrue(list(swift_issues('Views/Test.swift', code)))
        self.assertFalse(list(swift_issues('Views/Test.swift', 'Text("DateFormatter()")')))

    def test_copy(self):
        from quality import unused_copy
        self.assertTrue(list(swift_issues('Views/A.swift', 'Text("下载")')))
        self.assertFalse(list(swift_issues('Model/Copy.swift', 'static let title = "下载"')))
        self.assertEqual(unused_copy('static let title = "下载"', '// Copy.title'), {'title'})

    def test_scope(self):
        from scope import needs_macos
        self.assertFalse(needs_macos(['README.md', 'docs/build.md']))
        for changed in [[], ['README.md', 'app/Pulselet.swift'], ['unknown']]:
            self.assertTrue(needs_macos(changed))

    def test_generator(self):
        from quality import render_bridge
        self.assertEqual(render_bridge(RUST).split(), HEADER.split())
