# EarthGraph EOAP packages

Public Application Package metadata for EarthGraph processors on EOAP /
OGC API — Processes platforms (DPH, GDA, and compatible hosts).

Layout matches multi-package EOAP repos such as
[virgil-ops/eoap](https://github.com/virgil-ops/eoap) and
[MEEO eoap](https://git.services.meeo.it/njanpou/eoap): **one directory per
package**, each with a CWL workflow and an ogcapppkg JSON.

## Packages

| Directory | `processID` | Image (`dockerPull`) |
|-----------|-------------|----------------------|
| [`wdd/`](wdd/) | `water-dispersion-detector` | `preg.earthgraph.eu/wdd:<VER>` |

Files per package: `<name>/<name>.cwl` + `<name>/<name>.json`.

## Deploy

1. Prefer a **pinned** raw CWL URL (commit SHA or tag), not floating `main`:
   ```text
   https://raw.githubusercontent.com/earthgraph/eoap-wdd/<SHA>/wdd/wdd.cwl
   ```
2. Set that URL as `executionUnit.href` in the package JSON (media type
   `application/cwl+yaml`).
3. `POST` or `PUT` the JSON to the Processes API as
   `application/ogcapppkg+json`.
4. Workers must be able to **anonymously** (or platform-injected)
   `dockerPull` the image named in the CWL. Host allowlists typically include
   `raw.githubusercontent.com` for CWL; image registries are configured
   separately (`IMAGE_ALLOWED_REGISTRIES`).

Slim inputs for WDD: `start_date`, `stop_date`, `bbox`, `lines` (inline
GeoJSON text). Single output `result` (package status + optional S3
`presigned_url`).

## Licence / contact

EarthGraph — see package JSON `owner` / process metadata.
