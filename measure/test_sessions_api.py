import csv
import io

import pytest

try:
    import app as server
except ImportError:
    from measure import app as server


@pytest.fixture
def client(tmp_path):
    server.app.config["TESTING"] = True
    server.app.config["DATABASE"] = str(tmp_path / "sessions.db")
    server.initialize_database()
    with server.app.test_client() as test_client:
        yield test_client


def create_session(client, client_uuid="calibration-client-1", **overrides):
    payload = {
        "client_uuid": client_uuid,
        "front_width_app_cm": 32.5,
        "side_depth_app_cm": 27.0,
        "waist_app_cm": 94.2,
        "bri_app": 3.4,
        "height_cm": 172.0,
        "app_version": "1.2.0",
    }
    payload.update(overrides)
    return client.post("/sessions", json=payload)


def test_create_session_and_client_uuid_duplicate_is_idempotent(client):
    created = create_session(
        client,
        distance_between_marks_cm=200.5,
        front_manual_guidance=False,
        side_manual_guidance=True,
    )
    assert created.status_code == 201
    assert created.get_json()["sample_id"] == "S001"
    assert created.get_json()["distance_between_marks_cm"] == 200.5
    assert created.get_json()["front_manual_guidance"] == 0
    assert created.get_json()["side_manual_guidance"] == 1

    duplicate = create_session(
        client, front_width_app_cm=99.0, waist_app_cm=150.0
    )
    assert duplicate.status_code == 200
    assert duplicate.get_json()["id"] == created.get_json()["id"]
    assert duplicate.get_json()["front_width_app_cm"] == 32.5

    sessions = client.get("/sessions").get_json()
    assert len(sessions) == 1


def test_reference_is_added_once_and_csv_contains_only_referenced_sessions(client):
    first = create_session(client).get_json()
    create_session(client, client_uuid="calibration-client-2")

    reference = client.post(
        f"/sessions/{first['id']}/reference",
        json={"waist_reference_cm": 96.5},
    )
    assert reference.status_code == 200
    assert reference.get_json()["waist_reference_cm"] == 96.5
    assert reference.get_json()["reference_at"]

    second_reference = client.post(
        f"/sessions/{first['id']}/reference",
        json={"waist_reference_cm": 97.0},
    )
    assert second_reference.status_code == 409
    persisted = next(
        session
        for session in client.get("/sessions").get_json()
        if session["id"] == first["id"]
    )
    assert persisted["waist_reference_cm"] == 96.5

    response = client.get("/export.csv")
    assert response.status_code == 200
    assert response.headers["Content-Disposition"] == (
        "attachment; filename=circumfit_calibration.csv"
    )
    rows = list(csv.DictReader(io.StringIO(response.get_data(as_text=True))))
    assert list(rows[0]) == [
        "sample_id",
        "front_width_app_cm",
        "side_depth_app_cm",
        "waist_reference_cm",
        "waist_app_cm",
        "bri_app",
        "height_cm",
        "app_version",
        "distance_between_marks_cm",
        "front_manual_guidance",
        "side_manual_guidance",
        "created_at",
    ]
    assert len(rows) == 1
    assert rows[0]["sample_id"] == "S001"
    assert rows[0]["waist_reference_cm"] == "96.5"


@pytest.mark.parametrize(
    "distance",
    [49.9, 1000.1],
)
def test_distance_between_marks_out_of_bounds_is_rejected(client, distance):
    response = create_session(client, distance_between_marks_cm=distance)
    assert response.status_code == 400


def test_session_metadata_survives_database_reinitialization(client):
    created = create_session(
        client,
        distance_between_marks_cm=235.5,
        front_manual_guidance=True,
        side_manual_guidance=False,
    ).get_json()
    server.initialize_database()

    persisted = client.get("/sessions").get_json()[0]
    assert persisted["sample_id"] == created["sample_id"]
    assert persisted["distance_between_marks_cm"] == 235.5
    assert persisted["front_manual_guidance"] == 1
    assert persisted["side_manual_guidance"] == 0


def test_new_distance_does_not_change_distance_on_previous_session(client):
    previous = create_session(
        client,
        client_uuid="previous-session",
        distance_between_marks_cm=200.5,
    ).get_json()
    create_session(
        client,
        client_uuid="new-session",
        distance_between_marks_cm=250.0,
    )

    sessions = {
        session["client_uuid"]: session
        for session in client.get("/sessions").get_json()
    }
    assert sessions["previous-session"]["distance_between_marks_cm"] == 200.5
    assert sessions["new-session"]["distance_between_marks_cm"] == 250.0


def test_initialize_database_adds_metadata_to_an_existing_sessions_table(
    tmp_path,
    client,
):
    database_path = tmp_path / "legacy.db"
    with server.sqlite3.connect(database_path) as connection:
        connection.execute(
            """
            CREATE TABLE sessions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                sample_id TEXT NOT NULL UNIQUE,
                client_uuid TEXT NOT NULL UNIQUE,
                created_at TEXT NOT NULL,
                front_width_app_cm REAL NOT NULL,
                side_depth_app_cm REAL NOT NULL,
                waist_app_cm REAL NOT NULL,
                bri_app REAL,
                height_cm REAL,
                app_version TEXT,
                waist_reference_cm REAL,
                reference_at TEXT
            )
            """
        )
    previous_database = server.app.config["DATABASE"]
    server.app.config["DATABASE"] = str(database_path)
    try:
        server.initialize_database()
        with server.sqlite3.connect(database_path) as connection:
            columns = {
                row[1]
                for row in connection.execute("PRAGMA table_info(sessions)")
            }
        assert "distance_between_marks_cm" in columns
        assert "front_manual_guidance" in columns
        assert "side_manual_guidance" in columns
    finally:
        server.app.config["DATABASE"] = previous_database


@pytest.mark.parametrize("reference", [39.99, 250.01])
def test_reference_out_of_bounds_is_rejected(client, reference):
    session = create_session(client).get_json()
    response = client.post(
        f"/sessions/{session['id']}/reference",
        json={"waist_reference_cm": reference},
    )
    assert response.status_code == 400
    assert client.get("/sessions").get_json()[0]["waist_reference_cm"] is None


def test_collect_page_is_served_without_external_assets(client):
    response = client.get("/collect")
    page = response.get_data(as_text=True)
    assert response.status_code == 200
    assert response.mimetype == "text/html"
    assert "En attente d'un résultat du téléphone…" in page
    assert "Exporter CSV" in page
    assert "https://" not in page
    assert "<script src=" not in page


def test_end_to_end_calibration_session_reference_and_csv(client):
    created = create_session(client, client_uuid="end-to-end-client")
    assert created.status_code == 201
    session = created.get_json()

    pending = client.get("/sessions")
    assert pending.status_code == 200
    assert len(pending.get_json()) == 1
    assert pending.get_json()[0]["sample_id"] == session["sample_id"]
    assert pending.get_json()[0]["waist_reference_cm"] is None

    reference = client.post(
        f"/sessions/{session['id']}/reference",
        json={"waist_reference_cm": 95.0},
    )
    assert reference.status_code == 200
    assert reference.get_json()["waist_reference_cm"] == 95.0

    duplicate_reference = client.post(
        f"/sessions/{session['id']}/reference",
        json={"waist_reference_cm": 96.0},
    )
    assert duplicate_reference.status_code == 409

    exported = client.get("/export.csv")
    rows = list(csv.DictReader(io.StringIO(exported.get_data(as_text=True))))
    assert exported.status_code == 200
    assert len(rows) == 1
    assert rows[0]["sample_id"] == session["sample_id"]
    assert rows[0]["front_width_app_cm"] == "32.5"
    assert rows[0]["side_depth_app_cm"] == "27.0"
    assert rows[0]["waist_reference_cm"] == "95.0"
