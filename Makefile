.PHONY: demo test eval data agent
data:
	python data/generate.py maple-row-snacks 7 90
demo:
	python -m arkit.cli data/brands/cocoa-north --as-of 2026-12-16
	python -m arkit.validate runs/2026-12-16_cocoa-north/brief.md outputs/cocoa-north/facts.json
test:
	python -m pytest -q
eval: data
	python evals/run_evals.py
agent:
	python -m agent.run_api data/brands/cocoa-north --as-of 2026-12-16
