# mice to meet you!!

 <img width="2720" height="1530" alt="bg" src="https://github.com/user-attachments/assets/9529c9a7-2550-4c93-9d80-f99269a5fdd2" />

**mice to meet you** is a **psuedo 3D** - **2 - player** game where you and your buddy have can play games inside **this game** on a **funky radio!!**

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

![alt text](<Screenshot 2026-12-22 222643.png>)

this game also has an **online two player** version here: **https://fires-income-ids-handles.trycloudflare.com/?server=wss://fires-income-ids-handles.trycloudflare.com/ws** 

- the **host** click **_host game_** on the server 
- host gets a random **4-character** room code
- another player should click **join online** and input the **room code to begin**
- when both players join the first **mini-game** - _sync-quiz_ starts!!

### this feature is still WORK IN PROGRESS so you may experience some bugs 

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

playable end to end local co-op, online co-op works but still has some **bugs**. still a small jam-style project so **expect jank**

### HEAVILY debugged but never fully!!

### About 10 - 20 AI was used to debug and to playtest the game on server..
