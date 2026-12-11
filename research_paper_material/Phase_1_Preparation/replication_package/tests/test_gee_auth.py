"""Unit tests for GEE auth — verifies JSON env var path is used on Cloud Run."""
import json
import sys
import unittest.mock as mock
sys.path.insert(0, ".")


FAKE_SA = {
    "type": "service_account",
    "project_id": "agrosense-495406",
    "private_key_id": "abc123",
    "private_key": "-----BEGIN RSA PRIVATE KEY-----\nMIIEowIBAAKCAQEA\n-----END RSA PRIVATE KEY-----\n",
    "client_email": "agrosense-gee@agrosense-495406.iam.gserviceaccount.com",
    "client_id": "123456",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
}


def test_json_env_var_calls_from_service_account_info():
    """When GEE_SERVICE_ACCOUNT_JSON is set, use from_service_account_info."""
    import app.services.gee_auth as gee_mod

    gee_mod._initialized = False

    with mock.patch("app.core.config.settings.GEE_SERVICE_ACCOUNT_JSON",
                    json.dumps(FAKE_SA)):
        with mock.patch("google.oauth2.service_account.Credentials"
                        ".from_service_account_info") as mock_info:
            with mock.patch("google.oauth2.service_account.Credentials"
                            ".from_service_account_file") as mock_file:
                with mock.patch("ee.Initialize"):
                    mock_info.return_value = mock.MagicMock()
                    gee_mod.init_gee()
                    mock_info.assert_called_once()
                    mock_file.assert_not_called()
    gee_mod._initialized = False


def test_file_path_used_when_no_json_env_var():
    """When GEE_SERVICE_ACCOUNT_JSON is empty, fall back to file path."""
    import app.services.gee_auth as gee_mod

    gee_mod._initialized = False

    with mock.patch("app.core.config.settings.GEE_SERVICE_ACCOUNT_JSON", ""):
        with mock.patch("google.oauth2.service_account.Credentials"
                        ".from_service_account_file") as mock_file:
            with mock.patch("ee.Initialize"):
                mock_file.return_value = mock.MagicMock()
                gee_mod.init_gee()
                mock_file.assert_called_once()
    gee_mod._initialized = False
