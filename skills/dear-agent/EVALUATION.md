# Evaluation

The evaluation branch of [`dear-agent`](SKILL.md): how to observe what a document does, so that changes rest on observed behaviour. Evaluation costs setup and runs, so take the cheapest level that settles the question and stop there.

## 1. Observe real usage

The free level, and the default. When the agent, using the document on actual work, skips a rule or makes an unexpected choice, that observation is the evaluation: note the task and what it did, and fix the line responsible.

## 2. One run in a fresh instance

For a line in dispute with no real usage to go on. The instance that wrote the document ("Claude A") knows what it meant, so hand the document and one real task to a fresh instance ("Claude B": a subagent or a new session) that holds nothing else, and read its transcript.

Done when the transcript has been read against the list under "Observe how the agent navigates" and each finding has changed the text or been set aside.

## 3. Build evaluations

The costly level. Reach it when the document is shared with a team, guards a fragile operation, or level 2 left the dispute open:

1. **Identify gaps**: run the agent on representative tasks without the document, and note where it fails or needs context supplied by hand.
2. **Create evaluations**: build three scenarios that test those gaps. Each is a query, its input files, and the expected behaviour as a checkable list.
3. **Establish baseline**: measure the agent on each scenario without the document. A scenario that already passes tests nothing; replace it.
4. **Write minimal instructions**: just enough to close the gaps and pass the evaluations.
5. **Iterate**: run the evaluations, compare against baseline, refine.

Run them on each model and harness that will use the document: a smaller model may need more guidance where a larger one needs less explanation. Done when every scenario passes in a fresh instance on each.

## When the model changes

Re-test the rules added after a skip and the boosters first: they are the likeliest patches for a gap the new model may have closed. Remove each one and run level 2, or level 3 where evaluations exist. A rule stays out if the run holds without it, and the comparison weighs cost (tokens, extra checks) as well as the result.

In Claude Code only, an audit can supply the candidates: `/doctor prompt-audit [<path>]` checks the project's `CLAUDE.md`, `AGENTS.md`, rules and skills (or the one path), and `/claude-api prompt-audit` checks a custom harness's prompts, tool descriptions or skills. Its suggestions are candidates for the same test, not verdicts.

## Observe how the agent navigates

At any level, read what the agent did for:

- **Unexpected exploration paths**: files read in an order you didn't anticipate mean the structure is less intuitive than it looked.
- **Missed connections**: a reference never followed needs a more explicit or prominent link.
- **Overreliance on certain sections**: a reference file read on every run belongs in the main file.
- **Ignored content**: a file never opened is unnecessary, or poorly signalled in the main file.
- **Triggering**: a document that did not trigger when expected has a description problem.
