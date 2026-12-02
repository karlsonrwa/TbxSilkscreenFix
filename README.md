# tbx_silkscreen_fix

A SKILL add-on that makes the Allegro Productivity Toolbox command
`tbx silkscreen` (Manufacture > Silkscreen DRC) trim silkscreen again in
Allegro 25.1 HF060.

**Why.** The Silkscreen module rewritten for that hotfix ("Silkscreen 26.3")
sorts the board into 50 mm tiles. A board up to 100 mm on both sides is copied
to `MANUFACTURING/AUTOSILK` uncut, with no error; a board over 100 mm long and
up to 50 mm wide stops the module with
`arrayref: array index out of bounds - cur_tile[2]`.

**What it does.** It takes over the command name, opens the same window and
lowers the module's in-memory tile size until the module's own tiling suits
the board. The Cadence installation is not changed. The older module (24.1,
and 26.1 as first released: "Silkscreen 26.2") is recognised and left alone.
It needs what the command itself needs, the Productivity Toolbox option;
without it the add-on opens nothing.

**Use.** Add one line to `allegro.ilinit`, then use the menu item as before:

    load("C:\\path\\to\\tbx_silkscreen_fix.il")

The window title becomes `Silkscreen  [silkfix: tile 12.5 mm]`. The command
`silkfix` does the same from the command line; `silkfix force` applies it to a
module version the file does not know. To leave the menu item to Cadence, set
`tsfTakeMenu = nil` in the file, or type `skill axlCmdUnregister("tbx silkscreen")`
in a running session.

Checked on Allegro 25.1 HF060 and 24.1. Not affiliated with Cadence. MIT licence.
