# Continuous Integration

!!! info "Continuous Integration (CI)" 
    CI means integrating small changes frequently and using automated checks to catch problems early. A branching model defines how changes reach `main`; a CI workflow defines what runs along the way. This section uses IrisLab to show how GitHub Flow can work with GitHub Actions and Dev Containers. It closes with the GitHub features that protect `main`: code owners, branch rules, and environments.

## Applied Project

### Repository Artifacts

Streamlit frontend, IrisLab API, and supporting services. The frontend is built from the checkout; the API is pulled as a prebuilt image. 

| Component | Purpose |
| --- | --- |
| [`build.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.github/workflows/build.yml) | Defines the GitHub Actions triggers and the **Build, test and publish** job. |
| [`devcontainers/ci`](https://github.com/devcontainers/ci) | Runs CI commands inside a Dev Container on a GitHub-hosted runner. |
| [Trivy](https://trivy.dev/) | Scans the repository and the built frontend image for known vulnerabilities and leaked secrets. |
| [Testing IrisLab](./section-03.md) | Explains what the Playwright and Artillery scenarios cover. |

### Repository workflow

The workflow prepares a disposable test stack, checks the frontend, and publishes its image on successful pushes to `main`, as summarized in the table and diagram below.

| Step | Action | What happens |
| --- | --- | --- |
| 1 | **Prepare the runner** | The job frees disk space for the roughly 17 GB of images and checks out the repository. |
| 2 | **Write the test configuration** | CI copies `frontend/.streamlit/secrets.toml.example` and `.env.example`, then fills in the values from the secrets of the `dev` environment. The step fails if a key is missing, a value is empty, or a `{REPLACE_WITH_...}` placeholder is left over. |
| 3 | **Build and start the Dev Container** | The `devcontainers/ci` action uses the project's `.devcontainer/devcontainer.json`. The Dev Container CLI builds the frontend and starts every Compose service listed in `runServices`. |
| 4 | **Lint, type-check, and unit-test** | Inside the container, `uv sync --locked` installs the frontend dependencies, then `uv run --locked` runs Ruff, Mypy, and pytest. A failure is recorded, but the job continues so you see all results in one run. |
| 5 | **Run the GUI tests** | `npm run gui-test` runs Playwright to verify sign-in, upload, and sign-out through Keycloak. The Artillery load tests are not part of CI; run them manually as described in [Testing](./section-03.md). |
| 6 | **Scan for vulnerabilities** | Trivy scans the repository (including `frontend/uv.lock`) and the frontend image that Compose built. Both scans fail the job on critical findings that already have a fix. See [Dependency Security](#dependency-security). |
| 7 | **Publish and save results** | On a successful push to `main`, the job builds the frontend image and pushes it to Docker Hub with the tags `latest` and the run number. Test reports are uploaded as artifacts for every run. |

The job runs in the GitHub environment `dev`, which stores the secrets for the disposable CI stack: `DOCKER_INFLUXDB_INIT_PASSWORD`, `DOCKER_INFLUXDB_INIT_ADMIN_TOKEN`, `INFLUXDB_TOKEN`, `GF_SECURITY_ADMIN_PASSWORD`, `KEYCLOAK_DB_PASSWORD`, `KEYCLOAK_ADMIN_PASSWORD`, `IRIS_ADMIN_PASSWORD`, `KEYCLOAK_ADMIN_CLIENT_SECRET`, and `MONGODB_ROOT_PASSWORD`. Publishing also needs the `DOCKER_PAT` secret and the `DOCKER_USERNAME`, `IMAGE_REPO`, and `IMAGE_NAME` variables.

Each run creates its own stack, so `deployment: false` avoids creating a deployment record. The GitHub environment is separate from the Compose `dev` profile, which starts only the Dev Container. [GitHub Environments](#github-environments) explains how environments can also require an approval.

## Repository Configurations

### GitHub Flow

IrisLab uses [GitHub Flow](https://docs.github.com/en/get-started/using-github/github-flow): branch from `main`, open a pull request, let CI and a reviewer check the change, then merge and delete the branch. Open a draft pull request early to get CI feedback while you work. `main` always stays ready to release.

```mermaid
flowchart LR
    A[main] --> B[Short-lived branch] --> C[Pull request]
    C --> D[Review and CI] --> E[Merge into main and delete branch]
```

There is only one long-lived branch, so there is little to keep in sync. Releases are not controlled by extra branches but by [GitHub Environments](#github-environments), which can require an approval before publishing.

The workflow uses one CI job and a temporary Compose stack for each run. Each pull request runs CI on its own; changes are not batched or grouped for merging. Reviewers see whether the checks passed, and developers can run the same checks on a feature branch before opening a pull request.

### Workflow Triggers

| Trigger | What it verifies |
| --- | --- |
| `pull_request` targeting `main` | Tests the proposed merge with `main`. Draft and regular pull requests run the same checks when opened, reopened, or updated. |
| `push` to `main` | Verifies the commit that actually landed on `main` and publishes the frontend image. Runs only when files under `frontend/` or `.devcontainer/` change. |
| `workflow_dispatch` | Tests the selected branch tip with the same checks. |

For an on-demand run, choose the branch under **Actions → CI IrisLab Compose Stack → Run workflow**. Use a draft pull request to test the workflow itself before it lands.

### Workflow Environment

A [GitHub environment](https://docs.github.com/en/actions/deployment/targeting-different-environments/using-environments-for-deployment) is a named target, such as `dev` or `production`, with its own secrets, variables, and protection rules. A job that references an environment only receives its secrets after all of the environment's rules are met. That makes environments the right place to put a human approval in front of a sensitive job, such as publishing an image after a push to `main`.

| Protection rule | Effect |
| --- | --- |
| Required reviewers | Up to six people or teams; one of them must approve before the job starts. |
| Prevent self-review | The person who triggered the run cannot approve it. |
| Wait timer | The job waits a fixed number of minutes before it starts. |
| Deployment branches and tags | Only selected branches, for example `main`, can use the environment. |

Branch rules protect *what gets merged*; environment rules protect *what runs* after the merge. Both can apply to the same change: a pull request needs a code owner's review, and the push to `main` that follows needs an approval before the image is published.

**Configure an Environment**

1. Go to **Settings → Environments** and click **New environment**.
2. Enter a name, for example `production`, and click **Configure environment**.
3. Select **Required reviewers** and add the people or teams who may approve. Select **Prevent self-review** if more than one person can approve.
4. Under **Deployment branches and tags**, choose **Selected branches and tags** and add `main`.
5. Under **Environment secrets**, add the secrets the job needs, for example `DOCKER_PAT`.
6. Click **Save protection rules**.

!!! info "Availability"
    Environments with required reviewers are available for public repositories on all plans. Private repositories need GitHub Pro, Team, or Enterprise.

## Security and Governance

### Dependency Security

!!! info "The `uv.lock` file"
    [Chapter 03](../chapter-03/section-02.md#the-lockfile) introduced `uv.lock` as the single record of every installed package version. The same file is what Trivy checks. That makes the lockfile both your source of truth and your attack surface: any package in it, direct or transitive, can fail the build.

Trivy looks at dependencies in two places:

| Scan | What Trivy reads |
| --- | --- |
| Repository scan (`scan-type: fs`) | `frontend/uv.lock`. Development groups are skipped by default. |
| Image scan | The `*.dist-info/METADATA` files in the image's `.venv`, installed from the lockfile by `uv sync --locked --no-dev`. |

Both scans read the same versions, so one lockfile fix clears both. A real IrisLab run failed with this result:

| Package | Locked | Fixed in | How it got into the project |
| --- | --- | --- | --- |
| `authlib` | 1.8.0 | 1.9.0 | Direct dependency |
| `certifi` | 2026.7.22 | 2026.10.18 | Transitive, through `requests` |
| `pillow` | 12.3.0 | 13.0.0 | Transitive, through `streamlit` |

Fix it in a short-lived branch:

1. **Find who pulls in the package.** Inverting the tree shows the parent package that limits the version:

    ```bash
    uv tree --invert --package pillow
    ```

2. **Upgrade only what is needed.** `--upgrade-package` keeps every other locked version, as described in [Upgrade the Lockfile](../chapter-03/section-02.md#upgrade-the-lockfile):

    ```bash
    uv lock --upgrade-package authlib --upgrade-package certifi
    ```

3. **Upgrade the parent when the fix is blocked.** If the package version does not change, its parent caps it. Here, Streamlit 1.63 did not allow Pillow 13, so both had to move:

    ```bash
    uv lock --upgrade-package streamlit --upgrade-package pillow
    ```

4. **Run the checks and open a pull request.** Run the same commands as CI and commit `uv.lock`:

    ```bash
    uv sync --locked && uv run --locked ruff check && uv run --locked mypy && uv run --locked pytest
    ```

The workflow enforces this process in three ways:

- **`--locked` everywhere.** CI and the frontend `Dockerfile` install with `uv sync --locked`, which fails if `uv.lock` does not match `pyproject.toml`. Nobody can ship a version that is not in the reviewed lockfile. See [Locked Installs](../chapter-03/section-02.md#locked-installs).
- **Trivy as a gate.** A critical, fixable vulnerability fails the check, and a [branch rule](#branch-rules) blocks the merge until the lockfile is upgraded.
- **Code owners for the lockfile.** A [CODEOWNERS](#codeowners) entry for `frontend/uv.lock` makes sure a responsible person reviews every dependency change.

!!! info "Keep the fix in place"
    `uv lock --upgrade-package` only moves the lockfile. A later resolution could still choose an older version if `pyproject.toml` allows it. To make the fix permanent, raise the lower bound of the direct dependency, for example `uv add "streamlit>=1.68"`.

### CODEOWNERS

A `CODEOWNERS` file maps file paths to the people or teams responsible for them. When a pull request touches a matching file, GitHub automatically requests a review from its owners. Place the file in `.github/`, the repository root, or `docs/`. GitHub reads the file from the pull request's base branch, so changes to it take effect after they merge.

Each line has a path pattern followed by one or more owners. The syntax is similar to `.gitignore`. **The last matching line wins**, so put general rules first and specific rules last:

```text
# .github/CODEOWNERS

# Default owner for everything
*                         @ValentinTwin1206

# CI workflows and the Dev Container define what gets tested and shipped
/.github/                 @ValentinTwin1206
/.devcontainer/           @ValentinTwin1206

# Dependency changes need a security review
/frontend/pyproject.toml  @ValentinTwin1206
/frontend/uv.lock         @ValentinTwin1206

# Identity configuration
/keycloak/                @ValentinTwin1206
```

Owners must have write access to the repository. In organizations, use teams such as `@my-org/platform` instead of single people so that reviews do not depend on one person. On its own, `CODEOWNERS` only *requests* reviews. To *require* them, turn on **Require review from Code Owners** in a branch rule.

### Branch Protection 

GitHub Flow only works if `main` stays releasable. Three GitHub features make that a rule instead of a habit:

| Feature | Answers the question |
| --- | --- |
| [CODEOWNERS](#codeowners) | *Who* must review a change? |
| [Branch rules](#branch-rules) | *What* must be true before a change can merge? |
| [Environments](#github-environments) | *Who* must approve before a job runs with sensitive secrets, for example a release? |

### Branch Rules

Branch rules tell GitHub which conditions a branch must meet. Set them up as a *ruleset* under **Settings → Rules → Rulesets**. The three most common rules for `main` are:

| Rule | Effect |
| --- | --- |
| Require a pull request before merging | Nobody can push to `main` directly; every change goes through a reviewed pull request. |
| Require status checks to pass | Selected CI jobs, such as **Build, test and publish**, must pass before the merge. |
| Block force pushes | Nobody can rewrite the history of `main`. |

The "Require a Pull Request" rule is the core of GitHub Flow. It turns "please open a pull request" into something GitHub enforces. Its most useful options are:

- **Required approvals:** how many reviewers must approve, for example `1`.
- **Dismiss stale approvals when new commits are pushed:** a new commit needs a new approval.
- **Require review from Code Owners:** an owner from [CODEOWNERS](#codeowners) must approve changes to their files.

To turn it on:

1. Go to **Settings → Rules → Rulesets** and click **New ruleset → New branch ruleset**.
2. Enter a name, for example `protect-main`, and set **Enforcement status** to **Active**.
3. Under **Target branches**, click **Add target → Include default branch**.
4. Select **Require a pull request before merging**, set **Required approvals** to `1`, and select **Require review from Code Owners**.
5. Click **Create**.

!!! info "Single maintainers"
    You cannot approve your own pull request. If you are the only maintainer, set **Required approvals** to `0`, or add yourself to the ruleset's **Bypass list**. Rulesets are free for public repositories; private repositories need GitHub Pro, Team, or Enterprise.

### Environment Rules

In IrisLab, the whole job uses the `dev` environment because it needs the CI stack secrets for every run. Adding required reviewers to `dev` would pause every pull request. Instead, move the publishing steps into a second job that uses a protected `production` environment:

```yaml
  publish:
    name: Publish frontend image
    needs: build_and_push
    if: ${{ github.event_name == 'push' && github.ref == 'refs/heads/main' }}
    runs-on: ubuntu-latest
    environment: production
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - uses: docker/setup-buildx-action@v3
      - uses: docker/login-action@v3
        with:
          username: ${{ vars.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PAT }}
      - uses: docker/build-push-action@v6
        with:
          context: ./frontend
          push: true
          tags: |
            docker.io/${{ vars.IMAGE_REPO }}/${{ vars.IMAGE_NAME }}:latest
            docker.io/${{ vars.IMAGE_REPO }}/${{ vars.IMAGE_NAME }}:${{ github.run_number }}
```

`needs` makes the job wait until all checks pass. When it starts, GitHub pauses the run with **Waiting for review** and notifies the reviewers. A reviewer opens the run, clicks **Review deployments**, selects `production`, and clicks **Approve and deploy**. Only then does the job receive `DOCKER_PAT` and push the image. Because the job runs on a new runner, it builds the image again from the same commit.
