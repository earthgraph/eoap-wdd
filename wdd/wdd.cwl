#!/usr/bin/env cwl-runner
# Water Dispersion Detector — APEx / EOAP application package (0.0.10)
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
# floating main. Full package tighten + output condensation → 0.0.11.
#
# Secrets (EDH_API_KEY, S3_*): runner / VM env injection — not CWL inputs.
cwlVersion: v1.2
$namespaces:
  s: https://schema.org/
s:softwareVersion: 0.0.10

$graph:
- class: Workflow
  id: water-dispersion-detector
  label: Water Dispersion Detector
  doc: |
    Unsupervised leak screening along a water network corridor.
    Exposed inputs: optical start/stop, AOI bbox, network lines GeoJSON text.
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
    segments:
      type: File
      outputSource: node_wdd/segments
    fused_score:
      type: File
      outputSource: node_wdd/fused_score
    figures_dir:
      type: Directory
      outputSource: node_wdd/figures_dir
    resolved_params:
      type: File
      outputSource: node_wdd/resolved_params
    run_manifest:
      type: File
      outputSource: node_wdd/run_manifest
  steps:
    node_wdd:
      run: "#wdd-cl"
      in:
        start_date: start_date
        stop_date: stop_date
        bbox: bbox
        lines: lines
      out:
      - segments
      - fused_score
      - figures_dir
      - resolved_params
      - run_manifest

- class: CommandLineTool
  id: wdd-cl
  label: WDD processor
  doc: |
    Invokes service/process.py --gda-execute. Practical delivery from 0.0.8+ is
    also zip + optional S3 (s3_path / presigned_url on stdout); CWL File globs
    below remain until 0.0.11 output condensation.
  requirements:
    DockerRequirement:
      dockerPull: preg.earthgraph.eu/wdd:0.0.10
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
    segments:
      type: File
      outputBinding:
        glob: "**/output_leak_detection/*.gpkg"
    fused_score:
      type: File
      outputBinding:
        glob: "**/output_leak_detection/fused_score.tif"
    figures_dir:
      type: Directory
      outputBinding:
        glob: "**/output_leak_detection/figures"
    resolved_params:
      type: File
      outputBinding:
        glob: "**/run_params_resolved.yaml"
    run_manifest:
      type: File
      outputBinding:
        glob: "**/run_manifest.yaml"
