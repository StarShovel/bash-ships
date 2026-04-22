# Bash Ships

<p align="center">
  <img src="bash-ships.avif" alt="Bash Ships Header Image">
</p>


A Bash implementation of the old game *Battleships*, a simple turn-based game of strategy played originally with pencil and paper, occasionally sold as a plastic or wooden board game, but realised as a computer game in the late '70s.

## Requirements

- Bash >= 4.3
- A UTF-8–capable, ANSI / VT100-compatible terminal emulator with Unicode glyph support (eg GNOME Terminal, Konsole, Tilix)

## Notes

This simple implementation of *Battleships* takes advantage of the double-width 'emoji' characters supported in modern terminal emulators, and mouse control. It has an optional high score feature. It uses left-clicks to select grid squares to be attacked.

## Installation

Download the script directly:

```bash
wget https://github.com/StarShovel/bash-ships/raw/main/bash-ships.sh
chmod +x bash-ships.sh
```

Alternatively, clone the full repository:

```bash
git clone https://github.com/StarShovel/bash-ships.git
cd bash-ships
```

## Usage

Run the game from the command line:
```./bash-ships.sh```

It looks its best when run on a terminal with a dark background, but this is not strictly necessary. It won't work at all on a terminal that doesn't support wide Unicode glyphs.

**IMPORTANT**: start the game in a terminal with dimensions 70x24 minimum. Most terminal emulators have a default of 80x24, and that will work nicely. Resizing while the script is running will break the game.


## Instructions

*Bash Ships* is a turn-based strategy game in which a player takes turns against the computer. It's assumed here that the reader is familiar with the basic idea of the game, if not please see https://en.wikipedia.org/wiki/Battleship_(game).

In this version each player has a 10x10 grid on which his or her fleet consists of:

1 Battleship 🟩🟩🟩🟩🟩
1 Cruiser  🟪🟪🟪🟪
2 Destroyers 🟧🟧🟧  🟧🟧🟧
1 Frigate 🟨🟨

The fleet will be prearranged for each player (ie the user and the computer) and the initial screen looks like this:

<p align="center">
  <img src="initial.png" alt="Bash Ships Initial Game Image">
</p>
Obviously the layout of the computer opponent's fleet (top) is not known (hence rendered initially solely in grey squares, representing "unknown" territory).

The user can force the program to rearrange his/her fleet by right-clicking, until he/she makes the first move. To take a shot at the computer's grid, simply left click the square you wish to "hit". If you hit empty sea, the square will be rendered as 🟦. If you hit a part of a ship, the square will be rendered as 🔥. When you've hit all the parts of a particular ship it is marked as sunk and the ship will be rendered, eg for a cruiser, as ❌❌❌❌.

In some variants of the game, a player repeatedly gets a free go after hitting a ship, until he/she strikes empty sea. That's not traditional though, and not supported in this implementation.

### IMPORTANT

Ships are arranged so that they don't touch orthogonally, ie they can only touch diagonally. The computer player will not attempt to hit squares horizontally or vertically next to a known (ie sunk or damaged) ship square, since they are necessarily empty sea squares. The human player is able to do this though, if he/she wishes, or happens to be absent-minded. But this will always disclose a 🟦.

### Example

<p align="center">
  <img src="shipsprogress.png" alt="Bash Ships Game Image">
</p>
In the above example, the computer has destroyed the player's battleship and has scored two hits on one of his/her destroyers. The human player has sunk the computer's cruiser and a destroyer.


### Game Conclusion

The game ends when either player has entirely sunk the other's fleet, upon which a message will be displayed, either as follows:

<p align="center">
  <img src="enemywin.png" alt="Bash Ships Computer Victory">
</p>

Or

<p align="center">
  <img src="youwin.png" alt="Bash Ships Human Victory">
</p>

A high-score feature is supported. In order to use this, do:

```bash
$ touch $HOME/.bashshipsscore
```

By default, the program will not create yet another dotfile in your home directory. The file will only be written if the user creates it as above. But if you do touch the file you may see something like:

<p align="center">
  <img src="high.png" alt="Bash Ships Victory Image">
</p>


Finally - although the game is intended to run on a dark background terminal, it's quite playable on a light background and will look like this:

<p align="center">
  <img src="white.png" alt="Bash Ships White Background">
</p>



## Author's Technical Note

This was a lot of fun to code, which of course is why I did it.

The main challenge was to code a sort of rudimentary AI into the computer player's logic - I implemented this by allowing three separate modes: In the first, the computer "hunts" an enemy vessel (it just chooses a valid square at random). When it hits a ship, it adopts "find next" mode, in which it will go through the orthogonally adjacent squares until it hits another ship square. Then, having determined the orientation (horizontal or vertical) of the target, the AI mode is set to "line find".

In "line find" mode the computer will walk along the line of hit squares until it finds an untried square that is adjacent to a ship damage square. Then it will shoot at it (it might be empty water or it might be another part of the ship). It continues in this mode until the ship is sunk, then it returns to "hunt" mode.

Preventing the script from parking ships next to each other except diagonally simplifies the logic greatly.

I may, at some future time, make the computer's rudimentary AI smart enough not to aim at squares in a set that doesn't have space for a remaining ship. But for now, it's decently competitive.

A function which returns the identity (left / centre / right) of a mouseclick along with the terminal x/y co-ordinates of the pointer at click time was reused from [bash-trek-tng](https://github.com/StarShovel/bash-trek-tng). I've also used this function in admin scripts, and have found it pretty useful. It is 'getclick'. If you want to reuse it in your own code you'll need  to enable / disable mouse reporting in your scripts as appropriate.

I do assure readers that the game is scrupulously fair. The computer player doesn't use information from the associative array that represents the player's grid before making a move. Despite this, during testing, it somehow beat me about 60% of the time.

There are of course a number of ways to play Battleships against a compter opponent online, sometimes with missile, bomb and explosion animations. This version has none of that, but I think it's true to the original simple ethos of the game and I can honestly say I've found it fun to play.


---

## License

*Bash Ships* is free software: you can redistribute it and/or modify it under the terms of the [GNU General Public License](LICENSE) as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed **without any warranty**; without even the implied warranty of **merchantability** or **fitness for a particular purpose**.

See the [LICENSE](LICENSE) file for details.
