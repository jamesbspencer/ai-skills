#!/usr/bin/env python3
"""
test_openwebui_kb.py - Unit test suite for openwebui_kb.py
"""

import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "skills" / "openwebui-knowledge" / "scripts"))

import openwebui_kb


class TestOpenWebUIKB(unittest.TestCase):
    def setUp(self):
        self.base_url = "http://testserver:3000"
        self.api_key = "sk-test-token-12345"

    def test_encode_multipart(self):
        fields = {"user": "tester"}
        files = [("file", 'sample "doc"\r\n.txt', b"sample content", "text/plain")]
        content_type, body = openwebui_kb._encode_multipart(fields, files)

        self.assertIn("multipart/form-data; boundary=", content_type)
        self.assertIn(b'name="user"', body)
        self.assertIn(b"tester", body)
        # Should strip \r and \n from filename header
        self.assertNotIn(b"\r\n.txt", body.split(b"\r\n\r\n")[0])
        self.assertIn(b"sample content", body)

    def test_validate_id_success_and_traversal(self):
        self.assertEqual(openwebui_kb._validate_id("valid-id_123"), "valid-id_123")
        with self.assertRaises(SystemExit):
            openwebui_kb._validate_id("../traversal/path")
        with self.assertRaises(SystemExit):
            openwebui_kb._validate_id("id with spaces")
        with self.assertRaises(SystemExit):
            openwebui_kb._validate_id("")

    def test_url_scheme_validation(self):
        parser = openwebui_kb.build_parser()
        args = parser.parse_args(["--url", "file:///etc/passwd", "--api-key", self.api_key, "list"])
        with self.assertRaises(SystemExit):
            openwebui_kb._get_config(args)

    def test_missing_api_key(self):
        parser = openwebui_kb.build_parser()
        args = parser.parse_args(["--url", self.base_url, "list"])
        with patch.dict(os.environ, {}, clear=True):
            with self.assertRaises(SystemExit):
                openwebui_kb._get_config(args)

    def test_safe_redirect_handler(self):
        handler = openwebui_kb.SafeRedirectHandler()
        req = openwebui_kb.urllib.request.Request(
            "http://example.com/api",
            headers={"Authorization": "Bearer secret-token", "Accept": "application/json"},
        )
        # Cross origin redirect: Authorization should be stripped
        new_req = handler.redirect_request(req, None, 302, "Found", {}, "http://other-domain.com/storage")
        self.assertIsNotNone(new_req)
        self.assertNotIn("Authorization", new_req.headers)

        # Same origin redirect: Authorization should be preserved
        same_origin_req = handler.redirect_request(req, None, 302, "Found", {}, "http://example.com/api/v2")
        self.assertIsNotNone(same_origin_req)
        self.assertIn("Authorization", same_origin_req.headers)

    @patch("openwebui_kb._opener.open")
    def test_list_command(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps([
            {
                "id": "kb-101",
                "name": "Docs",
                "description": "System Documentation",
                "files": [{"id": "f-1"}, {"id": "f-2"}],
            }
        ]).encode("utf-8")
        mock_resp.status = 200
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args(["--url", self.base_url, "--api-key", self.api_key, "list"])

        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("kb-101", output)
            self.assertIn("Docs", output)
            self.assertIn("System Documentation", output)

    @patch("openwebui_kb._opener.open")
    def test_show_command(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({
            "id": "kb-101",
            "name": "Docs",
            "description": "System Documentation",
            "files": [{"id": "f-1", "meta": {"name": "readme.md", "size": 1200}}],
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args(["--url", self.base_url, "--api-key", self.api_key, "show", "kb-101"])

        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("Knowledge Base Details", output)
            self.assertIn("readme.md", output)
            self.assertIn("1200 bytes", output)

    @patch("openwebui_kb._opener.open")
    def test_create_command(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({
            "id": "new-kb-999",
            "name": "Playbooks",
            "description": "Operational Runbooks",
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "create",
            "--name", "Playbooks",
            "--description", "Operational Runbooks",
        ])

        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("new-kb-999", output)
            self.assertIn("Playbooks", output)

    @patch("openwebui_kb._opener.open")
    def test_update_command(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({
            "id": "kb-101",
            "name": "Docs V2",
            "description": "Updated",
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "update", "kb-101",
            "--name", "Docs V2",
        ])

        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("Updated knowledge base", output)
            self.assertIn("Docs V2", output)

    @patch("openwebui_kb._opener.open")
    def test_delete_command(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({"status": "deleted"}).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        # Without --confirm, should exit 1
        args_unconfirmed = parser.parse_args(["--url", self.base_url, "--api-key", self.api_key, "delete", "kb-101"])
        with self.assertRaises(SystemExit):
            args_unconfirmed.func(args_unconfirmed)

        # With --confirm
        args_confirmed = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "delete", "kb-101",
            "--confirm",
        ])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args_confirmed.func(args_confirmed)
            output = fake_out.getvalue()
            self.assertIn("Successfully deleted knowledge base kb-101", output)

    @patch("openwebui_kb._opener.open")
    def test_upload_command(self, mock_urlopen):
        # 1st call: /api/v1/files/ -> returns file id
        # 2nd call: /api/v1/knowledge/{id}/file/add -> returns success
        resp1 = MagicMock()
        resp1.read.return_value = json.dumps({"id": "file-xyz-789"}).encode("utf-8")
        resp2 = MagicMock()
        resp2.read.return_value = json.dumps({"status": "linked"}).encode("utf-8")
        mock_urlopen.return_value.__enter__.side_effect = [resp1, resp2]

        with tempfile.NamedTemporaryFile("w+", suffix=".md", delete=False) as f:
            f.write("# Hello World")
            temp_path = f.name

        try:
            parser = openwebui_kb.build_parser()
            args = parser.parse_args([
                "--url", self.base_url,
                "--api-key", self.api_key,
                "upload", "kb-101",
                temp_path,
            ])
            with patch("sys.stdout", new=io.StringIO()) as fake_out:
                args.func(args)
                output = fake_out.getvalue()
                self.assertIn("File ID: file-xyz-789", output)
        finally:
            os.remove(temp_path)

    @patch("openwebui_kb._opener.open")
    def test_add_text_command(self, mock_urlopen):
        resp1 = MagicMock()
        resp1.read.return_value = json.dumps({"id": "file-text-456"}).encode("utf-8")
        resp2 = MagicMock()
        resp2.read.return_value = json.dumps({"status": "linked"}).encode("utf-8")
        mock_urlopen.return_value.__enter__.side_effect = [resp1, resp2]

        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "add-text", "kb-101",
            "--title", "notes.md",
            "--content", "Sample note content",
        ])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("File ID: file-text-456", output)

    @patch("openwebui_kb._opener.open")
    def test_remove_file_command(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({"status": "removed"}).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "remove-file", "kb-101", "file-xyz",
        ])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("Removed file 'file-xyz' from knowledge base 'kb-101'", output)

    @patch("openwebui_kb._opener.open")
    def test_query_command_with_robust_metadatas(self, mock_urlopen):
        # Test defensive distance formatting and metadata None handling
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({
            "documents": [["Authentication is handled via JWT tokens.", "Secondary chunk"]],
            "distances": [[0.15, None]],
            "metadatas": [[{"name": "auth.md"}, None]],
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "query", "kb-101", "authentication",
        ])

        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("Search Results", output)
            self.assertIn("auth.md", output)
            self.assertIn("Chunk #2", output)
            self.assertIn("Authentication is handled via JWT tokens.", output)

    def test_validate_id_rejects_trailing_newline(self):
        with self.assertRaises(SystemExit):
            openwebui_kb._validate_id("kb-101\n", "Knowledge Base ID")

    def test_safe_redirect_handler_blocks_https_downgrade(self):
        handler = openwebui_kb.SafeRedirectHandler()
        req = openwebui_kb.urllib.request.Request(
            "https://openwebui.example.com/api/v1/knowledge/",
            headers={"Authorization": "Bearer secret"},
        )
        with self.assertRaises(openwebui_kb.urllib.error.HTTPError) as ctx:
            handler.redirect_request(
                req, None, 307, "Temporary Redirect", {}, "http://openwebui.example.com/api/v2/knowledge/"
            )
        ctx.exception.close()

    @patch("openwebui_kb._opener.open")
    def test_list_json_empty_returns_empty_array(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps([]).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args(["--url", self.base_url, "--api-key", self.api_key, "--json", "list"])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            self.assertEqual(json.loads(fake_out.getvalue()), [])

    @patch("openwebui_kb._opener.open")
    def test_show_handles_null_files(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({
            "id": "kb-101",
            "name": "Null Files KB",
            "description": None,
            "files": None,
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp

        parser = openwebui_kb.build_parser()
        args = parser.parse_args(["--url", self.base_url, "--api-key", self.api_key, "show", "kb-101"])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            output = fake_out.getvalue()
            self.assertIn("Attached Files (0):", output)
            self.assertNotIn("Description: None", output)

    @patch("openwebui_kb._opener.open")
    def test_add_text_json_clean_stdout(self, mock_urlopen):
        r1 = MagicMock()
        r1.read.return_value = json.dumps({"id": "file-json-1"}).encode("utf-8")
        r2 = MagicMock()
        r2.read.return_value = json.dumps({"status": "ok", "file_id": "file-json-1"}).encode("utf-8")
        mock_urlopen.return_value.__enter__.side_effect = [r1, r2]

        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "--json",
            "add-text", "kb-101",
            "--title", "json.md",
            "--content", "hello",
        ])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            parsed = json.loads(fake_out.getvalue())
            self.assertEqual(parsed["file_id"], "file-json-1")

    def test_load_env_filters_keys_and_preserves_existing(self):
        with tempfile.TemporaryDirectory() as tmp_home:
            env_file = Path(tmp_home) / ".env"
            env_file.write_text(
                'export OPENWEBUI_URL="https://ow.example.com"\n'
                "OPENWEBUI_API_KEY='from-file'\n"
                "UNRELATED_KEY=should-not-load\n",
                encoding="utf-8",
            )
            env_file.chmod(0o600)
            with patch.object(openwebui_kb.Path, "home", return_value=Path(tmp_home)):
                with patch.dict(os.environ, {"OPENWEBUI_API_KEY": "already-set"}, clear=True):
                    openwebui_kb._load_env()
                    self.assertEqual(os.environ.get("OPENWEBUI_URL"), "https://ow.example.com")
                    self.assertEqual(os.environ.get("OPENWEBUI_API_KEY"), "already-set")
                    self.assertNotIn("UNRELATED_KEY", os.environ)

    @patch("openwebui_kb._opener.open")
    def test_attach_file_failure_reports_orphan(self, mock_urlopen):
        mock_urlopen.side_effect = openwebui_kb.urllib.error.URLError("connection refused")
        with patch("sys.stderr", new=io.StringIO()) as fake_err:
            with self.assertRaises(SystemExit):
                openwebui_kb._attach_file(self.base_url, self.api_key, "kb-101", "file-orphan-1", 10)
            self.assertIn("file-orphan-1", fake_err.getvalue())

    def test_update_rejects_empty_name(self):
        parser = openwebui_kb.build_parser()
        for bad_name in ("", "   "):
            with self.subTest(name=bad_name):
                args = parser.parse_args([
                    "--url", self.base_url,
                    "--api-key", self.api_key,
                    "update", "kb-101",
                    "--name", bad_name,
                ])
                with self.assertRaises(SystemExit):
                    args.func(args)

    def test_query_rejects_non_positive_k(self):
        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "query", "kb-101", "hello", "-k", "0",
        ])
        with self.assertRaises(SystemExit):
            args.func(args)

    @patch("openwebui_kb._opener.open")
    def test_query_empty_results(self, mock_urlopen):
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps({"documents": [[]]}).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_resp
        parser = openwebui_kb.build_parser()
        args = parser.parse_args([
            "--url", self.base_url,
            "--api-key", self.api_key,
            "query", "kb-101", "nothing",
        ])
        with patch("sys.stdout", new=io.StringIO()) as fake_out:
            args.func(args)
            self.assertIn("No matching documents found", fake_out.getvalue())

    def test_upload_enforces_max_file_size(self):
        with tempfile.NamedTemporaryFile("wb", suffix=".txt", delete=False) as f:
            f.write(b"x" * 16)
            temp_path = f.name
        try:
            parser = openwebui_kb.build_parser()
            args = parser.parse_args([
                "--url", self.base_url,
                "--api-key", self.api_key,
                "upload", "kb-101",
                temp_path,
            ])
            with patch.object(openwebui_kb, "MAX_FILE_SIZE_BYTES", 8):
                with self.assertRaises(SystemExit):
                    args.func(args)
        finally:
            os.remove(temp_path)


if __name__ == "__main__":
    unittest.main()
