import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from scripts import irislab


class IrisLabTests(unittest.TestCase):
    def test_exact_branch_or_main(self):
        for branch, expected in [('topic/a', 'abc'), ('topic', 'def'), ('', 'def')]:
            with self.subTest(branch=branch), patch.object(
                irislab, 'output', side_effect=[branch, 'topic/a abc\nmain def']
            ):
                self.assertEqual(irislab.revision(None)[1], expected)

    def test_github_failure_is_not_a_missing_branch(self):
        failure = subprocess.CalledProcessError(1, 'gh')
        with patch.object(irislab, 'output', side_effect=['topic', failure]):
            with self.assertRaises(subprocess.CalledProcessError):
                irislab.revision(None)

    def test_failed_reader_step_cleans_only_the_disposable_project(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp).resolve()
            source = root / 'irislab-test'
            (source / '.devcontainer').mkdir(parents=True)
            (source / '.devcontainer/devcontainer.json').write_text('{}')
            compose = source / 'compose.yml'
            compose.write_text('    container_name: grafana\n')
            script = root / 'steps.sh'
            script.write_text('exit 3')
            failure = subprocess.CalledProcessError(3, 'devcontainer')
            with (
                patch.object(irislab, 'WORK', root),
                patch('shutil.which', return_value='mock'),
                patch('subprocess.check_output', return_value='unix:///var/run/docker.sock'),
                patch('subprocess.run', side_effect=[None, failure, None]) as run,
                self.assertRaises(subprocess.CalledProcessError),
            ):
                irislab.run(source, script, False, 60)
            up, execute, cleanup = run.call_args_list
            project = up.kwargs['env']['COMPOSE_PROJECT_NAME']
            self.assertEqual(execute.args[0][:2], ['devcontainer', 'exec'])
            self.assertEqual(cleanup.args[0][:4], ['docker', 'compose', '-p', project])
            self.assertIn('down', cleanup.args[0])
            self.assertFalse(up.kwargs['cwd'].exists())
            self.assertEqual(compose.read_text(), '    container_name: grafana\n')
