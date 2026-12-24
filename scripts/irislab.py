"""Pin IrisLab sources and run a reviewed reader script in a disposable Dev Container."""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path
from uuid import uuid4

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / '.work'
API = 'repos/ValentinTwin1206/irislab-compose-project'


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def revision(local):
    branch = output('git', '-C', ROOT, 'branch', '--show-current') or 'main'
    if local:
        refs = output('git', '-C', local, 'for-each-ref', '--format=%(refname:strip=2) %(objectname)', 'refs/heads')
    else:
        refs = output('gh', 'api', '--paginate', f'{API}/branches?per_page=100',
                      '--jq', '.[] | .name + " " + .commit.sha')
    heads = dict(line.split() for line in refs.splitlines())
    selected = branch if branch in heads else 'main'
    if selected not in heads:
        raise SystemExit(f'Neither {branch} nor main was found in IrisLab.')
    return selected, heads[selected]


def snapshot(local):
    branch, sha = revision(local)
    WORK.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=WORK) as temp:
        archive = Path(temp) / 'source.tar'
        command = (['git', '-C', local, 'archive', '--prefix=source/', sha] if local else
                   ['gh', 'api', f'{API}/tarball/{sha}'])
        with archive.open('wb') as stream:
            subprocess.run(command, stdout=stream, check=True)
        tree = Path(temp) / 'tree'
        with tarfile.open(archive) as tar:
            tar.extractall(tree, filter='data')
        source, = tree.iterdir()
        destination = WORK / f'irislab-{sha}-{uuid4().hex[:8]}'
        source.rename(destination)
    print(json.dumps(dict(branch=branch, commit=sha, snapshot=str(destination))))


def run(source, script, integration, timeout):
    source = source.resolve()
    if source.parent != WORK or not source.name.startswith('irislab-') or not source.is_dir():
        raise SystemExit('Expected an IrisLab snapshot from this workspace.')
    for tool in ('devcontainer', 'docker'):
        if not shutil.which(tool):
            raise SystemExit(f'Missing {tool} CLI. Reader workflow not executed.')
    project = 'irisdocs' + uuid4().hex[:12]
    # Keep host project settings and service credentials out of Compose interpolation.
    env = {key: os.environ[key] for key in ('HOME', 'PATH', 'USER', 'XDG_RUNTIME_DIR')
           if key in os.environ}
    env['COMPOSE_PROJECT_NAME'] = project
    endpoint = subprocess.check_output(
        ['docker', 'context', 'inspect', '--format', '{{.Endpoints.docker.Host}}'],
        env=env, text=True).strip()
    if not endpoint.startswith('unix://'):
        raise SystemExit('A local Docker context is required.')
    with tempfile.TemporaryDirectory(dir=WORK) as temp:
        workspace = Path(temp) / project
        shutil.copytree(source, workspace, symlinks=True)
        config = workspace / '.devcontainer'
        if integration:
            config /= 'integration'
        config /= 'devcontainer.json'
        compose = workspace / 'compose.yml'
        if not config.is_file() or not compose.is_file():
            raise SystemExit('Missing IrisLab Dev Container or compose.yml.')
        if not (workspace / '.env').exists() and (workspace / '.env.example').is_file():
            shutil.copyfile(workspace / '.env.example', workspace / '.env')
        # Scope fixed container names in the disposable harness, preserving service DNS.
        compose.write_text(re.sub(r'(?m)^([ \t]+container_name:[ \t]+)([\w.-]+)$',
                                  rf'\g<1>{project}-\2', compose.read_text()))
        options = ['--workspace-folder', str(workspace), '--config', str(config)]
        print(f'Compose project: {project}', flush=True)
        # Keep stdin free for reader commands that consume input.
        steps = script.read_text()
        try:
            subprocess.run(['devcontainer', 'up', *options], cwd=workspace,
                           env=env, check=True, timeout=1800)
            subprocess.run(['devcontainer', 'exec', *options, 'bash', '-e', '-o', 'pipefail', '-c', steps],
                           cwd=workspace, env=env, stdin=subprocess.DEVNULL, check=True, timeout=timeout)
        finally:
            try:
                subprocess.run(['docker', 'compose', '-p', project, '-f', str(compose),
                                'down', '--volumes', '--remove-orphans'], cwd=workspace,
                               env=env, check=True, timeout=180)
            except (OSError, subprocess.SubprocessError):
                print(f'Cleanup failed for {project}.', file=sys.stderr)
                raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='action', required=True)
    pin = commands.add_parser('snapshot')
    pin.add_argument('--local', type=Path, help='Use committed local branches instead of GitHub')
    test = commands.add_parser('run', help='For explicit /docs-test or /docs-fix only')
    test.add_argument('snapshot', type=Path)
    test.add_argument('script', type=Path)
    test.add_argument('--integration', action='store_true')
    test.add_argument('--timeout', type=int, default=900)
    args = parser.parse_args()
    if args.action == 'snapshot':
        snapshot(args.local)
    else:
        run(args.snapshot, args.script, args.integration, args.timeout)


if __name__ == '__main__':
    try:
        main()
    except (OSError, subprocess.SubprocessError, tarfile.TarError) as error:
        sys.exit(str(error))
