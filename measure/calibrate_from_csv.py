"""Propose a waist shape factor from circumfit_calibration.csv."""

import argparse
import csv
import math
import sys
from pathlib import Path
from statistics import fmean, pstdev

try:
    from .circumference import (
        calibrate_waist_shape_factor,
        estimate_waist_circumference,
    )
except ImportError:
    from circumference import (
        calibrate_waist_shape_factor,
        estimate_waist_circumference,
    )


REQUIRED_COLUMNS = (
    "front_width_app_cm",
    "side_depth_app_cm",
    "waist_reference_cm",
    "waist_app_cm",
)


def _read_measurement(row, column, line_number):
    raw_value = row.get(column)
    if raw_value is None or not raw_value.strip():
        raise ValueError(f"Ligne {line_number} : la colonne {column} est vide.")
    try:
        value = float(raw_value)
    except ValueError as error:
        raise ValueError(
            f"Ligne {line_number} : valeur numérique invalide pour {column}."
        ) from error
    if not math.isfinite(value) or value <= 0:
        raise ValueError(
            f"Ligne {line_number} : {column} doit être un nombre positif et fini."
        )
    if column == "waist_reference_cm" and not 40 <= value <= 250:
        raise ValueError(
            f"Ligne {line_number} : waist_reference_cm doit être entre 40 et 250 cm."
        )
    return value


def analyze_csv(csv_path):
    frontal_widths = []
    side_depths = []
    reference_circumferences = []
    app_circumferences = []

    with Path(csv_path).open("r", encoding="utf-8-sig", newline="") as csv_file:
        reader = csv.DictReader(csv_file)
        if reader.fieldnames is None:
            raise ValueError("Le CSV est vide ou ne contient pas d'en-tête.")
        missing_columns = [
            column for column in REQUIRED_COLUMNS if column not in reader.fieldnames
        ]
        if missing_columns:
            raise ValueError(
                "Colonnes absentes du CSV : " + ", ".join(missing_columns)
            )

        for line_number, row in enumerate(reader, start=2):
            if all(
                value is None or (isinstance(value, str) and not value.strip())
                for value in row.values()
            ):
                continue
            frontal_widths.append(
                _read_measurement(row, "front_width_app_cm", line_number)
            )
            side_depths.append(
                _read_measurement(row, "side_depth_app_cm", line_number)
            )
            reference_circumferences.append(
                _read_measurement(row, "waist_reference_cm", line_number)
            )
            app_circumferences.append(
                _read_measurement(row, "waist_app_cm", line_number)
            )

    if not frontal_widths:
        raise ValueError("Le CSV ne contient aucune séance exploitable.")

    factor = calibrate_waist_shape_factor(
        frontal_widths,
        side_depths,
        reference_circumferences,
    )
    errors_before = [
        app - reference
        for app, reference in zip(app_circumferences, reference_circumferences)
    ]
    errors_after = [
        estimate_waist_circumference(front, side, factor) - reference
        for front, side, reference in zip(
            frontal_widths, side_depths, reference_circumferences
        )
    ]

    return {
        "sample_count": len(frontal_widths),
        "factor": factor,
        "mean_error_before_cm": fmean(errors_before),
        "std_error_before_cm": pstdev(errors_before),
        "mean_error_after_cm": fmean(errors_after),
        "std_error_after_cm": pstdev(errors_after),
    }


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Calcule un facteur de forme proposé depuis le CSV exporté."
    )
    parser.add_argument(
        "csv_file",
        nargs="?",
        type=Path,
        default=Path("circumfit_calibration.csv"),
        help="CSV exporté depuis /export.csv (défaut : circumfit_calibration.csv)",
    )
    args = parser.parse_args(argv)

    try:
        report = analyze_csv(args.csv_file)
    except (OSError, UnicodeError, csv.Error, ValueError) as error:
        print(f"Erreur : {error}", file=sys.stderr)
        return 2

    sample_count = report["sample_count"]
    if sample_count < 5:
        print(
            f"AVERTISSEMENT : seulement {sample_count} échantillon(s). "
            "Le facteur est exploratoire et ne doit pas être considéré comme final.",
            file=sys.stderr,
        )

    print(f"Échantillons : {sample_count}")
    print(f"Facteur proposé : {report['factor']:.6f}")
    print(
        "Avant calibration (app − ruban) : "
        f"erreur moyenne = {report['mean_error_before_cm']:+.2f} cm ; "
        f"écart-type population = {report['std_error_before_cm']:.2f} cm"
    )
    print(
        "Après calibration (app − ruban) : "
        f"erreur moyenne = {report['mean_error_after_cm']:+.2f} cm ; "
        f"écart-type population = {report['std_error_after_cm']:.2f} cm"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
