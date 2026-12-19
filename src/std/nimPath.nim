import std/os

# Built into bin/nim_std.a by scripts/build.sh (nim c --app:staticlib --noMain).
# exportc + cdecl give every proc an unmangled C name and the C calling convention,
# so codegen can declare it like the Rust std functions. Used as: use `nimstd.path`

# Allocate memory on the C heap so the string survives the function return
# I think this might be a problem for the echo function

proc nimJoinPath*(p: cstring, o: cstring): cstring {.exportc: "nimJoinPath", cdecl.} =
    let pathStr = joinPath($p, $o)
    result = cast[cstring](alloc(pathStr.len + 1))
    copyMem(result, unsafeAddr(pathStr[0]), pathStr.len + 1)

proc nimParentDir*(p: cstring): cstring {.exportc: "nimParentDir", cdecl.} =
    let parentPath = parentDir($p)
    result = cast[cstring](alloc(parentPath.len + 1))
    copyMem(result, unsafeAddr(parentPath[0]), parentPath.len + 1)

proc nimBasename*(p: cstring): cstring {.exportc: "nimBasename", cdecl.} =
    let tail = splitPath($p).tail
    result = cast[cstring](alloc(tail.len + 1))
    copyMem(result, unsafeAddr(tail[0]), tail.len + 1)

proc nimStem*(p: cstring): cstring {.exportc: "nimStem", cdecl.} =
    let name = splitFile($p).name
    result = cast[cstring](alloc(name.len + 1))
    copyMem(result, unsafeAddr(name[0]), name.len + 1)

proc nimExt*(p: cstring): cstring {.exportc: "nimExt", cdecl.} =
    let ext = splitFile($p).ext
    result = cast[cstring](alloc(ext.len + 1))
    copyMem(result, unsafeAddr(ext[0]), ext.len + 1)