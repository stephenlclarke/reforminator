from __future__ import annotations

import importlib.util
import pathlib
import tempfile
import unittest
import xml.etree.ElementTree as element_tree


TOOLS_ROOT = pathlib.Path(__file__).resolve().parents[1]


def load_module(name: str, filename: str):
    """Load a hyphenated coverage tool as a Python module."""
    spec = importlib.util.spec_from_file_location(name, TOOLS_ROOT / filename)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"Unable to load {filename}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


converter = load_module("lcov_converter", "lcov-to-sonarqube-generic.py")
checker = load_module("coverage_checker", "check-coverage.py")


class CoverageToolTests(unittest.TestCase):
    def test_converter_preserves_hits_and_applies_exclusions(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = pathlib.Path(temporary_directory)
            included = root / "Sources" / "Included.swift"
            excluded = root / "Sources" / "Generated.swift"
            input_path = root / "coverage.lcov"
            output_path = root / "coverage.xml"
            input_path.write_text(
                f"SF:{included}\nDA:4,2\nDA:5,0\nend_of_record\n"
                f"SF:{excluded}\nDA:1,1\nend_of_record\n",
                encoding="utf-8",
            )

            converter.write_report(
                converter.parse_lcov(input_path),
                output_path,
                ["*/Generated.swift"],
                root,
            )

            files = element_tree.parse(output_path).getroot().findall("file")
            self.assertEqual([file.attrib["path"] for file in files], ["Sources/Included.swift"])
            lines = files[0].findall("lineToCover")
            self.assertEqual(
                [(line.attrib["lineNumber"], line.attrib["covered"]) for line in lines],
                [("4", "true"), ("5", "false")],
            )

    def test_coverage_percentage_counts_covered_lines(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            report = pathlib.Path(temporary_directory) / "coverage.xml"
            report.write_text(
                "<?xml version='1.0' encoding='utf-8'?>"
                '<coverage version="1"><file path="Example.swift">'
                '<lineToCover lineNumber="1" covered="true" />'
                '<lineToCover lineNumber="2" covered="false" />'
                "</file></coverage>",
                encoding="utf-8",
            )

            self.assertEqual(checker.coverage_percentage(report), 50.0)

    def test_empty_report_has_zero_coverage(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            report = pathlib.Path(temporary_directory) / "coverage.xml"
            report.write_text('<coverage version="1" />', encoding="utf-8")

            self.assertEqual(checker.coverage_percentage(report), 0.0)


if __name__ == "__main__":
    unittest.main()
