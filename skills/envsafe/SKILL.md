---
name: envsafe
description: >-
  Use when reading key names, validating, or setting secrets in .env files
  without exposing secret values in argv, logs, or LLM context; envsafe CLI or
  envsafe mcp.
---

# envsafe (Secret-Isolation CLI & Boundary MCP)

`envsafe` is one of the valid MCP boundary tools when a schema must forbid inline secret arguments.

## When to use which

- **Prefer `envsafe` CLI** in local shell pipelines when secrets already come from `--stdin` (e.g. Bitwarden / password manager pipe) or `--from-env NAME`:
  ```powershell
  envsafe list --json
  envsafe validate --schema docs/environment-variables.adoc --strict --json
  $env:NEW_VAL | envsafe set API_KEY --stdin
  ```
- **Keep `envsafe mcp`** when the host model must edit `.env` files while remaining schema-bound to `from_env` / `from_file` (no literal secret `value` slot in tool arguments).
