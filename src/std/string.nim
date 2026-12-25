import std/strutils

proc lStrip*(s: cstring): cstring =
  s.strip(trailing = false)

proc rStrip*(s: cstring): cstring =
  s.strip(leading = false)
