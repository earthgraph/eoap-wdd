# EOAP publish slice (nested repo)

This directory is a **separate git repository**. The science monorepo **ignores
the entire `eoap-publish/` tree** (including this file) so the nested `.git`
never becomes a submodule/gitlink of `water-dispersion-hunt`. Workflow notes
for operators also live in `service/MEEO.md` in the parent checkout.

Layout mirrors multi-package EOAP repos such as
[virgil-ops/eoap](https://github.com/virgil-ops/eoap) and
[git.services.meeo.it/njanpou/eoap](https://git.services.meeo.it/njanpou/eoap).

## Visibility

* **Initially private** is fine while developing: authenticated pulls (GitHub
  token / `CWL_FETCH_HEADERS` / platform credentials) work for us.
* **Later public** unlocks unauthenticated `raw.githubusercontent.com` fetch for
  broader platform deploy (matches the usual allowlist story).

CWL host allowlist (MEEO eoap README): `raw.githubusercontent.com`,
`git.services.meeo.it`. Images: `docker.io`, `ghcr.io`.

## Setup (once)

Already `git init`'d in this directory. Add your remote when ready:

```bash
# From science repo root — refresh CWL/JSON from service/
./scripts/sync_eoap_publish.sh

cd eoap-publish
git remote add origin git@github.com:<you>/<your-eoap>.git   # private OK at first
git push -u origin main
```

Optional: clone an existing EOAP multi-package repo into this path instead of a
blank init (keep the nested `.git` only — never `git submodule add` from parent).

## Publish loop

```bash
./scripts/sync_eoap_publish.sh
# optional: WDD_PUBLIC_IMAGE=docker.io/<org>/wdd-sandbox:0.0.4 ./scripts/sync_eoap_publish.sh

cd eoap-publish
git add wdd
git commit -m "Update wdd EOAP"
git push
# Pin deploy href to the commit SHA (not floating main), e.g.:
# https://raw.githubusercontent.com/<org>/<eoap-repo>/<SHA>/wdd/wdd.cwl
```

Package dir / file stem: **`wdd/`** → `wdd.cwl` + `wdd.json`
(`processID` inside the JSON remains `water-dispersion-detector`).


Authoritative editable sources remain `service/process.json` +
`service/app-package.cwl` in the science repo.
