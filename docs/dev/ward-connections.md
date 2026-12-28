# How the wards join up

The city centre is the hub of the city: from it you can get to most other
wards, and the lines run both ways once they're switched on. This page says
what joins to what, and how to add another way through. The words used here are
in the [glossary](glossary.md).

> This page gives away where the city centre's secret places are.

## The rule

A train line opens when **its far end has been switched on** and the crew has
**found the Interchange**, the closed station under the last platform. After
that it runs both ways. The other ways through have one lock each, opened from
one side.

A way also stays shut until the story has reached the ward it leads to, the same
as on the [city map](hub.md#the-city-map). So a door can never take the player
ahead of the story, whatever is switched on.

## Where things are

South is the front of the city map. **Dock 19 is on the southern edge, on the
sea**, in the south-east corner below the Foundry. The freight line runs down to
it from Ward-7 and the truck road from the city centre, and Cinder-Ward's storm
drains come out there. Keep signs and dialogue in line with that.

## What joins to what

| Way | One end | The other end | Opens when |
|---|---|---|---|
| Line 3 | Interchange | the Line 3 siding, Cinder-Ward | the power is on at the siding (`line3_power`), which waits for the contract Open Lines |
| Line 7 | High Platform | the monorail platform, Oath Hall, Ward-7 | the power is on there (`line7_power`), which waits for the contract Open Lines |
| Truck road | intake bay, city centre | Harbour Gate, Dock 19 | Dock 19 is cleared |
| Over the roofs | Kiln Heights roof, Cinder-Ward | the first roof, Ward-7 | Cinder-Ward is cleared |
| Freight gate | Freight Canyon, Ward-7 | Harbour Gate, Dock 19 | the weld is cut on the harbour side (`dock19_freight_gate`) |
| Line 4 | Interchange, lowest platform | Meridian Halt, Flooded Metro | its lever is pulled at Meridian Halt (`metro_line_4_powered`) |
| Hikari Barrier | Hikari Crossing, under the stopped clock | the barrier, Ward-3 | the City Centre is cleared |
| Line 3 tunnel | the end of the Transit Tunnel, Cinder-Ward | the station hall, Flooded Metro | the flood gate is opened on the metro side (`metro_cinder_tunnel`) |

These are in the city centre and Ward-3 already, and only say a line when you try them,
until their ward is built:

| Way | Where |
|---|---|
| Goods line to the Foundry | Interchange, the rolled shutter |
| Express to the East Monorail | High Platform, the residents' gates |
| The Archon Spire | High Platform, the white gate |
| The aqueduct | the Buried River, the grate at the far end |
| East Monorail | Ward-3, the shutters up the stair in the relay yard |
| The mountain road to the temple | Ward-3, the gate at the end of the relay yard |

## Adding a way

A way is two `WardDoor` nodes (`scripts/world/stage/ward_door.gd`), one in each
ward, pointing at each other.

1. In the first ward, add an **Area2D** under `Stage/Exits` (make the `Exits`
   Node2D if it isn't there). Drag `ward_door.gd` on to it. Its feet go on the
   floor.
2. In the Inspector, set **Ward** to the other ward's mission id, from
   `data/missions/`, such as `ward7`.
3. Set **Arrive At** to where the other door is, as a path from that stage's
   top node, such as `Areas/OathHall/Stage/Exits/LineSeven`.
4. Do the same in the other ward, pointing back.
5. To keep it shut for a while, add marks to **Needs** (a `QuestSwitch` leaves
   one) or missions to **Needs Cleared**, on **both** ends. Write what the
   heroes say when it's shut in **Shut Lines**. **Too Soon Lines** are for when
   it works but the story hasn't got to that ward: leave the usual ones, or
   write your own.
6. **Sign** hangs a small sign over the door. Signed doors in the city centre
   also show up on the line map in the Interchange.
7. Run the test:

```
godot --headless --path . --fixed-fps 60 res://tests/ward_doors_test.tscn
```

It walks through every way in both directions, and tells you if a door leads
nowhere or doesn't lead back.

A door to a ward that isn't in the game yet is fine: it stays shut, and opens
by itself once that ward has a file in `data/missions/` and a scene.

Going through a `WardDoor` saves the game on the other side. A ward whose boss
is beaten stays that way when you come back.
