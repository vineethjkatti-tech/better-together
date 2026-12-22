Better together

In this game you will control 2 mice and the mice control another game inside it!

2 players, 1 keyboard, 1 tiny radio. both mice have to work together to power the radio on and then beat all the mini games inside it. if you lose all your lives the radio powers down!!

made in godot 4.8 by vivacious_eye, mouse animations by veltrix!!

## how to play
there is an **outer world** and an **inner world**, ie, the outer world is the **radio** on where you walk and jump around and where all the **contorls** are..
inner world is the **screen in the radio** on which you can play the **mini-games**!

both the players play as **mice** who, *each** have a **different set of controls** which you should use to finish the set of games!! 
you begin every run with the following:

- **score:** 0
- **lives:** 3

you can only **lose lives** or **die** inside the **mini-games**.  
clicking **play again** after death resets your score and lives back to one and you begin from the first mini-game..

## controls

**player 1 (red scarf mouse):**

- `A` / `D` - move left / right
- `W` or `Space` - jump

**player 2 (blue scarf mouse):**

- `â†` / `â†’` - move left / right
- `â†‘` - jump

### the pads

in the **outer world** there are **huge buttons** which the mice can push. Each button haas its own **function** which happens in the **mini-games**. for example: if you push the **jump button** on the pad, the **mini-game** player will actually **jump!!**

- left pad = `p1_left` / `p2_left` (answer A in the quiz)
- right pad = `p1_right` / `p2_right` (answer B in the quiz)
- action pad = `p1_action` / `p2_action` (flap in flappy duo)

the pad **goes down** and **clicks** when you step on it. There is also a button which only works if **both mice step on it**. So, the whole game is just taking your mouse to the **right place at the right time** while also **not dying**!!

## the mini games

the queue is always in this order:

1. sync quiz
2. doubles pong
3. flappy duo

### 1. sync quiz

![alt text](<Screenshot 2026-12-22 222321.png>)

here, both mice get the **same set of questions**, with two options - **_A (left)_** and **_B(right)_**. Both mice have to **lock-in (_get it???_)** to progress!!

- both pick the **same** and its **correct:** **_+100 pts_**
- both pick the **same** but its **wrong:** **_-1 life_**
- mice dont **sync up:** **_-1 life_**

there are **three questions** per run and they **shuffle** everytime. if you answer all the questions **correctly** you go to the next **mini-game**, max score from this game - **300 pts.**

questions (_subject to change_):

- what powers this giant radio (teamwork)
- which mouse wins a solo run? (neither-duo only!)
- best co-op move on a hard gate (sync up & hold)

### 2. doubles pong

![alt text](<Screenshot 2026-12-22 222400.png>)

this game is normal **pong** but the mice **control the paddles**.

if you:

- **survive 30 seconds:** **_+100 pts, and level is cleared!_**
- **ball gets past a paddle:** **_-1 life and the ball resets_**

the ball speeds checks are done in small sub-steps + every check runs after every sub-step so the ball cant jump over a paddle between frames. HEAVILY debugged that one.

### 3. flappy duo

it is **flappy bird** but both mice **fly at the same time**, blue dot is **_p2_** and red dot is **_p1_**.

if you:
- **clear a gate:** **_+50 pts_**
- **clear all 8 gates:** **_you passs the level (400 pts total if you never crash)_**
- **hit a pipe, the floor or the ceiling:** **_-1 life and the round resets_**

## local co-op

![alt text](<Screenshot 2026-12-22 222729.png>)

you can play **local multiplayer** on **itch** where no server is needed and both mice can be controlled by **same keyboard!!**

## itch.io [link!!](https://vivacious-eye.itch.io/mice-to-meet-you)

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

## credits / assets

- vivacious_eye - ****_game_**, **_code_**, **_most of everything_****
- veltrix - ****_mouse animations_** **_+ button assets!!_****
- fonts in the root: **augiepixel**, **Makebonk**, **Pijamas**
- editor stuff: **godot_super-wakatime addon** (_personal time tracking, not part of the game_)

## status

playable end to end local co-op, online co-op works but still has some **bugs**. still a small jam-style project so **expect jank_**, 

### HEAVILY debugged but never fully!!

### About 10 - 20 AI was used to debug and to build the online multiplayer (_not recorded_)
### The game is still work in progress, especially the online multiplayer so you may experience some bugs!
