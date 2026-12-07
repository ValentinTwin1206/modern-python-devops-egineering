"""Exercise the HTTP contract without invoking model inference."""

import base64
from io import BytesIO

import pytest
from bson import ObjectId
from fastapi.testclient import TestClient
from irislab import ColorAnalysisResult, EyeColorDetectionError
from irislab.eye_color import EyeColor
from paiguard import PaiGuard, PaiNsfwDetection, PaiViolenceDetection
from PIL import Image

from irislab_api import main
from irislab_api.api.middleware import jwt_middleware
from irislab_api.database import mongo
from irislab_api.database.keycloak import KeycloakError
from irislab_api.main import create_app
from irislab_api.services import analysis
from irislab_api.services.users import get_user_service

AUTH_HEADERS = {"Authorization": "Bearer test-token"}
mongo_clients = []


class FakeCollection:
    def __init__(self):
        self.documents = []

    def create_index(self, *args, **kwargs):
        return None

    def insert_one(self, document):
        document = dict(document)
        document.setdefault("_id", ObjectId())
        self.documents.append(document)
        return type("InsertResult", (), {"inserted_id": document["_id"]})()

    def find_one(self, query):
        return next((doc for doc in self.documents if all(doc.get(k) == v for k, v in query.items())), None)

    def find(self, query):
        return [doc for doc in self.documents if all(doc.get(k) == v for k, v in query.items())]

    def update_one(self, query, update, upsert=False):
        document = self.find_one(query)
        if document is None and upsert:
            document = {"_id": ObjectId(), **update.get("$setOnInsert", {})}
            self.documents.append(document)
        elif document is not None:
            for key, value in update.get("$addToSet", {}).items():
                document.setdefault(key, [])
                if value not in document[key]:
                    document[key].append(value)
            for key, value in update.get("$pull", {}).items():
                document[key] = [item for item in document.get(key, []) if item != value]
        return type("UpdateResult", (), {"matched_count": int(document is not None)})()

    def delete_one(self, query):
        document = self.find_one(query)
        if document is not None:
            self.documents.remove(document)
        return type("DeleteResult", (), {"deleted_count": int(document is not None)})()


class FakeDatabase:
    def __init__(self):
        self.collections = {}

    def __getitem__(self, name):
        return self.collections.setdefault(name, FakeCollection())


class FakeMongoClient:
    def __init__(self, uri):
        self.database = FakeDatabase()
        self.closed = False

    def __getitem__(self, name):
        return self.database

    def close(self):
        self.closed = True


class FakeGridFS:
    def __init__(self, database):
        self.files = {}

    def upload_from_stream(self, filename, source, metadata=None):
        file_id = ObjectId()
        self.files[file_id] = {"filename": filename, "data": source.read(), "metadata": metadata}
        return file_id

    def delete(self, file_id):
        self.files.pop(file_id)

    def open_download_stream(self, file_id):
        file = self.files[file_id]
        stream = BytesIO(file["data"])
        stream.filename = file["filename"]
        stream.metadata = file["metadata"]
        return stream


class FakeModel:
    def __init__(self, score):
        self.fixed_score = score

    def score(self, image):
        return self.fixed_score


def fake_guard(nsfw_score, violence_score):
    return PaiGuard(
        rules=[
            PaiNsfwDetection(threshold=0.8, model=FakeModel(nsfw_score)),
            PaiViolenceDetection(
                threshold=0.8, review_threshold=0.5, model=FakeModel(violence_score)
            ),
        ]
    )


@pytest.fixture
def client(tmp_path, monkeypatch):
    model = tmp_path / "model.task"
    model.write_bytes(b"model")
    monkeypatch.setenv("IRISLAB_MODEL_PATH", str(model))
    monkeypatch.setenv("MONGODB_URI", "mongodb://test")
    monkeypatch.setenv("MONGODB_DATABASE", "test")

    def fake_mongo_client(uri):
        client = FakeMongoClient(uri)
        mongo_clients.append(client)
        return client

    monkeypatch.setattr(main, "MongoClient", fake_mongo_client)
    monkeypatch.setattr(main, "InfluxDBClient", lambda **_kwargs: None)
    monkeypatch.setattr(mongo, "GridFSBucket", FakeGridFS)
    with TestClient(create_app()) as test_client:
        test_client.app.state.moderation_guard = fake_guard(0.0, 0.0)
        yield test_client
    assert mongo_clients[0].closed


def image_bytes(image_format="PNG"):
    stream = BytesIO()
    Image.new("RGB", (20, 20), (20, 100, 150)).save(stream, format=image_format)
    return stream.getvalue()


def test_health_and_reference_colors(client, monkeypatch, tmp_path):
    assert client.get("/health/live").json() == {"status": "alive"}
    assert client.get("/health/ready").status_code == 200
    colors = client.get("/api/v1/reference-colors", headers=AUTH_HEADERS).json()
    assert len(colors) == 6
    assert colors[0] == {"name": "Blue-01", "eye_color": "Blue", "rgb": [92, 126, 145]}
    monkeypatch.setenv("IRISLAB_MODEL_PATH", str(tmp_path / "missing"))
    assert client.get("/health/ready").status_code == 503


def test_analysis_serializes_result_and_cleans_up_upload(client, monkeypatch):
    paths = []

    def fake_analyze(path, device):
        assert path.is_file()
        assert device == "cpu"
        paths.append(path)
        return ColorAnalysisResult(EyeColor.BLUE, (1, 2, 3), (4.0, 5.0, 6.0),
                                   (7.0, 8.0, 9.0), 10.0, 11.0, "Blue-01",
                                   (92, 126, 145), 12.0, "iris-segmentation", 0.95, 2)

    monkeypatch.setattr(analysis, "analyze", fake_analyze)
    original_image = image_bytes()
    assert client.post("/api/v1/analyses", files={"image": ("portrait.png", original_image, "image/png")}).status_code == 401
    response = client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", original_image, "image/png")},
        headers=AUTH_HEADERS,
    )
    assert response.status_code == 200
    assert response.json()["eye_color"] == "Blue"
    assert response.json()["eye_rgb"] == [1, 2, 3]
    assert response.json()["eyes_detected"] == 2
    assert not paths[0].exists()
    stored_analysis = client.app.state.analysis_db.collection.documents[0]
    stored_user = client.app.state.users_db.collection.documents[0]
    stored_image = client.app.state.gridfs.files[stored_analysis["image_id"]]
    assert stored_image["data"] == original_image
    assert stored_analysis["result"]["eye_color"] == "Blue"
    assert stored_user["analyses"] == [stored_analysis["_id"]]


def test_analysis_history_returns_user_image_and_result(client, monkeypatch):
    def fake_analyze(path, device):
        return ColorAnalysisResult(EyeColor.BLUE, (1, 2, 3), (4.0, 5.0, 6.0),
                                   (7.0, 8.0, 9.0), 10.0, 11.0, "Blue-01",
                                   (92, 126, 145), 12.0, "iris-segmentation", 0.95, 2)

    monkeypatch.setattr(analysis, "analyze", fake_analyze)
    original_image = image_bytes()
    created = client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", original_image, "image/png")},
        headers=AUTH_HEADERS,
    )
    assert created.status_code == 200

    response = client.get("/api/v1/analyses", headers=AUTH_HEADERS)

    assert response.status_code == 200
    [item] = response.json()
    assert item["result"]["eye_color"] == "Blue"
    assert item["image_base64"] == base64.b64encode(original_image).decode("ascii")
    assert item["filename"] == "portrait.png"
    assert item["content_type"] == "image/png"
    stored = client.app.state.analysis_db.collection.documents[0]
    assert item["id"] == str(stored["_id"])


def test_get_and_delete_analysis_removes_document_image_and_user_reference(client, monkeypatch):
    def fake_analyze(path, device):
        return ColorAnalysisResult(EyeColor.BLUE, (1, 2, 3), (4.0, 5.0, 6.0),
                                   (7.0, 8.0, 9.0), 10.0, 11.0, "Blue-01",
                                   (92, 126, 145), 12.0, "iris-segmentation", 0.95, 2)

    monkeypatch.setattr(analysis, "analyze", fake_analyze)
    original_image = image_bytes()
    assert client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", original_image, "image/png")},
        headers=AUTH_HEADERS,
    ).status_code == 200

    analysis_document = client.app.state.analysis_db.collection.documents[0]
    image_id = analysis_document["image_id"]
    analysis_id = str(analysis_document["_id"])
    fetched = client.get(f"/api/v1/analyses/{analysis_id}", headers=AUTH_HEADERS)
    assert fetched.status_code == 200
    assert fetched.json()["id"] == analysis_id
    assert fetched.json()["image_base64"] == base64.b64encode(original_image).decode("ascii")

    deleted = client.delete(f"/api/v1/analyses/{analysis_id}", headers=AUTH_HEADERS)
    assert deleted.status_code == 204
    assert client.app.state.analysis_db.collection.documents == []
    assert image_id not in client.app.state.gridfs.files
    assert client.app.state.users_db.collection.documents[0]["analyses"] == []
    assert client.get(f"/api/v1/analyses/{analysis_id}", headers=AUTH_HEADERS).status_code == 404
    assert client.delete(f"/api/v1/analyses/{analysis_id}", headers=AUTH_HEADERS).status_code == 404


def test_analysis_get_and_delete_are_owner_scoped(client, monkeypatch):
    def fake_analyze(path, device):
        return ColorAnalysisResult(EyeColor.BLUE, (1, 2, 3), (4.0, 5.0, 6.0),
                                   (7.0, 8.0, 9.0), 10.0, 11.0, "Blue-01",
                                   (92, 126, 145), 12.0, "iris-segmentation", 0.95, 2)

    monkeypatch.setattr(analysis, "analyze", fake_analyze)
    assert client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", image_bytes(), "image/png")},
        headers=AUTH_HEADERS,
    ).status_code == 200
    analysis_id = str(client.app.state.analysis_db.collection.documents[0]["_id"])
    as_user(monkeypatch, "app-user", sub="different-user")

    assert client.get(f"/api/v1/analyses/{analysis_id}", headers=AUTH_HEADERS).status_code == 404
    assert client.delete(f"/api/v1/analyses/{analysis_id}", headers=AUTH_HEADERS).status_code == 404
    assert len(client.app.state.analysis_db.collection.documents) == 1


def test_analysis_history_requires_authentication(client):
    assert client.get("/api/v1/analyses").status_code == 401
    assert client.get(f"/api/v1/analyses/{ObjectId()}").status_code == 401
    assert client.delete(f"/api/v1/analyses/{ObjectId()}").status_code == 401


def test_reference_colors_requires_authentication(client):
    assert client.get("/api/v1/reference-colors").status_code == 401


def test_invalid_token_returns_401(client, monkeypatch):
    def reject_token(_authorization):
        raise jwt_middleware.TokenError(401, "Invalid token")

    monkeypatch.setattr(jwt_middleware, "_validate_bearer_token", reject_token)
    response = client.get("/api/v1/reference-colors", headers=AUTH_HEADERS)

    assert response.status_code == 401


def test_missing_required_role_returns_403(client, monkeypatch):
    def reject_role(_authorization):
        raise jwt_middleware.TokenError(403, "Insufficient role")

    monkeypatch.setattr(jwt_middleware, "_validate_bearer_token", reject_role)
    response = client.get("/api/v1/analyses", headers=AUTH_HEADERS)

    assert response.status_code == 403


def test_unauthenticated_upload_is_not_moderated(client, monkeypatch):
    def must_not_inspect(_image):
        pytest.fail("Unauthenticated uploads must not be sent to pAIguard")

    monkeypatch.setattr(client.app.state.moderation_guard, "inspect", must_not_inspect)
    response = client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", image_bytes(), "image/png")},
    )

    assert response.status_code == 401


def test_invalid_token_upload_returns_401(client, monkeypatch):
    def reject_token(_authorization):
        raise jwt_middleware.TokenError(401, "Invalid token")

    monkeypatch.setattr(jwt_middleware, "_validate_bearer_token", reject_token)
    response = client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", image_bytes(), "image/png")},
        headers=AUTH_HEADERS,
    )
    assert response.status_code == 401


def test_analysis_storage_failure_cleans_up_gridfs_and_document(client, monkeypatch):
    def fake_analyze(path, device):
        return ColorAnalysisResult(EyeColor.BLUE, (1, 2, 3), (4.0, 5.0, 6.0),
                                   (7.0, 8.0, 9.0), 10.0, 11.0, "Blue-01",
                                   (92, 126, 145), 12.0, "iris-segmentation", 0.95, 2)

    monkeypatch.setattr(analysis, "analyze", fake_analyze)
    monkeypatch.setattr(client.app.state.users_db, "add_analysis_id", lambda *args: (_ for _ in ()).throw(RuntimeError("write failed")))
    response = client.post(
        "/api/v1/analyses",
        files={"image": ("portrait.png", image_bytes(), "image/png")},
        headers=AUTH_HEADERS,
    )
    assert response.status_code == 503
    assert client.app.state.analysis_db.collection.documents == []
    assert client.app.state.gridfs.files == {}


def test_invalid_and_oversized_uploads(client, monkeypatch):
    assert client.post("/api/v1/analyses", files={"image": ("x.png", b"invalid", "image/png")}, headers=AUTH_HEADERS).status_code == 415
    assert client.post("/api/v1/analyses", files={"image": ("x.gif", image_bytes("GIF"), "image/gif")}, headers=AUTH_HEADERS).status_code == 415
    monkeypatch.setattr(analysis, "MAX_UPLOAD_BYTES", 4)
    assert client.post("/api/v1/analyses", files={"image": ("x.png", b"12345", "image/png")}, headers=AUTH_HEADERS).status_code == 413


def test_detection_failure_and_missing_model(client, monkeypatch, tmp_path):
    def no_iris(*args, **kwargs):
        raise EyeColorDetectionError("No iris detected")

    monkeypatch.setattr(analysis, "analyze", no_iris)
    files = {"image": ("x.png", image_bytes(), "image/png")}
    assert client.post("/api/v1/analyses", files=files, headers=AUTH_HEADERS).status_code == 422
    monkeypatch.setenv("IRISLAB_MODEL_PATH", str(tmp_path / "missing"))
    assert client.post("/api/v1/analyses", files=files).status_code == 503


def test_moderation_runs_before_analysis(client, monkeypatch):
    def must_not_run(*args, **kwargs):
        pytest.fail("IrisLab must not analyze a rejected image")

    monkeypatch.setattr(analysis, "analyze", must_not_run)
    files = {"image": ("x.png", image_bytes(), "image/png")}

    client.app.state.moderation_guard = fake_guard(0.9, 0.1)
    blocked = client.post("/api/v1/analyses", files=files, headers=AUTH_HEADERS)
    assert blocked.status_code == 422
    assert "block" in blocked.json()["detail"]
    assert "nsfw" in blocked.json()["detail"]

    client.app.state.moderation_guard = fake_guard(0.1, 0.6)
    review = client.post("/api/v1/analyses", files=files, headers=AUTH_HEADERS)
    assert review.status_code == 422
    assert "review" in review.json()["detail"]
    assert "violence" in review.json()["detail"]


def test_missing_paiguard_models(client, monkeypatch, tmp_path):
    monkeypatch.setenv("PAIGUARD_MODEL_DIR", str(tmp_path / "missing"))
    client.app.state.moderation_guard = PaiGuard(
        rules=[PaiNsfwDetection(), PaiViolenceDetection()]
    )
    files = {"image": ("x.png", image_bytes(), "image/png")}
    response = client.post("/api/v1/analyses", files=files, headers=AUTH_HEADERS)
    assert response.status_code == 503
    assert response.json()["detail"] == "pAIguard models are unavailable"


# ---------------------------------------------------------------------------
# User management
# ---------------------------------------------------------------------------
class FakeUserDirectory:
    def __init__(self):
        self.users = {"iris-admin": "u-admin", "bob": "u-bob"}
        self.deleted_by = None

    def list_users(self):
        return [{"id": uid, "username": name, "enabled": True, "roles": ["app-user"]} for name, uid in self.users.items()]

    def create_user(self, username, password):
        username = username.strip().lower()
        if " " in username or len(password) < 12:
            raise KeycloakError("Invalid username or password", 400)
        if username in self.users:
            raise KeycloakError(f"User '{username}' already exists", 409)
        self.users[username] = f"u-{username}"
        return {"id": self.users[username], "username": username}

    def delete_user(self, username, acting_user_id=None):
        if username not in self.users:
            raise KeycloakError(f"User '{username}' was not found", 404)
        if self.users[username] == acting_user_id:
            raise KeycloakError("You cannot delete your own account", 409)
        self.deleted_by = acting_user_id
        return {"id": self.users.pop(username), "username": username}


def as_user(monkeypatch, *roles, sub="u-admin"):
    claims = {"sub": sub, "realm_access": {"roles": list(roles)}}
    monkeypatch.setattr(jwt_middleware, "_validate_bearer_token", lambda _authorization: claims)


@pytest.fixture
def directory(client):
    fake = FakeUserDirectory()
    client.app.dependency_overrides[get_user_service] = lambda: fake
    yield fake
    client.app.dependency_overrides.clear()


def test_admin_can_list_create_and_delete_users(client, directory, monkeypatch):
    as_user(monkeypatch, "app-admin", "app-user")

    listed = client.get("/api/v1/users", headers=AUTH_HEADERS)
    assert listed.status_code == 200
    assert {u["username"] for u in listed.json()} == {"iris-admin", "bob"}

    created = client.post("/api/v1/users", json={"username": "Carol", "password": "x" * 12}, headers=AUTH_HEADERS)
    assert created.status_code == 201
    assert created.json() == {"id": "u-carol", "username": "carol"}
    assert "password" not in created.text

    deleted = client.delete("/api/v1/users/bob", headers=AUTH_HEADERS)
    assert deleted.status_code == 200
    assert directory.deleted_by == "u-admin"


def test_user_management_error_codes(client, directory, monkeypatch):
    as_user(monkeypatch, "app-admin")
    create = lambda body: client.post("/api/v1/users", json=body, headers=AUTH_HEADERS).status_code

    assert create({"username": "a b", "password": "x" * 12}) == 400
    assert create({"username": "dave", "password": "short"}) == 400
    assert create({"username": "bob", "password": "x" * 12}) == 409
    assert client.delete("/api/v1/users/ghost", headers=AUTH_HEADERS).status_code == 404
    assert client.delete("/api/v1/users/iris-admin", headers=AUTH_HEADERS).status_code == 409


def test_standard_user_cannot_manage_users(client, directory, monkeypatch):
    as_user(monkeypatch, "app-user", sub="u-bob")
    assert client.get("/api/v1/users", headers=AUTH_HEADERS).status_code == 403
    assert client.post("/api/v1/users", json={"username": "eve", "password": "x" * 12}, headers=AUTH_HEADERS).status_code == 403
    assert client.delete("/api/v1/users/iris-admin", headers=AUTH_HEADERS).status_code == 403
    assert "iris-admin" in directory.users


def test_user_management_requires_authentication(client, directory):
    assert client.get("/api/v1/users").status_code == 401
    assert client.post("/api/v1/users", json={"username": "eve", "password": "x" * 12}).status_code == 401
    assert client.delete("/api/v1/users/bob").status_code == 401


def test_user_management_unavailable_without_configuration(client, monkeypatch):
    as_user(monkeypatch, "app-admin")
    assert client.app.state.keycloak_client is None
    assert client.get("/api/v1/users", headers=AUTH_HEADERS).status_code == 503


def test_keycloak_failure_returns_503(client, directory, monkeypatch):
    as_user(monkeypatch, "app-admin")

    def broken():
        raise KeycloakError("Keycloak is unreachable: refused")

    monkeypatch.setattr(directory, "list_users", broken)
    response = client.get("/api/v1/users", headers=AUTH_HEADERS)
    assert response.status_code == 503
    assert response.json() == {"detail": "User management is unavailable"}
