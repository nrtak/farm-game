# Tea Blossom Hills

A Godot farming game set in a connected Japanese coastal world. The Overhead World Edition uses a north-up view outdoors and in all 27 building interiors, with painted artwork, seasonal crops, residents and local saves.

## Play and controls

Open `project.godot` with Godot 4.7.2 and press F5. Move with the on-screen joystick, WASD or arrow keys. Push the joystick farther or hold Shift to run. Choose Seed, Water or Harvest and use the action button near a growing bed. Enter buildings by approaching their visible doors deliberately; walk through the interior south exit to leave.

Use the bag for seeds, produce and supplies. Buy seasonal seeds at the general store. Purchased greenhouse beds support crops throughout the year. Sleep at home to recover health and advance the day. Progress is saved locally on each device.

## Current release

Version 0.4.0, build 304 includes overhead outdoor and indoor views, updated painted artwork, clearer room layouts and door approaches, improved controls and farm interactions, and local character visibility through covering scenery. Release notes for testers are in `docs/testflight-304.txt`.

## Checks and iOS delivery

Run `python ci/run_checks.py` with `GODOT_BIN` pointing to Godot 4.7.2. Checks use separate temporary save profiles. The iOS workflow imports assets, runs the regression suite, builds and signs with configured GitHub environment secrets, checks the exported game pack, and uploads an explicitly identified app to TestFlight when requested. It verifies Apple processing and assigns the build to existing internal test groups. Public App Store submission is a separate step.

The `.godot` cache, generated exports and signing credentials are excluded from Git. Source artwork is included. iOS builds require the configured Apple team, registered app and valid signing credentials. Physical iPhone/iPad testing remains part of beta review.
