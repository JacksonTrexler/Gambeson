# w76-fold-stats (card 3 of w76-consolidate)
Start: 15741 checks, 0 failed (1433 tests).
## Calls
- `recall` stat (mechanic.py stat); Spy = recall [force], Surveyor = recall [place]; shown noun "<tags> recall ??" (WordsTuning), tags place and force added (mechanic.py tag, colours, condition kind; check requires them); no Glossary term for the stat itself (a term would count as a tag); short_memory text names Recall ??.
- `spy`/`surveyor` stay in the Effect enum; Memories.recall_of() = recall[kind] + old alias stat (one wave, then delete).
- `insight` stat kept as deprecated alias (Unit.insightful(), persona_test, sibling recon_rank read it). Read the Room = recon +1.
- RISK: until w76-recon-rank makes insightful() = rank > 0, a Read the Room holder is not "insightful" (no test covers it). Merge with that branch. Recon +1 untagged also adds to the recon contest, as the design says (not seed-neutral for Read the Room holders only).
## Tests
- recall_test.test_recall_table: tagged recall / old alias / skill, both kinds; mutation (recall read always [FORCE]) fails 4 rows. Existing tests (spy/surveyor via alias) untouched.
