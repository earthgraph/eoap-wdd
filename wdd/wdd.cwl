#!/usr/bin/env cwl-runner
# Water Dispersion Detector — EOAP split package (0.0.14)
#
# Stage-in (01+05b) → process (02–06 + zip/summary/manifest) → shared DPH
# STAC stage-out. The Catalog Directory is persisted as a DPH job artifact.
cwlVersion: v1.2
$namespaces:
  s: https://schema.org/
s:softwareVersion: 0.0.14

$graph:
- class: Workflow
  id: water-dispersion-detector
  label: Water Dispersion Detector (stage-in / process / stage-out)
  doc: |
    Split EOAP workflow. Stage-in fetches optical + ERA; process runs WI/leak
    and writes summary.json + stageout-manifest.json + zip; shared stage-out
    creates the STAC Catalog Directory for DPH persistence.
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
      type: Directory
      outputSource: stage_out/catalog_dir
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
      run: "#shared-stac-stage-out"
      in:
        input_dir: process/results_dir
      out: [catalog_dir]

- class: CommandLineTool
  id: stage-in
  label: WDD stage-in (01 + 05b)
  requirements:
    DockerRequirement:
      dockerPull: registry.services.meeo.it/gda_app/gda_app_proj_repo/abbs/eoap-wdd:0.0.14-stage-in
    NetworkAccess:
      networkAccess: true
    ResourceRequirement:
      coresMin: 2
      ramMin: 4096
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
      dockerPull: registry.services.meeo.it/gda_app/gda_app_proj_repo/abbs/eoap-wdd:0.0.14-process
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
  id: shared-stac-stage-out
  label: Shared DPH STAC stage-out
  doc: |
    Reads the shared stageout-manifest.json format, creates a STAC Catalog
    and Items, and returns a Directory for DPH artifact persistence.
  requirements:
    DockerRequirement:
      dockerPull: docker.io/stormbreaker0/dph-stac-stage-out:1.0.0
    NetworkAccess:
      networkAccess: false
    ResourceRequirement:
      ramMin: 512
      coresMin: 1
  baseCommand: [python, /app/stage_out.py]
  inputs:
    input_dir:
      type: Directory
      inputBinding:
        prefix: --input-dir
    output_dir:
      type: string
      default: stage-out
      inputBinding:
        prefix: --output-dir
  outputs:
    catalog_dir:
      type: Directory
      outputBinding:
        glob: stage-out
