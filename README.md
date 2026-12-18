Better together

In this game you will control 2 mice and the mice control another game inside it!

2 players, 1 keyboard, 1 tiny radio. both mice have to work together to power the radio on and then beat all the mini games inside it. if you lose all your lives the radio powers down!!

made in godot 4.8 by vivacious_eye, mouse animations by veltrix!!

## how to play

the game starts in the outer world. walk both mice onto the center pressure plate and the radio powers on, which loads the first mini game on the screen inside the game. beat a mini game and the next one loads straight away. clear all 3 mini games and you win. run out of lives and its over.

you start every run with:

- score: 0
- lives: 3

losing a life happens inside the mini games (missing the ball, crashing, wrong quiz answer, that kind of thing). at 0 lives the radio powers down and you get the end screen with play again / quit.

play again resets score and lives and jumps straight back into mini game 1.

## controls

player 1 (red scarf mouse)

- `A` / `D` - move left / right
- `W` or `Space` - jump

player 2 (blue scarf mouse)

- `â†` / `â†’` - move left / right
- `â†‘` - jump

### the pads

in the outer world there are big buttons/pads the mice can stand on. standing on a pad literally presses that player's action for the mini game running on the radio screen:

- left pad = `p1_left` / `p2_left` (answer A in the quiz)
- right pad = `p1_right` / `p2_right` (answer B in the quiz)
- action pad = `p1_action` / `p2_action` (flap in flappy duo)

the pad sinks down + clicks when a mouse steps on it and pops back up when you step off. so most of the mini games are really "walk your mouse onto the right pad at the right time" while also not dying. thats the whole game lol

## the mini games

the queue is always in this order:

1. sync quiz
2. doubles pong
3. flappy duo

### 1. sync quiz

both mice get the same question with 2 answers, A (left) and B (right). both players have to pick before anything resolves:

- both pick the same AND its correct: +100 pts
- both pick the same but its wrong: -1 life
- mice dont sync up: -1 life

3 questions per run and they shuffle every time. if you clear all 3 its completed and the next mini game loads. max score from this one is 300.

also if a mouse is already holding a pad/key from walking around when a question loads, that input stays blocked until you let go. no free answers from carried over inputs!!

questions at the moment:

- what powers this giant radio (teamwork)
- which mouse wins a solo run? (neither-duo only!)
- best co-op move on a hard gate (sync up & hold)

### 2. doubles pong

pong but both mice are the paddles. player 1 is the bottom paddle, player 2 is the top paddle. keep the ball alive:

- survive 30 seconds: +100 pts, CLEAR!
- ball gets past a paddle: -1 life and the ball resets

the ball speeds checks are done in small sub-steps + every check runs after every sub-step so the ball cant jump over a paddle between frames. HEAVILY debugged that one.

### 3. flappy duo

flappy bird but both mice fly at the same time, red bird is p1 and blue bird is p2. flap with your action pad:

- clear a gate: +50 pts
- clear 8 gates: mini game done (400 pts total if you never crash)
- hit a pipe, the floor or the ceiling: -1 life and the round resets

## local co-op

just play - no server needed. single player mode: pick Play in the main menu and play offline. both mice run on the same keyboard + the same pads.

## online co-op

theres also online play now (two player mode), over a websocket relay in `server/`. it works like this:

- one player hosts from the main menu (`> Host Online`), it generates a random 4 character room code and shows you in the room
- the other player types the room code and hits `> Join Online`
- the HOST runs the actual game. the guest only sends its player 2 input (left / right / action, as a bitmask at 30hz) and renders snapshots the host sends back (about 20/s)
- the relay itself is dumb on purpose - it just pairs 2 clients by room code and forwards messages verbatim. no game logic lives there

when the pair connects the guest says ready, the host sends start, and mini game 1 loads on both sides. score/lives/mini game index all come from the host's snapshots, so the guest basically watches a synced copy and sends inputs.

if your partner disconnects mid game you get `PARTNER DISCONNECTED! THEY LEFT THE MATCH` and the mini game stops.

### running the relay locally

```bash
cd server
npm install
node server.js          # listens on ws://0.0.0.0:8080
```

health check: `curl http://127.0.0.1:8080/health`

then launch two copies of the game with different args, eg:

```powershell
godot --path . -- --net-host=ABCD --server=ws://127.0.0.1:8080
godot --path . -- --net-guest=ABCD --server=ws://127.0.0.1:8080
```

full relay notes and the whole protocol live in [server/README.md](server/README.md).

### launch args / web overrides

from `scripts/net.gd`:

- `--server=<url>` - relay url (default compiled in is `ws://127.0.0.1:8080`)
- `--net-host=<ROOM>` - host a room
- `--net-guest=<ROOM>` - join a room
- `--net-debug` - noisy `[NET-DEBUG]` prints for pairing/input/snapshots
- on web builds `?server=wss://...` in the page url also overrides the relay url (thats how the itch embed + tunnel thing works)

room codes are 3-8 characters, host/guest/join stuff is in the main menu. menu room box caps at 6 chars and join needs 3+.

### relay protocol lol

super simple, all JSON:

- client -> relay first message: `{"t":"join","room":"ABCD","role":"host"|"guest"}`
- relay -> both once paired: `{"t":"paired"}`
- forwarded verbatim to the other client: `{"t":"input"|"snap"|"event", ...}`
- relay -> survivor on disconnect: `{"t":"peer_gone"}`
- bad joins get `{"t":"error", ...}` and a 1008 close

relay limits: 64 KB max per message, 2000 messages/sec rate limit (real traffic is like 50 msg/s per client, that limit is only there to stop floods).

## running the game itself

- engine: Godot 4.8, GL Compatibility renderer (also used on mobile/web)
- open `project.godot` in Godot 4.8 and hit play, or run the main scene
- window is 640x360, stretch mode `canvas_items`, aspect `expand`
- autoloads: `Global` (`scripts/global.gd`, just score + lives + reset) and `Net` (`scripts/net.gd`, all the online stuff)

main menu = Play (local), Quit, Host Online, room code box + Join Online. buttons wobble + squash on hover/click, thats the `scripts/wobble_button.gdshader` shader doing its thing.

end screens are the same online too - host sends the end message, guest hitting play again asks the host to restart, host sends restart and everyone goes back to mini game 1.

## project structure

```
better-together/
  project.godot            godot project settings + input actions
  main.tscn                outer world (mice, pads, pressure plate, radio screen)
  main_menu.tscn / .gd     menu: play, quit, host online, join online
  scripts/
	main.gd                mini game queue, score/lives flow, end screens, online sync
	global.gd              score + lives (autoload)
	net.gd                 websocket host/guest logic (autoload)
	mouse.gd / mouse2.gd   mouse movement, one script idea, player_id 1 or 2
	pad.gd                 pads that press actions when stood on
	pressure_plate.gd      both mice on it = radio on
	sync_quiz.gd           mini game 1
	doubles_pong.gd        mini game 2
	ball.gd / paddle.gd    pong ball + paddles
	flappy_duo.gd          mini game 3
	test_mini_game.gd      old test mini game, not in the queue anymore
	wobble_button.gdshader button wobble shader
  scenes/outer/            mouse, pad, pressure plate scenes
  scenes/minigames/        sync_quiz, doubles_pong, flappy_duo scenes
  art/                     bg, buttons, mice sprites (idle/run/jump, red + blue)
  audio/                   bgm + sfx (win, lose, pong bounce, flap, click, correct, wrong)
  server/                  node websocket relay, see server/README.md
  addons/godot_super-wakatime/  editor time tracking plugin, not part of the game
```

notes:

- 1 mouse script controls both mice, just change `player_id` (1 or 2) - same idea for pads with `action_name` / `pad_color`. no need for another script
- gravity is set per mouse (980) and jump/move speeds are exported vars on the mouse scenes, `SPEED`/`JUMP_VELOCITY` consts at the top of the script arent the ones used
- online, outer world walking is disabled on purpose (direction forced to 0, no jumping) - in online mode the mice are really just input for the mini games and the host drives everything
- each mini game needs `completed` + `gameover` signals, and `get_snapshot()` / `apply_snapshot()` if you want it to work online
- `test_mini_game.tscn` is still in the repo but not in the queue in `scripts/main.gd`, queue is sync_quiz -> doubles_pong -> flappy_duo

## credits / assets

- vivacious_eye - game, code, most of everything
- veltrix - mouse animations + button assets!!
- fonts in the root: augiepixel, Makebonk, MickeyMouseLinePersonalUse, Pijamas
- editor stuff: godot_super-wakatime addon (personal time tracking, not part of the game)

## status

playable end to end local co-op, online co-op works over the relay (host authoritative). still a small jam-style project so expect jank, HEAVILY debugged but never fully!!


### About 10 - 20 AI was used to debug and to playtest the game on server..
