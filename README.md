# Free Fire Classic

An independent, early classic-inspired Android game prototype built with Godot 4.

## Current prototype status
- A classic-style lobby with a 3D Adam character preview.
- The character model contains a rigged skeleton; the current GLB does not include embedded animation clips.
- The lobby preview rotates automatically and supports touch-drag rotation.
- Email sign-in and guest entry use Supabase Auth; local player profiles are stored separately by account identity on the device.
- Android compatibility renderer is configured for modest devices.
- The loading illustration and intro emblem are prototype artwork, not the original Garena or Free Fire artwork.

## Not implemented yet
- START does not launch a training arena. It displays a message and keeps the player in the lobby until a real map and gameplay controls are ready.
- Player movement, jumping, combat, online multiplayer, real friends, chat, live events, and server-backed progression are not implemented.
- The current loading bar is a visual transition and is not a measurement of downloaded game content.
- The project is not affiliated with or endorsed by Garena.

## Open the project
1. Install Godot 4.4.1.
2. Download or clone this repository.
3. Open the folder containing `project.godot`.
4. Press Play.

This is an early prototype, not a finished game. Do not treat a successful Android export as proof that the game has been tested on a physical phone.
