# w42-battlestack (F189)
Goal: units riding one another on a tile; Battlestack book chaff in the Librarium.
## Reading
Battle.inside (mist Undine sharing a tile: units[c] = top, others in `inside`, promoted by _vacated) already is a stack; generalised, not replaced.
## As built
- tag `stacking` ("Stacking ??", mechanic.py). Battle.stack_at(c) (top first), ride(u,t) (bottom of t's stack, friends, <= height), pop(u), _on_stack_hp (hp_changed on stacking units), signal popped; _vacated repoints riders at the new top; engulf() = _climb().
- Top takes blows because units[c] is top (targeting unchanged); FIFO = insertion order of `inside`.
- StackTuning (Tuning/stack.tres): height 6, pop_below 0.4, pop_chance 0.6, pop_reach 5, pop_away.
- Pop: top of a stack of 2+, hp <= pop_below*max after a hit, chance; goes to friendly stacking unit's stack with fewer units than it left (smallest; ties: farthest from foes), at its bottom. No smaller stack: stays.
- Scenes/battlestack.tscn (unit.py, --human: user's name): monster/book/stacking, 8 HP, Strike. Faction librarium.
- LibrariumTuning "Battlestacks": stacks 1-2 per atrium, height 1-3, tall 15% 5-6, stack_roles (10 roles) skills 1-2 random non-passive options at rank 1; Loot/librarium_stack.tres chance 0.12 (shelf is 0.5).
- Tests: Tests/battlestack_test.gd (top takes blows+FIFO+height; Pop to smaller stack), 1 check in librarium_test. Mutations: pop `n < best_n` flipped fails; `_vacated` repoint removed fails.
## Calls (questions)
1. Tag `stacking` AI-named (Stacking ??); `book` unit tag unglossed. Battlestack/Pop user names.
2. Numbers all guesses: height 6, pop 40% HP / 60% / reach 5, 1-2 stacks per atrium, 1-3 books (15% tall 5-6), 12% drop chance (about 0.7 drops per 6 stacks), rank 1 skills, 1-2 per book.
3. "Low quality" = rank 1 and Strike-less-than-class chaff, no new quality stat.
4. Pop only to existing stacks (not bare floor); a new rider joins at the bottom; stacks need friendly factions.
5. Skill pool = Role.options of 10 roles (tuning list).
## Undone
No HUD display of a stack's height; AI doesn't pick Pop on its own turn (reaction only); riders aren't separately targetable (area skills hit the top only).
