# Wine Othello

[日本語](README.md)

Othello (Reversi) played with wine glasses (you = red and the opponent = white by default; changeable in Settings). Rose, a fox spirit you hit it off with at an izakaya, invites you back to her room to keep drinking and play.

## Run

On Windows, double-click `start.bat` (it uses Godot 4.7.2 installed via winget; if you update or move Godot, fix the path in `start.bat`). To run from the editor, open `project.godot` in this folder and press F5.

## Demo (play in the browser)

https://wine-othello.suicycl3.workers.dev

The demo includes sound effects, which are not in this repository.

## How to play

Choose "Six-Glass Match" or "Quick Match" on the title screen. The opponent is always Rose. Quick Match allows all skills. The in-game "How to Play" explains the rules and controls.

### Rules

- The board is 6×6 or 8×8. The first player alternates each game.
- The player whose glasses are flipped drinks that many and gets drunk (per glass: 2% on 6×6, 0.82% on 8×8). Drunkenness never goes down within a game.
- Bring the opponent to 100% and they pass out: you win. If neither does, the player with more glasses wins; on a tie, the less drunk player wins.
- As you get drunk your vision sways and doubles, and at 80% or more the hints for legal moves disappear.
- The more drunk the opponent is, the more random their moves.

### Skills

Pick one before placing a piece, at most one per turn. You cannot pick a skill that would take you to 100%. After using a skill, you cannot use it again until you have finished as many turns as its CT (cooldown); Rose follows the same rule. The opponent announces a skill a turn ahead and cancels it if it is no longer worthwhile.

| Skill | Unlocks at | Your proof | CT | Effect |
|---|---|---| --- |---|
| Cheers | 30% | +3% | 3 | The opponent drinks double for this move |
| Bottomless | 50% | +15% | 4 | Move twice in a row (if no second move is possible, it ends after one) |
| Pour Over | 70% | +12% | 4 | Before your move, turn one non-corner opposing glass to your color (the opponent drinks 1) |

### Six-Glass Match

Win all six to open the special bottle.

- You start with Cheers only. After each win, pick one of three upgrades (learn a skill / sharpen a skill / strong liver / cheese / water).
- A quarter of your drunkenness carries over to the next game. A loss ends the run; a draw replays the same opponent.
- The earlier the match, the more Rose holds back.
- The game autosaves every turn; resume with "Continue" on the title screen.

### Difficulty (Proof)

Proof 0 is the normal game. Higher levels are optional extras unlocked by clearing a run; each level includes the ones below it.

| Proof | Added condition |
|---|---|
| 0 | Base rules |
| 1 | The opponent looks one move deeper and blunders half as often |
| 2 | Drunkenness carried over after a win goes from 1/4 to 40% |
| 3 | Rose gains one more skill |
| 4 | Upgrades go from 3 choices to 2 |
| 5 | You drink 20% more |

### Screen and controls

- Hover over a square to see how many glasses it would make the opponent drink. Right-click or Esc cancels a skill choice.
- Skills trigger a cut-in (click or Esc to skip). Settings offers full, short or off.
- "Show play log" during a game lists each move's square (columns A-, rows 1-), flips, skills and drunkenness gained.
- Settings lets your wine be red, white, random or alternating (from the next game; the change is cosmetic).
- Language (日本語 / English) can be switched in Settings, along with BGM / SE / voice volume and mute.
- Each win unlocks a reward picture, viewable later under "Memories".

## AI usage

- Images (characters, event art, backgrounds) were generated with NovelAI (prompts in [docs/image_prompts.md](docs/image_prompts.md)).
- The code, in-game text and English translation were written with the help of Claude (Anthropic).

## License

The MIT License ([LICENSE](LICENSE)) covers code only: `scripts/`, `scenes/`, `shaders/`, `tests/`, `tools/`, `locale/`, `project.godot`, `start.bat`. `assets/` images and `docs/` are not covered; reuse and redistribution are not permitted.
