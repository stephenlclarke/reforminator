#!/usr/bin/env python3
"""Convert an llvm-cov LCOV report into SonarQube generic coverage XML."""

from __future__ import annotations

import argparse
from fnmatch import fnmatch
import pathlib
import xml.etree.ElementTree as element_tree


def parse_lcov(path: pathlib.Path) -> dict[str, dict[int, int]]:
    """Return line hit counts grouped by source file."""
    coverage: dict[str, dict[int, int]] = {}
    source: str | None = None

    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("SF:"):
            source = line[3:]
            coverage.setdefault(source, {})
        elif line.startswith("DA:") and source is not None:
            line_number, hits = line[3:].split(",", maxsplit=1)
            coverage[source][int(line_number)] = int(hits)

    return coverage


def relative_report_path(source: str, repository_root: pathlib.Path) -> pathlib.Path:
    """Make paths repository-relative when the source belongs to the checkout."""
    source_path = pathlib.Path(source).resolve()
    try:
        return source_path.relative_to(repository_root.resolve())
    except ValueError:
        return source_path


def write_report(
    coverage: dict[str, dict[int, int]],
    output_path: pathlib.Path,
    exclusions: list[str],
    repository_root: pathlib.Path,
) -> None:
    """Write SonarQube generic coverage XML for non-excluded files."""
    root = element_tree.Element("coverage", version="1")

    for source, lines in sorted(coverage.items()):
        if any(fnmatch(source, pattern) for pattern in exclusions):
            continue

        report_path = relative_report_path(source, repository_root)
        file_element = element_tree.SubElement(root, "file", path=str(report_path))
        for line_number, hits in sorted(lines.items()):
            element_tree.SubElement(
                file_element,
                "lineToCover",
                lineNumber=str(line_number),
                covered=str(hits > 0).lower(),
            )

    element_tree.ElementTree(root).write(output_path, encoding="utf-8", xml_declaration=True)


def parse_arguments() -> argparse.Namespace:
    """Parse command-line paths and repeatable exclusions."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=pathlib.Path, help="llvm-cov LCOV input")
    parser.add_argument("output", type=pathlib.Path, help="SonarQube XML output")
    parser.add_argument("--exclude", action="append", default=[], metavar="GLOB")
    return parser.parse_args()


def main() -> int:
    """Run the LCOV-to-SonarQube conversion."""
    arguments = parse_arguments()
    write_report(
        parse_lcov(arguments.input),
        arguments.output,
        arguments.exclude,
        pathlib.Path.cwd().resolve(),
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
