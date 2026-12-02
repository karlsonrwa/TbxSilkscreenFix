; tbx_silkscreen_fix.il   version 1.3, 03.12.2026
;
; Authors: Karlson_RWA and Claude
; SPDX-License-Identifier: MIT (see the LICENSE file)
;
; For Allegro 25.1 HF060, Productivity Toolbox, module "Silkscreen 26.3 (C)2026".
;
; The defects. The module sorts the board into tiles of 50 mm, level by level:
; each level halves the sides that are still longer than a tile.
;   1. A board whose sides are both up to 100 mm gets a single level of tiles;
;      the module then finds neither silk nor obstacles in them and copies the
;      silkscreen to MANUFACTURING/AUTOSILK uncut, with no error.
;   2. A board with one side over 100 mm and the other up to 50 mm gets two
;      tiles at the top level instead of four, with more levels under them;
;      the module then stops with
;      "arrayref: array index out of bounds - cur_tile[2]", nothing is drawn.
;
; The fix. The tile size is a number in the module's own memory
; (tbx_silkscreen_global->defaults->tileSize). The command below halves it
; until the module's own tiling function returns, for the board in hand, at
; least two levels with four tiles at the top. Nothing in the Cadence
; installation is changed. Loading this file only registers the commands: it
; touches neither the board nor any window.
;
; The file needs what the command itself needs, the Productivity Toolbox
; option. In a session where Cadence has not registered "tbx silkscreen" it
; opens nothing and leaves the name free.
;
;   tbx silkscreen  Cadence's own command, the one behind the menu item
;                   Manufacture - Silkscreen DRC. This file takes
;                   the name over (tsfTakeMenu below): the window opens as
;                   before, through the module's own entry function, and the
;                   tile size is set at once. The other Toolbox commands are
;                   registered under names of their own and are not touched.
;   silkfix         the same by a name of its own; on a window that is already
;                   open it sets the tile size without reopening it.
;   silkfix force   the same for a module version this file does not know.
;
; The window title tells what was done: "Silkscreen  [silkfix: tile 12.5 mm]".
; A title of plain "Silkscreen" means the window was opened without the fix.
;
; To give the name back to Cadence: set tsfTakeMenu = nil below, or in a
; running session
;   skill axlCmdUnregister("tbx silkscreen")

tsfVersion = "1.3"
tsfKnownVersions = '("Silkscreen 26.3 (C)2026")
; t - the menu item and "tbx silkscreen" open the window with the fix;
; nil - Cadence's command is left alone, only "silkfix" applies the fix.
tsfTakeMenu = t
tsfCmdName = "tbx silkscreen"
; t while tsfCmdName is registered to this file (set where it is registered)
tsfTook = nil

procedure( tsfGlobal()
  if( boundp('tbx_silkscreen_global) tbx_silkscreen_global nil )
)

procedure( tsfForm()
  let( (g)
    g = tsfGlobal()
    if( g car(errset(g->app->formid)) nil )
  )
)

; After OK the module keeps a dead form handle, so a handle alone proves
; nothing: the window is open when one of its fields can still be read.
procedure( tsfWindowOpen()
  let( (f)
    f = tsfForm()
    if( f then
      car(errset(axlFormGetField(f "processSide"))) != nil ||
      car(errset(axlFormGetField(f "minClearance"))) != nil
    else
      nil
    )
  )
)

procedure( tsfUnits()
  let( (u)
    u = car(errset(car(axlDBGetDesignUnits())))
    cond(
      ( u == "millimeters" " mm" )
      ( u == "mils" " mil" )
      ( stringp(u) strcat(" " u) )
      ( t "" )
    )
  )
)

procedure( tsfTitle(text)
  let( (f)
    f = tsfForm()
    when( f
      errset(axlFormTitle(f strcat("Silkscreen  [silkfix: " text "]")))
    )
    t
  )
)

; The levels of tiles the module builds for this board with the tile size it
; has now, as a list (number of levels, number of tiles at the top level);
; nil when the module's function cannot be called.
procedure( tsfLevels()
  let( (r hier top)
    r = errset(TBX_SILKSCREEN_Setup_Tiling())
    hier = car(r)
    if( r && hier && listp(hier) then
      top = car(hier)
      list( length(hier)
            cond( (arrayp(top) length(top)) (listp(top) length(top)) (t 0) ) )
    else
      if( r list(0 0) nil )
    )
  )
)

; The module trims only with two levels or more, and only when the top level
; is halved along both sides (four tiles).
procedure( tsfLevelsGood(lv)
  lv && car(lv) >= 2 && cadr(lv) == 4
)

procedure( tsfFix(force)
  let( (g ver start tile levels n)
    g = tsfGlobal()
    ver = car(errset(g->app->versionStr))
    start = car(errset(g->defaults->tileSize))
    cond(
      ( !numberp(start)
        printf("silkfix: module %L has no tile size: it is the old module, which trims without this fix. Nothing changed.\n" ver)
        tsfTitle("not needed")
        nil )
      ( !member(ver tsfKnownVersions) && !force
        printf("silkfix: module %L is not one this fix was made for %L. Nothing changed. To apply it anyway: silkfix force\n"
               ver tsfKnownVersions)
        nil )
      ( t
        levels = tsfLevels()
        tile = start
        n = 0
        while( levels && !tsfLevelsGood(levels) && n < 24
          tile = tile / 2.0
          g->defaults->tileSize = tile
          levels = tsfLevels()
          n = n + 1
        )
        cond(
          ( !tsfLevelsGood(levels)
            g->defaults->tileSize = start
            tsfLevels()
            printf("silkfix: FAILED to get a usable tiling from the module; tile size left at %L. The silkscreen will NOT be trimmed.\n" start)
            tsfTitle("FAILED")
            nil )
          ( n == 0
            printf("silkfix: tile size %L%s suits this board (%d tile levels, %d tiles at the top), nothing to change.\n"
                   start tsfUnits() car(levels) cadr(levels))
            tsfTitle(sprintf(nil "tile %g%s" start tsfUnits()))
            t )
          ( t
            printf("silkfix: tile size %L -> %L%s for this board (%d tile levels, %d tiles at the top). Now press Silkscreen.\n"
                   start tile tsfUnits() car(levels) cadr(levels))
            tsfTitle(sprintf(nil "tile %g%s" tile tsfUnits()))
            t )
        )
      )
    )
  )
)

; Opens Cadence's Silkscreen window by the module's own entry function, the
; one its command calls. Not through the command "tbx silkscreen": that name
; may be ours (see the end of the file).
procedure( tsfOpenWindow()
  errset(TBX_SILKSCREEN_Main() t)
)

; Is Cadence's own command registered in this session? Cadence registers it
; only when the Productivity Toolbox option is on, and only after
; allegro.ilinit has run - underneath our registration when this file was
; loaded there. So the question is asked when the command is called: take our
; registration off, look at what is under it, put ours back. Without Cadence's
; command the name is left free and nothing is opened.
procedure( tsfNativeThere()
  let( (st)
    st = car(errset(axlCmdIsRegistered(tsfCmdName)))
    when( tsfTook && (st == 'user || st == "user")
      errset(axlCmdUnregister(tsfCmdName))
      tsfTook = nil
      st = car(errset(axlCmdIsRegistered(tsfCmdName)))
      when( (st == 'system || st == "system") && tsfTakeMenu
        when( car(errset(axlCmdRegister(tsfCmdName 'tsfCommand)))  tsfTook = t )
      )
    )
    st == 'system || st == "system"
  )
)

procedure( tsfCommand(@rest args)
  let( (force)
    force = nil
    foreach( a args
      when( stringp(a) && lowerCase(a) == "force"  force = t )
    )
    cond(
      ( tsfWindowOpen()
        tsfFix(force) )
      ( !tsfNativeThere()
        printf("silkfix: Cadence's command \"%s\" is not registered in this session (the Productivity Toolbox option is not on). Nothing done.\n"
               tsfCmdName)
        nil )
      ( t
        tsfOpenWindow()
        if( tsfWindowOpen() then
          tsfFix(force)
        else
          printf("silkfix: the Silkscreen window did not open. Nothing done.\n")
          nil
        )
      )
    )
  )
)

axlCmdRegister("silkfix" 'tsfCommand ?cmdType "general")

; Cadence's "tbx silkscreen" is an interactive command, so is this one.
when( tsfTakeMenu
  when( axlCmdRegister(tsfCmdName 'tsfCommand)  tsfTook = t )
)
