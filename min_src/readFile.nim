
proc nimReadFile*(path: cstring): cstring =
  cstring(readFile($path))
