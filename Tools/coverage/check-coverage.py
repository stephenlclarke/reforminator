#!/usr/bin/env python3
"""Fail when SonarQube generic line coverage falls below a configured floor."""

from __future__ import annotations

import argparse
import pathlib
import xml.etree.ElementTree as element_tree


def coverage_percentage(path: pathlib.Path) -> float:
    """Calculate the covered-line percentage in a generic coverage report."""
    root = element_tree.parse(path).getroot()
    lines = root.findall(".//lineToCover")
    if not lines:
        return 0.0

    covered = sum(line.attrib.get("covered") == "true" for line in lines)
    return 100 * covered / len(lines)


def parse_arguments() -> argparse.Namespace:
    """Parse the coverage report and required minimum."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--minimum", type=float, required=True)
    parser.add_argument("--coverage", type=pathlib.Path, required=True)
    return parser.parse_args()


def main() -> int:
    """Print the line coverage and return failure below the minimum."""
    arguments = parse_arguments()
    percentage = coverage_percentage(arguments.coverage)
    print(f"Swift coverage: {percentage:.2f}% (minimum {arguments.minimum:.2f}%)")
    return 0 if percentage >= arguments.minimum else 1


if __name__ == "__main__":
    raise SystemExit(main())
