// Whether the tests of this version passed, before it goes online. The two workflows run only for changes
// in their folders, so the last version that was tested counts for each.
// Prints "green", "running" or stops with the reason. GITHUB_TOKEN, GITHUB_REPOSITORY and GITHUB_SHA are
// set by GitHub.
const { GITHUB_TOKEN: token, GITHUB_REPOSITORY: repo, GITHUB_SHA: sha } = process.env;
const wanted = ['Format, analyze, test', 'Web build', 'Migrations and access tests', 'AI function'];
const ask = async (path) => {
  const a = await fetch(`https://api.github.com/repos/${repo}/${path}`, { headers: { authorization: `Bearer ${token}`, accept: 'application/vnd.github+json' } });
  if (!a.ok) throw new Error(`GitHub answers ${a.status}`);
  return a.json();
};
(async () => {
  const left = new Set(wanted);
  let running = false;
  for (const { sha: at } of await ask(`commits?sha=${sha}&per_page=40`)) {
    const runs = (await ask(`commits/${at}/check-runs?per_page=100&filter=latest`)).check_runs;
    for (const name of [...left]) {
      const run = runs.filter((r) => r.name === name && r.conclusion !== 'cancelled').sort((a, b) => b.id - a.id)[0];
      if (!run) continue;
      left.delete(name);
      if (run.status !== 'completed') running = true;
      else if (run.conclusion !== 'success') throw new Error(`"${name}" did not pass for ${at.slice(0, 7)}`);
    }
    if (!left.size) break;
  }
  if (left.size) throw new Error(`Never tested: ${[...left].join(', ')}`);
  console.log(running ? 'running' : 'green');
})().catch((e) => { console.error(e.message); process.exitCode = 1; });
