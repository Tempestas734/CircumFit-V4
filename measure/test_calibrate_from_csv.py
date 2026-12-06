import csv

import pytest

try:
    from calibrate_from_csv import analyze_csv, main
    from circumference import estimate_waist_circumference
except ImportError:
    from measure.calibrate_from_csv import analyze_csv, main
    from measure.circumference import estimate_waist_circumference


def write_calibration_csv(path, row_count=3):
    fields = [
        "sample_id",
        "front_width_app_cm",
        "side_depth_app_cm",
        "waist_reference_cm",
        "waist_app_cm",
    ]
    with path.open("w", newline="", encoding="utf-8") as csv_file:
        writer = csv.DictWriter(csv_file, fieldnames=fields)
        writer.writeheader()
        for index in range(row_count):
            front = 30.0 + index
            side = 25.0 + index
            app = estimate_waist_circumference(front, side)
            writer.writerow(
                {
                    "sample_id": f"S{index + 1:03d}",
                    "front_width_app_cm": front,
                    "side_depth_app_cm": side,
                    "waist_reference_cm": app * 1.05,
                    "waist_app_cm": app,
                }
            )


def test_analyze_csv_proposes_factor_and_reports_errors(tmp_path):
    csv_path = tmp_path / "circumfit_calibration.csv"
    write_calibration_csv(csv_path)

    report = analyze_csv(csv_path)

    assert report["sample_count"] == 3
    assert report["factor"] == pytest.approx(1.05)
    assert report["mean_error_before_cm"] < 0
    assert report["mean_error_after_cm"] == pytest.approx(0, abs=1e-10)


def test_main_warns_when_fewer_than_five_samples(tmp_path, capsys):
    csv_path = tmp_path / "circumfit_calibration.csv"
    write_calibration_csv(csv_path, row_count=4)

    assert main([str(csv_path)]) == 0
    captured = capsys.readouterr()

    assert "AVERTISSEMENT" in captured.err
    assert "Échantillons : 4" in captured.out
    assert "écart-type population" in captured.out
