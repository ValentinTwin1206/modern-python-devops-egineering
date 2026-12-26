# Select the IrisLab source

From the documentation repository root, pin one snapshot per task:

```bash
python3 scripts/irislab.py snapshot
```

The helper uses `gh api` to match the current documentation branch in
`ValentinTwin1206/irislab-compose-project`. It falls back to `main` for a
missing branch or detached HEAD. Only on explicit request, append `--local PATH`
to select committed local branches instead. Uncommitted changes are excluded.
If selection or export fails, report the blocker rather than guessing.

Read `branch`, `commit` and `snapshot` from the JSON response. Use the same
read-only snapshot for all skills, corrections and retests in this task. Never
edit upstream. Record the branch and full SHA in plans, not the temporary path.
Report the branch and short SHA in chat. Remove only this task's snapshot when
all work is complete.
