# GTM

![GTM — Puerto Lumbre, featuring the Solano R](media/gtm-cover.jpg)

Ride a motorcycle out of Caldera Motor Club into Puerto Lumbre. Cut past Teatro Sol, take the coastal boulevard to the observation wheel, or meet up with four friends for a sunset ride.

## Play in Roblox Studio

1. Download **GTM.rbxl** from the [latest release](https://github.com/Manateek1/GTM/releases/latest).
2. Double-click the file to open it in [Roblox Studio](https://create.roblox.com/docs/studio/setup).
3. Press **Play**. You spawn on a Solano R at the garage. Press **W** to roll out, or **E** to queue the first sprint. Cross the glowing start gate to start the clock.

## The ride

The Solano R has the higher top speed. The Brasa 650 accelerates harder and turns tighter. Switch bikes to return to the garage. You can cruise freely, select an event from dispatch, or follow the other riders on the minimap.

| Event | Objective |
| --- | --- |
| Afterglow Sprint | Cross the start line and race to the waterfront. |
| Last Light Dispatch | Stop inside the pickup and delivery markers. |
| Cinturón de Oro | Set a personal best around the outer boulevards. |
| Redline Run | Trace the west-side escape route. Watch the patrol gap and pull away before the capture countdown expires. |

Finish events to earn credits and record personal bests. Published servers save rider records to Roblox DataStore. Local Studio runs use session records.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Accelerate / brake / reverse | W / S, or up / down arrows | RT / LT |
| Steer | A / D, or left / right arrows | Left stick |
| Start or cancel event | E | Y |
| Next event | Q | D-pad right |
| Switch bike | F | D-pad up |
| Recover to garage | R | X |
| Chase, rear, or side camera | C | Right stick click |

Touch devices have steering, throttle, brake, view, garage, and event buttons. Brake through zero to reverse.

## Build from source

The place contains the city, scripts, lighting and GUIs. Bike models assemble from native Roblox geometry when the server starts. A complete place opens directly in Studio without installing a Studio plugin.

With Rojo 7.7.0 installed, run these commands from the repository root.

```sh
mkdir -p dist
rojo build -o dist/GTM.rbxl
```

Rebuild the static city with `python tools/build_city.py`. Run the handling, contract and pursuit checks with the [Luau CLI](https://github.com/luau-lang/luau/releases).

```sh
luau tests/riding.luau
luau tests/contracts.luau
luau tests/pursuit.luau
```

For the multiplayer smoke test, open a local build through the [Studio CLI](https://create.roblox.com/docs/studio/cli) using `--task RunScript`, the absolute place path with `--localPlaceFile`, and the absolute path to `tests/studio-smoke.luau` with `--runScriptFile`. The smoke test adds temporary test scripts to the local edit session. It exercises five clients, including the HUD, mount, accelerate, start gate and garage switch. Close the test copy when finished.

## Publish a new copy

1. Open **GTM.rbxl** in Studio. Choose **File → Publish** to create a new experience. Set the name to **GTM**, choose your creator account and save. Confirm this is a new experience before publishing.
2. In the [Creator Dashboard](https://create.roblox.com/dashboard/creations), open GTM. Under **Configure → Places**, select the starred starting place. Set the maximum player count to **5** and save. The matchmaking limit is a place setting managed by Roblox.
3. Open **Publish settings → Manage Audience → Manage access**. Select the **Public** audience, leave the friends-only restriction off, and follow the account's release prompts. Roblox can request an age check and the content ratings questionnaire. The release option for ages 16+ and trusted friends is the free path for eligible accounts. All-ages access has additional requirements. If Roblox shows a purchase or subscription prompt, stop there to keep the launch free.
4. Open the game detail page and share its Roblox link. Check the page from an eligible account with no editing privileges. The source and release downloads on GitHub let friends open their own local copy in Studio.

Roblox also offers an early-tester preview for eligible friends if public release is unavailable. Current eligibility and menu details are in the [Roblox publishing guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places). The [Players reference](https://create.roblox.com/docs/reference/engine/classes/Players#MaxPlayers) documents the server cap.

## Credits

The motorcycles, city, signage and patrol cruiser were designed for GTM. The cover and icon use the game's geometry with offline lighting and lettering. Engine audio uses [Motorcycle Idle 450cc by GTHunter3D](https://create.roblox.com/store/asset/134638037198140).
