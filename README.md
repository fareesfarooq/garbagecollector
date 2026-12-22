# Garbage Collector

A small LAN game about sorting waste, made with Godot 4.4. Pick up the trash, carry it to the right bin, and be the first to reach 20 points. Play alone or with a friend.

![Gameplay](Documentation/screenshots/game.png)

![Main menu](Documentation/screenshots/menu.png)

## Run it

1. Install [Godot 4.4](https://godotengine.org/download/archive/) (standard version).
2. Clone this repository and import `project.godot` in the Godot project manager.
3. Press F5.

## How to play

| Action | Key |
| --- | --- |
| Move | WASD or arrow keys |
| Pick up | E |
| Drop into bin | F |
| Back to menu | Esc |

| Bin | Waste |
| --- | --- |
| Green | Organic: apple, bone, bread, cheese, leaf |
| Yellow | Plastic: bag, bottle |
| Blue | Paper: box, cup |
| Black | Residual waste: garbage bag |

Correct bin: +1 point. Wrong bin: -1 point, and the game tells you where the item belongs. Player 1 wears orange, player 2 wears blue.

### Playing together

- **Alone:** press Start, then Host.
- **Two players:** one player presses Host. The host's IP address appears at the bottom of the screen. The other player enters it and presses Join. Both computers must be on the same network, and the host's firewall must allow UDP port 25565.

## Team Orion

Made by Hussain Ahmed, Farees Farooq Ismail, Sahil Hardasani, Hayyan Serwer and Mohsin Siddiqui. The project documents are in [Documentation](Documentation).

## Asset credits

- Background illustration: designed by brgfx / Freepik
- Isometric tiles: [Kenney](https://www.kenney.nl) (CC0)
- Player sprite: Small 8-Direction Characters by AxulArt
