#!/usr/bin/env python3
"""
openwebui_kb.py - Open WebUI Knowledge Base CLI & API Client

Manage, upload, query, and search Open WebUI Knowledge Bases (RAG Document Collections)
using the Open WebUI REST API without external dependencies.
"""

from __future__ import annotations

import argparse
import http.client
import json
import mimetypes
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

MAX_FILE_SIZE_BYTES = 50 * 1024 * 1024      # 50 MB
MAX_TEXT_SIZE_BYTES = 10 * 1024 * 1024      # 10 MB
MAX_RESPONSE_SIZE_BYTES = 20 * 1024 * 1024  # 20 MB
MAX_ERROR_BODY_BYTES = 64 * 1024            # 64 KB
_ALLOWED_ENV_KEYS = ("OPENWEBUI_URL", "OPENWEBUI_API_KEY", "OPENWEBUI_TIMEOUT")


class SafeRedirectHandler(urllib.request.HTTPRedirectHandler):
    """Prevent Bearer token leakage and HTTPS->HTTP downgrade on redirects."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        new_req = super().redirect_request(req, fp, code, msg, headers, newurl)
        if new_req is not None:
            orig = urllib.parse.urlparse(req.full_url)
            dest = urllib.parse.urlparse(new_req.full_url)
            if orig.scheme == "https" and dest.scheme == "http":
                raise urllib.error.HTTPError(
                    req.full_url,
                    code,
                    "Refusing insecure HTTPS -> HTTP redirect",
                    headers,
                    fp,
                )
            if (orig.scheme, orig.netloc) != (dest.scheme, dest.netloc):
                new_req.headers.pop("Authorization", None)
                new_req.unredirected_hdrs.pop("Authorization", None)
        return new_req


_opener = urllib.request.build_opener(SafeRedirectHandler())


def _validate_id(identifier: str, field_name: str = "ID") -> str:
    """Ensure identifier matches safe alphanumeric/UUID pattern and prevent path traversal."""
    if not identifier or not re.fullmatch(r"[a-zA-Z0-9_-]+", identifier):
        print(
            f"Error: Invalid {field_name} '{identifier}'. Must contain only alphanumeric characters, hyphens, and underscores.",
            file=sys.stderr,
        )
        sys.exit(1)
    return urllib.parse.quote(identifier, safe="")


def _load_env() -> None:
    """Load OPENWEBUI_* variables from ~/.env safely."""
    env_path = Path.home() / ".env"
    if not env_path.is_file():
        return
    try:
        mode = env_path.stat().st_mode
        if mode & 0o077:
            print(
                f"Warning: {env_path} is readable by group/others (mode {oct(mode & 0o777)}). "
                "Consider running chmod 600 ~/.env.",
                file=sys.stderr,
            )
        for line in env_path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line.startswith("export "):
                line = line[len("export ") :].strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                k = k.strip()
                v = v.strip()
                if len(v) >= 2 and v[0] == v[-1] and v[0] in ("'", '"'):
                    v = v[1:-1]
                if k not in os.environ and k in _ALLOWED_ENV_KEYS:
                    os.environ[k] = v
    except (OSError, UnicodeDecodeError) as e:
        print(f"Warning: Failed to read {env_path}: {e}", file=sys.stderr)


def _get_config(args: argparse.Namespace) -> tuple[str, str, int]:
    """Retrieve base URL, API key, and timeout from CLI args or environment with strict validation."""
    url = args.url or os.environ.get("OPENWEBUI_URL", "http://localhost:3000")
    key = args.api_key or os.environ.get("OPENWEBUI_API_KEY", "")

    if args.api_key:
        print(
            "Warning: Passing API keys via CLI arguments exposes secrets in process listings. "
            "Use the OPENWEBUI_API_KEY environment variable instead.",
            file=sys.stderr,
        )

    if not key:
        print("Error: Open WebUI API key is required.", file=sys.stderr)
        print("Set OPENWEBUI_API_KEY env variable or pass --api-key.", file=sys.stderr)
        sys.exit(1)

    parsed = urllib.parse.urlparse(url)
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        print(f"Error: Invalid Open WebUI URL '{url}'. Scheme must be http:// or https://.", file=sys.stderr)
        sys.exit(1)
    if parsed.username or parsed.password or parsed.query or parsed.fragment:
        print(
            "Error: Open WebUI URL must not contain embedded credentials, query strings, or fragments.",
            file=sys.stderr,
        )
        sys.exit(1)
    if parsed.scheme == "http" and parsed.hostname not in ("localhost", "127.0.0.1", "::1"):
        print(
            f"Warning: Sending API key over plaintext HTTP to remote host '{parsed.hostname}'. Prefer https://.",
            file=sys.stderr,
        )

    timeout = getattr(args, "timeout", None)
    if timeout is None:
        try:
            timeout = int(os.environ.get("OPENWEBUI_TIMEOUT", "60"))
        except ValueError:
            timeout = 60
    if timeout <= 0:
        print(f"Error: Timeout must be a positive integer (got {timeout}).", file=sys.stderr)
        sys.exit(1)

    return url.rstrip("/"), key, timeout


def _api_request(
    base_url: str,
    api_key: str,
    endpoint: str,
    method: str = "GET",
    data: dict | bytes | bytearray | None = None,
    headers: dict[str, str] | None = None,
    timeout: int = 60,
    exit_on_error: bool = True,
) -> dict | list:
    """Execute an HTTP request against the Open WebUI REST API with proper error and timeout handling."""
    req_headers = {
        "Authorization": f"Bearer {api_key}",
        "Accept": "application/json",
    }
    if headers:
        req_headers.update(headers)

    body_bytes = None
    if isinstance(data, dict):
        req_headers.setdefault("Content-Type", "application/json")
        body_bytes = json.dumps(data).encode("utf-8")
    elif isinstance(data, (bytes, bytearray)):
        body_bytes = data

    url = f"{base_url}{endpoint}"
    req = urllib.request.Request(url, data=body_bytes, headers=req_headers, method=method)

    try:
        with _opener.open(req, timeout=timeout) as resp:
            raw = resp.read(MAX_RESPONSE_SIZE_BYTES + 1)
            if len(raw) > MAX_RESPONSE_SIZE_BYTES:
                print(
                    f"Error: Response from {method} {endpoint} exceeded {MAX_RESPONSE_SIZE_BYTES} bytes.",
                    file=sys.stderr,
                )
                sys.exit(1)
            resp_body = raw.decode("utf-8", errors="replace")
            if not resp_body.strip():
                return {}
            try:
                return json.loads(resp_body)
            except json.JSONDecodeError:
                return {"raw_response": resp_body}
    except urllib.error.HTTPError as e:
        try:
            err_body = e.read(MAX_ERROR_BODY_BYTES).decode("utf-8", errors="replace")
        finally:
            e.close()
        print(f"HTTP Error {e.code} on {method} {endpoint}: {err_body}", file=sys.stderr)
        if exit_on_error:
            sys.exit(1)
        raise
    except urllib.error.URLError as e:
        print(f"Connection Error contacting {url}: {e.reason}", file=sys.stderr)
        if exit_on_error:
            sys.exit(1)
        raise
    except TimeoutError:
        print(f"Timeout Error: Request to {url} timed out after {timeout} seconds.", file=sys.stderr)
        if exit_on_error:
            sys.exit(1)
        raise
    except http.client.HTTPException as e:
        print(f"HTTP Protocol Error contacting {url}: {e}", file=sys.stderr)
        if exit_on_error:
            sys.exit(1)
        raise


def _encode_multipart(fields: dict[str, str], files: list[tuple[str, str, bytes, str]]) -> tuple[str, bytearray]:
    """Encode multipart form data with sanitized headers to prevent CRLF injection."""
    boundary = f"----OpenWebUIBoundary{uuid.uuid4().hex}"
    body = bytearray()
    for key, value in fields.items():
        clean_key = re.sub(r'[\r\n"]', "", key)
        body.extend(f"--{boundary}\r\n".encode("utf-8"))
        body.extend(f'Content-Disposition: form-data; name="{clean_key}"\r\n\r\n'.encode("utf-8"))
        body.extend(str(value).encode("utf-8"))
        body.extend(b"\r\n")

    for field_name, filename, content, mime_type in files:
        clean_field = re.sub(r'[\r\n"]', "", field_name)
        clean_filename = re.sub(r'[\r\n"]', "", Path(filename).name)
        clean_mime = re.sub(r'[\r\n"]', "", mime_type)
        body.extend(f"--{boundary}\r\n".encode("utf-8"))
        body.extend(f'Content-Disposition: form-data; name="{clean_field}"; filename="{clean_filename}"\r\n'.encode("utf-8"))
        body.extend(f"Content-Type: {clean_mime}\r\n\r\n".encode("utf-8"))
        body.extend(content)
        body.extend(b"\r\n")

    body.extend(f"--{boundary}--\r\n".encode("utf-8"))
    content_type = f"multipart/form-data; boundary={boundary}"
    return content_type, body


def _require_dict(res: object, context: str) -> dict:
    """Ensure API response is a JSON object."""
    if not isinstance(res, dict):
        print(f"Error: Unexpected response format from {context}: expected JSON object, got {type(res).__name__}.", file=sys.stderr)
        sys.exit(1)
    return res


def cmd_list(args: argparse.Namespace) -> None:
    """List all knowledge bases."""
    base_url, api_key, timeout = _get_config(args)
    res = _api_request(base_url, api_key, "/api/v1/knowledge/", timeout=timeout)
    if isinstance(res, dict):
        items = res.get("items")
        res = items if isinstance(items, list) else []
    elif not isinstance(res, list):
        res = []

    if args.json:
        print(json.dumps(res, indent=2))
        return

    if not res:
        print("No knowledge bases found.")
        return

    print(f"{'ID':<38} {'NAME':<30} {'FILES':<8} {'DESCRIPTION'}")
    print("-" * 100)
    for kb in res:
        if not isinstance(kb, dict):
            continue
        kb_id = kb.get("id", "")
        name = (kb.get("name") or "Unnamed")[:28]
        desc = (kb.get("description") or "")[:40]
        files = kb.get("files")
        files_count = len(files) if isinstance(files, list) else 0
        print(f"{kb_id:<38} {name:<30} {files_count:<8} {desc}")


def cmd_show(args: argparse.Namespace) -> None:
    """Show details of a specific knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")
    kb = _require_dict(
        _api_request(base_url, api_key, f"/api/v1/knowledge/{clean_id}", timeout=timeout),
        f"GET /api/v1/knowledge/{clean_id}",
    )

    if args.json:
        print(json.dumps(kb, indent=2))
        return

    print("=== Knowledge Base Details ===")
    print(f"ID:          {kb.get('id')}")
    print(f"Name:        {kb.get('name')}")
    print(f"Description: {kb.get('description') or ''}")
    print(f"Created At:  {kb.get('created_at', '')}")
    print(f"Updated At:  {kb.get('updated_at', '')}")

    raw_files = kb.get("files")
    files = raw_files if isinstance(raw_files, list) else []
    print(f"\nAttached Files ({len(files)}):")
    if files:
        for f in files:
            if not isinstance(f, dict):
                continue
            f_id = f.get("id", "")
            meta = f.get("meta", {}) if isinstance(f.get("meta"), dict) else {}
            name = meta.get("name") or f.get("filename") or "Unknown"
            size = meta.get("size")
            size_str = f" ({size} bytes)" if size else ""
            print(f"  - [{f_id}] {name}{size_str}")
    else:
        print("  (No files attached)")


def cmd_create(args: argparse.Namespace) -> None:
    """Create a new knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    payload = {
        "name": args.name,
        "description": args.description or "",
    }
    kb = _require_dict(
        _api_request(base_url, api_key, "/api/v1/knowledge/create", method="POST", data=payload, timeout=timeout),
        "POST /api/v1/knowledge/create",
    )
    if args.json:
        print(json.dumps(kb, indent=2))
    else:
        print(f"✅ Created knowledge base '{kb.get('name')}' with ID: {kb.get('id')}")


def cmd_update(args: argparse.Namespace) -> None:
    """Update name or description of a knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")
    payload = {}
    if args.name is not None:
        if not args.name.strip():
            print("Error: --name cannot be empty.", file=sys.stderr)
            sys.exit(1)
        payload["name"] = args.name
    if args.description is not None:
        payload["description"] = args.description

    if not payload:
        print("Error: specify --name or --description to update.", file=sys.stderr)
        sys.exit(1)

    kb = _require_dict(
        _api_request(base_url, api_key, f"/api/v1/knowledge/{clean_id}/update", method="POST", data=payload, timeout=timeout),
        f"POST /api/v1/knowledge/{clean_id}/update",
    )
    if args.json:
        print(json.dumps(kb, indent=2))
    else:
        print(f"✅ Updated knowledge base '{kb.get('name')}' (ID: {kb.get('id')})")


def cmd_delete(args: argparse.Namespace) -> None:
    """Delete a knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")
    if not args.confirm:
        print(f"Warning: This will permanently delete knowledge base '{clean_id}'.", file=sys.stderr)
        print("Re-run with --confirm to proceed.", file=sys.stderr)
        sys.exit(1)

    res = _api_request(base_url, api_key, f"/api/v1/knowledge/{clean_id}/delete", method="DELETE", timeout=timeout)
    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"🗑️ Successfully deleted knowledge base {clean_id}")


def _upload_file_to_openwebui(base_url: str, api_key: str, filename: str, content: bytes, mime_type: str, timeout: int = 60) -> str:
    """Upload a file payload to /api/v1/files/ and return the created file ID."""
    content_type, body = _encode_multipart({}, [("file", filename, content, mime_type)])
    res = _require_dict(
        _api_request(base_url, api_key, "/api/v1/files/", method="POST", data=body, headers={"Content-Type": content_type}, timeout=timeout),
        "POST /api/v1/files/",
    )
    file_id = res.get("id")
    if not file_id:
        print(f"Error: file upload response did not include an ID: {res}", file=sys.stderr)
        sys.exit(1)
    return str(file_id)


def _attach_file(base_url: str, api_key: str, clean_id: str, file_id: str, timeout: int) -> dict | list:
    """Attach an uploaded file to a knowledge base, reporting orphaned file_id on failure."""
    add_payload = {"file_id": file_id}
    try:
        return _api_request(
            base_url,
            api_key,
            f"/api/v1/knowledge/{clean_id}/file/add",
            method="POST",
            data=add_payload,
            timeout=timeout,
            exit_on_error=False,
        )
    except (urllib.error.URLError, TimeoutError, http.client.HTTPException):
        print(
            f"Warning: File '{file_id}' was uploaded to Open WebUI but failed to attach to '{clean_id}'.",
            file=sys.stderr,
        )
        sys.exit(1)


def cmd_upload(args: argparse.Namespace) -> None:
    """Upload a local file and attach it to a knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")
    path = Path(args.file)
    if not path.is_file():
        print(f"Error: file '{args.file}' not found.", file=sys.stderr)
        sys.exit(1)

    with path.open("rb") as f:
        content = f.read(MAX_FILE_SIZE_BYTES + 1)
    if len(content) > MAX_FILE_SIZE_BYTES:
        print(f"Error: file '{path.name}' exceeds maximum allowed upload size ({MAX_FILE_SIZE_BYTES} bytes).", file=sys.stderr)
        sys.exit(1)

    mime_type, _ = mimetypes.guess_type(path.name)
    mime_type = mime_type or "text/plain"

    if not args.json:
        print(f"Uploading '{path.name}' ({len(content)} bytes)...")
    file_id = _upload_file_to_openwebui(base_url, api_key, path.name, content, mime_type, timeout=timeout)

    if not args.json:
        print(f"Attaching file [{file_id}] to knowledge base '{clean_id}'...")
    res = _attach_file(base_url, api_key, clean_id, file_id, timeout)

    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"✅ File '{path.name}' successfully uploaded and linked (File ID: {file_id})")


def cmd_add_text(args: argparse.Namespace) -> None:
    """Create a virtual text/markdown document and attach it to a knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")

    # Sanitize title to prevent path traversal and CRLF injection
    raw_title = Path(args.title).name
    title = re.sub(r'[\r\n"\\/]', "", raw_title)
    if not title:
        title = "document.md"
    if not title.endswith((".md", ".txt", ".json")):
        title += ".md"

    if args.content is not None:
        content_bytes = args.content.encode("utf-8")
    elif args.stdin:
        content_bytes = sys.stdin.buffer.read(MAX_TEXT_SIZE_BYTES + 1)
    else:
        print("Error: provide --content <text> or --stdin.", file=sys.stderr)
        sys.exit(1)

    if len(content_bytes) > MAX_TEXT_SIZE_BYTES:
        print(f"Error: text content exceeds maximum allowed size ({MAX_TEXT_SIZE_BYTES} bytes).", file=sys.stderr)
        sys.exit(1)

    mime_type = "text/markdown" if title.endswith(".md") else "text/plain"

    if not args.json:
        print(f"Uploading text document '{title}' ({len(content_bytes)} bytes)...")
    file_id = _upload_file_to_openwebui(base_url, api_key, title, content_bytes, mime_type, timeout=timeout)

    if not args.json:
        print(f"Attaching file [{file_id}] to knowledge base '{clean_id}'...")
    res = _attach_file(base_url, api_key, clean_id, file_id, timeout)

    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"✅ Text document '{title}' successfully created and linked (File ID: {file_id})")


def cmd_remove_file(args: argparse.Namespace) -> None:
    """Detach a file from a knowledge base."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")
    clean_file_id = _validate_id(args.file_id, "File ID")
    payload = {"file_id": clean_file_id}
    res = _api_request(base_url, api_key, f"/api/v1/knowledge/{clean_id}/file/remove", method="POST", data=payload, timeout=timeout)
    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"✅ Removed file '{clean_file_id}' from knowledge base '{clean_id}'")


def cmd_query(args: argparse.Namespace) -> None:
    """Query/Search a knowledge base collection using semantic vector retrieval."""
    base_url, api_key, timeout = _get_config(args)
    clean_id = _validate_id(args.id, "Knowledge Base ID")
    if args.k <= 0:
        print(f"Error: -k must be a positive integer (got {args.k}).", file=sys.stderr)
        sys.exit(1)

    # Send both collection_names (Open WebUI QueryCollectionsForm) and collection_name for compatibility
    payload = {
        "collection_names": [clean_id],
        "collection_name": clean_id,
        "query": args.query,
        "k": args.k,
    }

    res = _require_dict(
        _api_request(base_url, api_key, "/api/v1/retrieval/query/collection", method="POST", data=payload, timeout=timeout),
        "POST /api/v1/retrieval/query/collection",
    )

    if args.json:
        print(json.dumps(res, indent=2))
        return

    documents = res.get("documents", [])
    distances = res.get("distances", [])
    metadatas = res.get("metadatas", [])

    if not documents or not documents[0]:
        print(f"No matching documents found in knowledge base '{clean_id}' for query: '{args.query}'")
        return

    doc_list = documents[0] if isinstance(documents[0], list) else documents
    dist_list = distances[0] if distances and isinstance(distances[0], list) else []
    meta_list = metadatas[0] if metadatas and isinstance(metadatas[0], list) else []

    print(f"=== Search Results for '{args.query}' ({len(doc_list)} hits) ===\n")
    for i, doc in enumerate(doc_list):
        dist = ""
        if i < len(dist_list) and dist_list[i] is not None:
            try:
                dist = f"(Distance: {float(dist_list[i]):.4f})"
            except (ValueError, TypeError):
                dist = f"(Distance: {dist_list[i]})"
        meta = meta_list[i] if (i < len(meta_list) and isinstance(meta_list[i], dict)) else {}
        source = meta.get("name") or meta.get("source") or f"Chunk #{i+1}"
        print(f"--- [Hit #{i+1}] Source: {source} {dist} ---")
        print(str(doc).strip())
        print()


def build_parser() -> argparse.ArgumentParser:
    """Build the command-line argument parser."""
    parser = argparse.ArgumentParser(
        description="CLI tool to manage and query Open WebUI Knowledge Bases (RAG Document Collections)."
    )
    parser.add_argument("--url", help="Open WebUI base URL (default: $OPENWEBUI_URL or http://localhost:3000)")
    parser.add_argument("--api-key", help="Open WebUI API Key (default: $OPENWEBUI_API_KEY)")
    parser.add_argument("--timeout", type=int, help="Request timeout in seconds (default: $OPENWEBUI_TIMEOUT or 60)")
    parser.add_argument("--json", action="store_true", help="Output responses as raw JSON")

    subparsers = parser.add_subparsers(dest="command", required=True)

    # list
    sub = subparsers.add_parser("list", help="List all knowledge bases")
    sub.set_defaults(func=cmd_list)

    # show
    sub = subparsers.add_parser("show", help="Show details of a knowledge base")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.set_defaults(func=cmd_show)

    # create
    sub = subparsers.add_parser("create", help="Create a new knowledge base")
    sub.add_argument("--name", required=True, help="Knowledge base name")
    sub.add_argument("--description", help="Knowledge base description")
    sub.set_defaults(func=cmd_create)

    # update
    sub = subparsers.add_parser("update", help="Update knowledge base metadata")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.add_argument("--name", help="New knowledge base name")
    sub.add_argument("--description", help="New knowledge base description")
    sub.set_defaults(func=cmd_update)

    # delete
    sub = subparsers.add_parser("delete", help="Delete a knowledge base")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.add_argument("--confirm", action="store_true", help="Confirm deletion")
    sub.set_defaults(func=cmd_delete)

    # upload
    sub = subparsers.add_parser("upload", help="Upload a file and attach to a knowledge base")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.add_argument("file", help="Path to local file")
    sub.set_defaults(func=cmd_upload)

    # add-text
    sub = subparsers.add_parser("add-text", help="Create text/markdown document directly in a knowledge base")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.add_argument("--title", required=True, help="Document title (e.g. guide.md)")
    group = sub.add_mutually_exclusive_group(required=True)
    group.add_argument("--content", help="Raw document text")
    group.add_argument("--stdin", action="store_true", help="Read document content from stdin")
    sub.set_defaults(func=cmd_add_text)

    # remove-file
    sub = subparsers.add_parser("remove-file", help="Detach a file from a knowledge base")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.add_argument("file_id", help="File ID to remove")
    sub.set_defaults(func=cmd_remove_file)

    # query
    sub = subparsers.add_parser("query", help="Semantic RAG query across a knowledge base")
    sub.add_argument("id", help="Knowledge Base ID")
    sub.add_argument("query", help="Search query string")
    sub.add_argument("-k", type=int, default=5, help="Number of chunks to retrieve (default: 5)")
    sub.set_defaults(func=cmd_query)

    return parser


def main() -> None:
    _load_env()
    parser = build_parser()
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
