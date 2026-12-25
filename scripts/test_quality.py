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
