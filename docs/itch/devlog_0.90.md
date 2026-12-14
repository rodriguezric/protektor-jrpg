# itch.io devlog: Academy Sim Training (v0.90.0)

Ready to paste into itch's **New devlog** form. Covers `patchnotes.md` from
v0.89.36 to v0.90.0: the neon sim pod look (v0.89.36), optional training
before the badge (v0.89.37) and outline-only training enemies (v0.89.38),
rolled up as v0.90.0. Suggested type: **Update**. Suggested tags: update,
training, art.

Note: this replaces the "training sim got a makeover" section of the Terra
Virex devlog. The cyan holograms described there are now only the fallback
for planets without their own fleet. Drills use the outlined look below.

Screenshots: none are made for v0.90.0 yet. Good picks would be a Combined
III drill (magenta drones, orange boulders, ring shots on the grid) and the
Orientation Hall choice ("Run a calibration drill" / "Proceed to issuance").

---

## Title

    v0.90.0: Academy Sim Training

## Body

The Academy's training drills used to look exactly like a real deployment: the same space, the same planet, the same fire and debris. That never felt right. In a drill you're sitting in a machine at the Academy, not protecting anyone. This update makes training look and feel like the simulation it is, and lets you try it before your badge is issued.

### Welcome to the sim pod

Every training drill now runs inside the machine:

- **A neon grid instead of space.** The nebula and stars are gone. You defend a turning wireframe globe on a dark polar grid, with a radar sweep circling the arena and a scan line rolling down the screen.
- **Boot-up.** When a drill starts, the grid draws in from top to bottom behind a scan line. A blinking **SIM** tag sits in the corner for the whole drill, so you always know it doesn't count for real.
- **Hologram you.** Your cannon is a cyan hologram and your shots are neon cyan. Wrecked targets break up in pink light instead of fire.

### Targets in outline

Everything on the enemy side is drawn as a neon outline, never solid, so nothing blends into the grid:

- **Drones** are magenta outlines, with their leading edge still lit so you can see which way they're heading.
- **Boulders** are orange outlines.
- **Enemy shots** are outlined rings with fading ring trails: magenta, or orange for a tank's heavy shot. Colour-assist mode still turns them yellow.

Gameplay is unchanged: same hitboxes, same warnings, same timing. Real missions, arcade runs and bosses look exactly as they did.

### Train before your badge

Orientation always told you about the sim pods, but you couldn't actually use them until later. Now you can. After the room clears, the instructor mentions the pods are open until issuance, and you choose:

- **Run a calibration drill.** Opens the usual module select. Run as many drills as you like. Clears pay credits and save as normal. Step back out when you're ready, and the badge ceremony begins.
- **Proceed to issuance.** Straight to your badge, exactly as before.

It's entirely optional, so if you'd rather get to the action, nothing changes for you.

### What's next

Back to the planets: Glacien IX is next in line for its own enemy fleet, then the rest one by one. The bosses will get their own rework later.

Thanks for playing, and keep the feedback coming!
