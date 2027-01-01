<!-- Made from include/std/win32/sounds.e by source/make_library.neu: change the comments there -->
# Sounds of Windows

```euphoria
include std/win32/sounds.e
```

Its namespace is `sound`.

`SND_DEFAULT`, `SND_STOP`, `SND_QUESTION`, `SND_EXCLAMATION`, `SND_ASTERISK`

## sound

```euphoria
procedure sound(atom sound_type = SND_DEFAULT)
```

Makes a sound.

**Parameters:**

- sound_type: An atom. The type of sound to make. The default is SND_DEFAULT.

The `sound_type` value can be one of ...

- `SND_ASTERISK`
- `SND_EXCLAMATION`
- `SND_STOP`
- `SND_QUESTION`
- `SND_DEFAULT`

These are sounds associated with the same Windows events
via the Control Panel.

**Example:**

```euphoria
sound( SND_EXCLAMATION )
```

