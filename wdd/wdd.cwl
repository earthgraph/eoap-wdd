#!/usr/bin/env cwl-runner
# Water Dispersion Detector — EOAP split package (0.0.13)
#
# Stage-in (01+05b) → process (02–06 + zip/summary/manifest) → stage-out (interim
# public cocoa image). # Image content: same bake, different entrypoints (wdd-stage-in / wdd-process).
# Stage-out dockerPull is INTERIM — confirm vs dph-stac-stage-out before deploy.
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
    STAC catalog (interim cocoa image — platform owns persistence).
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
        bbox: bbox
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
  label: STAC stage-out (INTERIM cocoa public image)
  doc: |
    Interim pin of cocoa-terrain-stage-out for cwltool --validate only.
    Confirm reusable dph-stac-stage-out (or equivalent) before platform deploy.
    Public cocoa stage-out may still expect suitability.tif + summary.json and
    may attempt S3 — WDD results_dir shape differs; expect to swap this CLT.
  requirements:
    InlineJavascriptRequirement: {}
    DockerRequirement:
      dockerPull: docker.io/stormbreaker0/cocoa-terrain-stage-out:1.0.0
    NetworkAccess:
      networkAccess: true
    ResourceRequirement:
      ramMin: 512
      coresMin: 1
  baseCommand: [python, /app/stage_out.py]
  stdout: catalog-uri.txt
  inputs:
    results_dir:
      type: Directory
      inputBinding:
        prefix: --results-dir
    bbox:
      type: string
      inputBinding:
        prefix: --bbox=
        separate: false
    max_elev:
      type: float
      default: 800
      inputBinding:
        prefix: --max-elev
    max_slope:
      type: float
      default: 15
      inputBinding:
        prefix: --max-slope
    res:
      type: float
      default: 0.000833
      inputBinding:
        prefix: --res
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
