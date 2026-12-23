---
description: Review the current changes with the same OCR rules as the code-review workflow (you are the reviewer, no LLM key needed)
argument-hint: "[--from <ref> [--to <ref>] | --commit <sha>]  (default: workspace changes)"
---

Run the `.github/workflows/code-review.yml` review locally, in OCR delegation mode: OCR picks the files and the rules, you review. Arguments: $ARGUMENTS

1. Merged rules, the same as CI (repository `.opencodereview/rule.json` first, then the organization one):

   ```bash
   RULE=$(composite/code-review-merge-rules/merge.sh)
   ```

2. Background, as CI does. If the branch has a pull request, take its title and body plus the issues it closes, truncated to 6000 bytes; otherwise skip it:

   ```bash
   gh pr view --json title,body,closingIssuesReferences 2>/dev/null
   ```

3. Files: `ocr delegate preview $ARGUMENTS`, then `ocr delegate rule --rule "$RULE" <paths...>` (pass `--background` with step 2 when there is one, and the same `--from`, `--to` or `--commit` as the preview).

4. Diffs and context: follow Step 3 of the `open-code-review:delegate-review` command (plain `git --no-pager diff ...`, only changed lines).

5. Review every file against its rule group, including the severity, category and comment discipline defined in `common-discipline.md` (it overrides the generic High/Medium/Low of the delegate command). Do not fix anything and do not discard low findings.

6. Report one line per finding: `severity | category | file:line | problem and fix`, most severe first, then the coverage (`reviewed` / `skipped` files with a reason). End with the CI gate result: `FAIL` if any finding is `critical`, else `PASS`.

Differences from CI: you replace the Vertex model, there is no inline PR comment or sticky summary, and no incremental mode.
