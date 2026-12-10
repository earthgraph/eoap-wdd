#!/usr/bin/env cwl-runner
# Water Dispersion Detector — EOAP split package (0.0.13)
#
# Stage-in (01+05b) → process (02–06 + zip/summary/manifest) → stage-out (local
# STAC from stageout-manifest.json). Same bake; three CMDs (stage-in/process/stage-out).
# Stage-out: WDD thin fallback until reusable dph-stac-stage-out is pinned.
cwlVersion: v1.2
$namespaces:
  s: https://schema.org/
s:softwareVersion: 0.0.13

$graph:
- class: Workflow
  id: water-dispersion-detector
  label: Water Dispersion Detector (stage-in / process / stage-out)
  doc: |
    Split EOAP workflow. Stage-in fetches optical + ERA; process runs WI/leak
    and writes summary.json + stageout-manifest.json + zip; stage-out builds
    a local STAC catalog (no S3 — platform owns persistence).
  inputs:
    start_date:
      type: string
      label: Optical series start YYYY-MM-DD
    stop_date:
      type: string
      label: Optical series stop YYYY-MM-DD
    bbox:
      type: string
      label: AOI bbox W,S,E,N
    lines:
      type: string
      label: Network lines GeoJSON
  outputs:
    catalog_uri:
      type: string
      outputSource: stage_out/catalog_uri
  steps:
    stage_in:
      run: "#stage-in"
      in:
        start_date: start_date
        stop_date: stop_date
        bbox: bbox
        lines: lines
      out: [staged_dir]
    process:
      run: "#process"
      in:
        staged_dir: stage_in/staged_dir
      out: [results_dir]
    stage_out:
      run: "#stage-out"
      in:
        results_dir: process/results_dir
      out: [catalog_uri]

- class: CommandLineTool
  id: stage-in
  label: WDD stage-in (01 + 05b)
  requirements:
    DockerRequirement:
      dockerPull: preg.earthgraph.eu/wdd-stage-in:0.0.13
    NetworkAccess:
      networkAccess: true
    ResourceRequirement:
      coresMin: 1
      ramMin: 1024
  baseCommand: [python, service/stage_in.py]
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
    outdir:
      type: string
      default: staged
      inputBinding:
        prefix: --outdir
  outputs:
    staged_dir:
      type: Directory
      outputBinding:
        glob: staged

- class: CommandLineTool
  id: process
  label: WDD process (02–06 + package)
  requirements:
    DockerRequirement:
      dockerPull: preg.earthgraph.eu/wdd-process:0.0.13
    NetworkAccess:
      networkAccess: false
    ResourceRequirement:
      coresMin: 2
      ramMin: 8192
    EnvVarRequirement:
      envDef:
        WDD_SKIP_S3: "1"
  baseCommand: [python, service/process_eoap.py]
  inputs:
    staged_dir:
      type: Directory
      inputBinding:
        prefix: --staged-dir
    outdir:
      type: string
      default: results
      inputBinding:
        prefix: --outdir
  outputs:
    results_dir:
      type: Directory
      outputBinding:
        glob: results

- class: CommandLineTool
  id: stage-out
  label: STAC stage-out (WDD thin local catalog)
  doc: |
    Reads stageout-manifest.json from the process Directory, copies assets
    without renaming, writes a self-contained Catalog/Item. No S3 (platform
    persists). Replace with reusable dph-stac-stage-out when available.
  requirements:
    InlineJavascriptRequirement: {}
    DockerRequirement:
      dockerPull: preg.earthgraph.eu/wdd-stage-out:0.0.13
    NetworkAccess:
      networkAccess: false
    ResourceRequirement:
      ramMin: 512
      coresMin: 1
  baseCommand: [python, service/stage_out.py]
  stdout: catalog-uri.txt
  inputs:
    results_dir:
      type: Directory
      inputBinding:
        prefix: --results-dir
    outdir:
      type: string
      default: stage-out
      inputBinding:
        prefix: --outdir
  outputs:
    catalog_uri:
      type: string
      outputBinding:
        glob: catalog-uri.txt
        loadContents: true
        outputEval: $(self[0].contents.trim())
