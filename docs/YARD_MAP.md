# Pip’s field guide

Press **M** or choose **Yard map** while paused. Click a mission initial or use **↑ / ↓** and **Enter** to track it. **Space** switches between the settlement and the whole yard. Drag to pan and scroll to zoom around the pointer. **H** on the map toggles the compass and saves the preference.

## What informed the design

- The older circular radars in the supplied GTA examples keep the player near the centre and put north on the rim. That makes a turn easy to read, but a rotating map makes it harder to compare two distant places. The compass turns with Pip and the planning chart keeps north up. The driving view shows a longer stretch of ground.
- The supplied full-map example separates paths, vegetation and water with strong outlines. The backyard uses cream paths, green contour bands and a blue pond. Only the planning chart labels landmarks, leaving room for the next turn on the compass.
- In [Mini-Map Transparency Settings?](https://gtaforums.com/topic/966381-mini-map-transparency-settings/), players describe scenery bleeding through the radar during stealth. The opaque face keeps the trail readable in bright grass and deep shade. [Playing with or without minimap?](https://gtaforums.com/topic/1008060-playing-with-or-without-minimap/) illustrates different preferences for persistent guidance. Players can hide the compass and still use the full map and scent trail.
- [Axis Maps on visual hierarchy](https://www.axismaps.com/guide/visual-hierarchy) informed the dark route casing and the relative contrast of Pip, paths and shaded relief. [Game Accessibility Guidelines on colour](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-colour-alone/) informed the round story pins, square side jobs and separate tracking ring. The mission list also names each type.

## Maintaining the charts

Run `python tools/yard_chart.py` with Pillow and NumPy from the project root after changing the layout or course. It bakes two original WebP plates. Trail endpoints, rocks, soil and hill locations come from the yard layout. The course follows the spline in `tools/track_plan.py`. Pond, workshop, oak and grid artwork use fixed landmark coordinates. Meadow shading and grass marks are illustrative. The chart shader blends the plates in world centimetres. The player, mission pins and scent path are live overlays.
