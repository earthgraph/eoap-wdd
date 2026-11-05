#!/usr/bin/env cwl-runner
# Water Dispersion Detector — APEx / EOAP application package (0.0.11)
#
# Slim GDA surface: start_date, stop_date, bbox (W,S,E,N), lines (GeoJSON string).
# Other knobs live in config/params.yaml (not CWL inputs).
#
# Runtime: bake-in image on preg.earthgraph.eu (linux/amd64). GDA KVM and EOAP
# workers both dockerPull this image (code + notebooks inside). Keep registry
# pulls anonymous for workers; operators may docker login for manual smoke.
#
# Publish CWL+JSON via eoap-publish/ (nested git) to an allowlisted host
# (raw.githubusercontent.com). Pin executionUnit.href to commit SHA — not
# floating main.
#
# Outputs (0.0.11): single result File = wdd_gda_result.json (S3 path / presign
# + status). Science products remain inside the uploaded zip.
#
# Secrets (EDH_API_KEY, S3_*): runner / VM env injection — not CWL inputs.
cwlVersion: v1.2
$namespaces:
  s: https://schema.org/
s:softwareVersion: 0.0.11

$graph:
- class: Workflow
  id: water-dispersion-detector
  label: Water Dispersion Detector
  doc: |
    Unsupervised leak screening along a water network corridor.
    Exposed inputs: optical start/stop, AOI bbox, network lines GeoJSON text.
    Single result: package status + optional s3_path / presigned_url.
  inputs:
    start_date:
      type: string
      label: Optical series start YYYY-MM-DD
      doc: Sentinel/Landsat STAC window start (not the ERA5 year window).
    stop_date:
      type: string
      label: Optical series stop YYYY-MM-DD
      doc: Sentinel/Landsat STAC window stop.
    bbox:
      type: string
      label: AOI bbox W,S,E,N
      doc: WGS84 envelope; converted to ROI rectangle polygon.
    lines:
      type: string
      label: Network lines GeoJSON
      doc: |
        Inline GeoJSON text (FeatureCollection / LineString / MultiLineString).
        Platform contract = string, not a host file path.
  outputs:
    result:
      type: File
      outputSource: node_wdd/result
  steps:
    node_wdd:
      run: "#wdd-cl"
      in:
        start_date: start_date
        stop_date: stop_date
        bbox: bbox
        lines: lines
      out:
      - result

- class: CommandLineTool
  id: wdd-cl
  label: WDD processor
  doc: |
    Invokes service/process.py --gda-execute. Writes wdd_gda_result.json
    (condensed package JSON: s3_path / presigned_url / status). Pattern family:
    flood-risk / eoap quickwin (single staged result).
  requirements:
    DockerRequirement:
      dockerPull: preg.earthgraph.eu/wdd:0.0.11
    NetworkAccess:
      networkAccess: true
    ResourceRequirement:
      coresMin: 2
      ramMin: 4096
  baseCommand:
  - python
  - service/process.py
  arguments:
  - --gda-execute
  inputs:
    start_date:
      type: string
      inputBinding:
        prefix: --start-date
    stop_date:
      type: string
      inputBinding:
        prefix: --stop-date
    bbox:
      type: string
      inputBinding:
        prefix: --bbox
    lines:
      type: string
      inputBinding:
        prefix: --lines
  outputs:
    result:
      type: File
      outputBinding:
        glob: wdd_gda_result.json
