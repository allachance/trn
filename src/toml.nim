## Parses the TOML subset trn.toml uses into a `JsonNode`.
##
## Each `[table]` becomes a nested object; values are strings or arrays.
##
## shortcut: only [table] headers, bare keys, "strings", 'strings' and arrays
## (no numbers, bools, inline tables, dotted keys, [[arrays of tables]]); extend if trn.toml
## ever needs more.

import std/[json, strformat, strutils]

# Lexing
func peek(text: string, pos: int): char =
  ## Returns `text[pos]`, or '\0' past the end so truncated input can't index out of bounds.
  return if pos < text.len: text[pos] else: '\0'

func skipWhitespace(text: string, pos: var int) =
  ## Advances `pos` past whitespace and `#` comments.
  while pos < text.len:
    if text[pos] in Whitespace:
      inc pos
    elif text[pos] == '#':
      while pos < text.len and text[pos] != '\n':
        inc pos
    else:
      break

func parseKey(text: string, pos: var int): string =
  ## Reads a bare key, skipping surrounding whitespace; returns "" if none.
  skipWhitespace(text, pos)
  result = ""
  while pos < text.len and text[pos] in IdentChars + {'-'}:
    result.add(text[pos])
    inc pos
  skipWhitespace(text, pos)

proc parseValue(text: string, pos: var int): JsonNode =
  ## Reads a string or array value; raises `ValueError` on anything else.
  skipWhitespace(text, pos)
  case peek(text, pos)
  of '"', '\'':
    let quote = text[pos]
    inc pos
    var value = ""
    while peek(text, pos) != quote:
      if pos >= text.len:
        raise newException(ValueError, &"trn.toml: unterminated string at offset {pos}")
      if quote == '"' and text[pos] == '\\':
        # Only \\ and \" are meaningful in trn.toml; others would silently lose the backslash.
        inc pos
        if peek(text, pos) notin {'\\', '"'}:
          raise newException(ValueError,
            &"trn.toml: unsupported escape at offset {pos}, use 'single quotes' for Windows paths")
      value.add(peek(text, pos))
      inc pos
    inc pos
    result = %value
  of '[':
    inc pos
    result = newJArray()
    skipWhitespace(text, pos)
    while peek(text, pos) != ']': # At end of text, parseValue raises.
      result.add(parseValue(text, pos))
      skipWhitespace(text, pos)
      if peek(text, pos) == ',':
        inc pos
        skipWhitespace(text, pos)
      elif peek(text, pos) != ']':
        raise newException(ValueError, &"trn.toml: expected ',' or ']' at offset {pos}")
    inc pos
  else:
    raise newException(ValueError, &"trn.toml: unsupported value at offset {pos}")

# Public API
proc parseToml*(text: string): JsonNode =
  ## Parses trn.toml contents; raises `ValueError` on malformed or unsupported input.
  result = newJObject()
  var table = result
  var pos = 0
  skipWhitespace(text, pos)
  while pos < text.len:
    if text[pos] == '[':
      inc pos
      let key = parseKey(text, pos)
      if key == "" or peek(text, pos) != ']':
        raise newException(ValueError, &"trn.toml: bad table header at offset {pos}")
      if key in result:
        raise newException(ValueError, &"trn.toml: duplicate table [{key}]")
      inc pos
      table = newJObject()
      result[key] = table
    else:
      let key = parseKey(text, pos)
      if key == "" or peek(text, pos) != '=':
        raise newException(ValueError, &"trn.toml: bad key at offset {pos}")
      if key in table:
        raise newException(ValueError, &"trn.toml: duplicate key {key}")
      inc pos
      table[key] = parseValue(text, pos)
    skipWhitespace(text, pos)
