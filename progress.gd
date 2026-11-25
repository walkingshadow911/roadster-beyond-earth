extends RefCounted

# What the game remembers while it is open, across restarts (a restart loads the scene again, which wipes every other value).
# Nothing here is saved to disk. These are static values: use them as `Progress.restart_x` after
# `const Progress = preload("res://progress.gd")`.
# The restart point is the start of the chapter you are in (or the arrival point after the portal): a death puts the car there
# and shows that point's title card again.

static var chapter := -1            # the chapter you are in (an index into the track's CHAPTERS), or -1 before the story starts / after the portal
static var restart_x := 0.0         # where the car starts. 0 means the very start of the game (the scene's own place)
static var kicker := ""             # the small line above a title card ("CHAPTER 2"), then the title and the one line of story
static var title := ""
static var line := ""
static var from_white := false      # the next start begins white and fades in (after the portal's flash); used once
static var messages: Array = []     # every title card shown so far, oldest first: {kicker, title, line}; the message list shows them
static var intro_done := false      # the intro card (before chapter 1) has been shown this session
