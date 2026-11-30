# GTM

![GTM • Galveston Island](media/gtm-cover.jpg)

**[Play GTM on Roblox](https://www.roblox.com/games/89823100986331/GTM)** or **[download the Studio place](https://github.com/Manateek1/GTM/releases/latest)**. Ride out of Caldera Motor Club into a fictional 2016 Galveston. Head south on Tremont for the Strand Exchange, the dealerships and Pleasure Pier. Head west across the causeway for the mainland.

## Your first shift

Open the **Gulf phone** with **M**, the on-screen button or **D-pad down**. Choose **Shift board → Directions to Seawall Shift Board**. Meet Ellis, take *The morning edition*, collect the print run at the Strand Exchange and deliver it to the loft. The route pays **190 CR and 90 XP**. Earnings, XP, deeds, owned vehicles, goods and personal bests carry over. New riders start with 250 CR. Everything in the game uses earned credits.

## On the island

| Activity | How to play |
| --- | --- |
| Street racing | Start one of the original garage events, set a lap record, or choose **Race friends** in the same server for the 15-gate Festival Grand Prix. |
| Five story and trial routes | Open **Dispatch**. Smuggle a case through the port, take bearer bonds from the shuttered Pelican Palace, confront the Prism Syndicate, run the causeway or pilot a jet ski through six buoys. Crew members can contribute to story objectives and earn payouts. |
| Five-star pursuit | Theft, contraband and combat build heat. Beach patrol, cruisers, a response van and SWAT officers, an airborne pursuit unit, and a maritime cutter join as the bounty rises. Escape their sight and proximity to cool off. |
| Arcade combat | Choose a flare blaster, pop caster or shock glove in **Field kit**. Aim over the shoulder, fire, or use close-range melee. Shields, knockouts and respawns resolve fights. |
| Land, sea and air | Drive three motorcycles, a lifted pickup and a muscle car, or take a jet ski, speedboat, yacht, cutter or helicopter. Board parked vehicles, take the controls from a nearby rider, or ride as a passenger. The yacht seats five. |
| Ownership and paint | Buy a vehicle at Gulf Motor Exchange and request another delivery there whenever needed. Four additional paint schemes unlock through lifetime earnings. Spending credits preserves paint progress. |
| Trading | Buy stock at the Strand Exchange and set your own asking price. Other players in the server can buy it. Withdraw an unsold listing to recover the item. Caleta Fish Hall and Seawall Coffee House also pay for deliveries. |
| Property | Buy a Strand loft suite or a warehouse bay. Use the elevator to enter your furnished space. The loft produces prints for your stall. The warehouse unlocks the night manifest. |
| Crews and jobs | Form a crew in the phone, invite riders and accept invites. A warehouse owner can dispatch a crew from the docks. City shifts also reach Bolivar Landing, the East End and the beach pavilion. |
| Coastal life | Cruise through humid sunsets and Gulf squalls, visit the street musician and tune in to KJET Coast FM or KSLT Island Talk. Wet roads increase stopping distance. |

## Controls

| Action | Keyboard / mouse |
| --- | --- |
| Drive, brake, reverse and steer | W / S and A / D, or arrows |
| Talk or take nearby vehicle controls | G at the prompt |
| Board a passenger seat / exit the vehicle | H / X |
| Helicopter climb / descend | Space / Left Ctrl |
| Change motorcycle, paint, camera, return to garage | F, V, C, R |
| Garage event / next / race friends | E, Q, J |
| Gulf phone / story board / field kit | M, B, Z |
| Aim / fire / melee | Right mouse, left mouse, T |
| Story interaction / choose a vault color | K / 1–3 |

Touch has dedicated vehicle, phone and action controls. On gamepad, use the stick and triggers to drive, D-pad left to exit, and D-pad down for the phone. On foot, right trigger fires, left trigger aims, right-stick click uses melee, and right bumper interacts.

## Build and test

The repository contains the complete Roblox place and original environment generators. The build uses free Rojo 7.7.0, Python 3 and Luau. Open the published release directly in Roblox Studio or build the repository:

```sh
python tools/build_city.py
python tests/city_geometry.py
luau tests/riding.luau
luau tests/contracts.luau
luau tests/pursuit.luau
luau tests/festival.luau
luau tests/economy.luau
luau tests/fleet.luau
luau tests/gulf-action.luau
mkdir -p dist
rojo build -o dist/GTM.rbxl
```

Studio integration scripts under `tests/` exercise live client input, multiplayer theft, passenger seats, road and water collisions, competitive purchases, crew missions, property interiors, the radio and the jet-ski course. They use local Studio wallets and test-only fixtures. Run one Studio test session at a time. The [Studio CLI](https://create.roblox.com/docs/studio/cli) accepts the absolute test and place paths:

```text
RobloxStudioBeta.exe --task RunScript --localPlaceFile "<absolute place path>" --runScriptFile "<absolute test path>" --outputFile "<absolute log path>" --quitAfterExecution
```

## Publishing

For an update to the existing GTM experience, open the release in Studio and use **File → Publish As → GTM → the existing GTM starting place**. The public place ID is `89823100986331` and universe ID is `10779940618`. Update its rating when game content changes. Roblox lists the current audience in **Creator Dashboard → Publish settings → Manage audience**. This release uses the free public audience. Roblox hosts additional servers as needed; its per-server capacity setting for GTM is 200.

## Audio and setting

The environment, vehicles, story and radio scripts are original. The Strand's iron-front architecture, Gulf port and beach district informed the island. [Galveston architectural guide](https://www.visitgalveston.com/blog/galveston-architectural-guide/)

KJET plays licensed Creator Store recordings from APM Music. [Texas](https://create.roblox.com/store/asset/1839965003/Texas) · [Deep South Blues](https://create.roblox.com/store/asset/1836451352/Deep-South-Blues) · [Western Canyon](https://create.roblox.com/store/asset/9044514023/Western-Canyon) · [Jumpin' Beans B](https://create.roblox.com/store/asset/9045057920/Jumpin-Beans-B)

Vehicle recordings come from GTHunter3D, BeaminYo, ProSoundEffects and ChuckNorrisBR1. [Motorcycle Idle 450cc](https://create.roblox.com/store/asset/134638037198140) · [German V8 Idle Loop](https://create.roblox.com/store/asset/75304358280015) · [Fishing Boat 1](https://create.roblox.com/store/asset/9112780932) · [Helicopter rotor](https://create.roblox.com/store/asset/18630771616)
