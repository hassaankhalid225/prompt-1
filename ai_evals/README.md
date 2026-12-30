# Evaluation of the AI tasks

- `drafts.json` (30 leads with a profile and a brief) and `readings.json` (60 texts). Both are written by
  `make_drafts.py` and `make_readings.py`; change those.
- `deno run --allow-read --allow-env run.ts` uses **replies that were written by hand**. They are not recorded from a
  model. This run proves that the server treats good and bad answers the right way. It says nothing about how well
  the model writes or reads.
- `ANTHROPIC_API_KEY=... deno run --allow-read --allow-env --allow-net run.ts --live` asks the real models, costs
  money and prints the cost of each task. **It has never been run**: there is no key yet. Run it before the first real
  user, and after every change of a model or of the instructions.
- With `GROK_API_KEY` instead it asks Grok, the AI for tests (decision 298). Its results say nothing about Claude.
