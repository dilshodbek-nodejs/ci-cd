# ci-cd

One CI/CD pipeline for all projects: GitHub Actions checks every push, and
pushes to `main` (or "Run workflow" on main, as a redeploy button) deploy the exact commit that passed to the VPS, with a health
check and automatic rollback.

```
push ─▶ detect (Node? Go?) ─▶ npm ci · lint · test · build
                            ─▶ gofmt · go vet · go test
       └─ main only ─▶ ssh root@VPS "deploy <project> <sha>"
                          └─ deploy-gate (the key can run nothing else)
                             └─ git reset to <sha> → build → restart → health check
                                                                   └─ fail → roll back
```

## Use it in a project

`.github/workflows/ci-cd.yml` in the project:

```yaml
name: CI/CD
on:
  push:
  pull_request:
  workflow_dispatch:
jobs:
  pipeline:
    uses: dilshodbek-nodejs/ci-cd/.github/workflows/pipeline.yml@main
    with:
      project: my-project          # /etc/deploy/projects/my-project.conf on the server
    secrets: inherit
```

Repo secrets: `DEPLOY_HOST`, `DEPLOY_SSH_KEY`, `DEPLOY_KNOWN_HOSTS`. Without them
the pipeline still runs CI, and the deploy step says what's missing.

Inputs: `deploy-branch` (default `main`), `node-version` (default `24`),
`go-version` (default `1.27`), `send-env` (default `false`).

### Settings from GitHub (`send-env: true`)

Put the project's settings in GitHub, not in a file on the server: Settings →
Environments → **production** → *Variables* for plain values (`SITE_URL`,
`PORT`), *Secrets* for keys and passwords. On every deploy they are sent over
the SSH connection (stdin, never logged) and the server writes them as
`KEY=value` lines to the project's `ENV_FILE` (mode 0600), before building.
`DEPLOY_*` stay in CI. A failed deploy restores the previous file. Edit a
value in GitHub, then "Run workflow" on main to apply it.

## Server

```bash
sh server/install.sh ci-deploy-key.pub      # installs the gate, authorizes the CI key
```

Then one file per project in `/etc/deploy/projects/` (see
`server/projects/example.conf`): the checkout directory, `TYPE=compose` or
`TYPE=pm2`, and a health URL. Logs go to `/var/log/deploy/<project>.log`.

### Why it's safe to give GitHub this key

In `authorized_keys` the key is `command="/usr/local/bin/deploy-gate",restrict`:
it can't open a shell, forward ports or run anything but the gate. The gate
accepts only `deploy <known project> <40-char sha>`, and `deploy-project`
refuses commits that aren't on the project's deploy branch. A leaked key can
redeploy code that is already on `main`, and nothing else.
