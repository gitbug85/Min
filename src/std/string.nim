import std/strutils

proc lstrip*(s: cstring): cstring =
  s.strip(trailing = false)

proc rstrip*(s: cstring): cstring =
  s.strip(leading = false)
