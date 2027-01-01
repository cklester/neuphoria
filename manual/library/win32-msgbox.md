<!-- Made from include/std/win32/msgbox.e by source/make_library.neu: change the comments there -->
# Message boxes of Windows

```euphoria
include std/win32/msgbox.e
```

Its namespace is `msgbox`.

## Style Constants

Possible style values for message_box() style sequence

| Name | Meaning |
| --- | --- |
| `MB_ABORTRETRYIGNORE` | Abort, Retry, Ignore |
| `MB_APPLMODAL` | User must respond before doing something else |
| `MB_DEFAULT_DESKTOP_ONLY` |  |
| `MB_DEFBUTTON1` | First button is default button |
| `MB_DEFBUTTON2` | Second button is default button |
| `MB_DEFBUTTON3` | Third button is default button |
| `MB_DEFBUTTON4` | Fourth button is default button |
| `MB_HELP` | Windows 95: Help button generates help event |
| `MB_ICONASTERISK` |  |
| `MB_ICONERROR` |  |
| `MB_ICONEXCLAMATION` | Exclamation-point appears in the box |
| `MB_ICONHAND` | A hand appears |
| `MB_ICONINFORMATION` | Lowercase letter i in a circle appears |
| `MB_ICONQUESTION` | A question-mark icon appears |
| `MB_ICONSTOP` |  |
| `MB_ICONWARNING` |  |
| `MB_OK` | Message box contains one push button: OK |
| `MB_OKCANCEL` | Message box contains OK and Cancel |
| `MB_RETRYCANCEL` | Message box contains Retry and Cancel |
| `MB_RIGHT` | Windows 95: The text is right-justified |
| `MB_RTLREADING` | Windows 95: For Hebrew and Arabic systems |
| `MB_SERVICE_NOTIFICATION` | Windows NT: The caller is a service |
| `MB_SETFOREGROUND` | Message box becomes the foreground window |
| `MB_SYSTEMMODAL` | All applications suspended until user responds |
| `MB_TASKMODAL` | Similar to MB_APPLMODAL |
| `MB_YESNO` | Message box contains Yes and No |
| `MB_YESNOCANCEL` | Message box contains Yes, No, and Cancel |

## Return Value Constants

possible values returned by MessageBox(). 0 means failure

| Name | Meaning |
| --- | --- |
| `IDABORT` | Abort button was selected. |
| `IDCANCEL` | Cancel button was selected. |
| `IDIGNORE` | Ignore button was selected. |
| `IDNO` | No button was selected. |
| `IDOK` | OK button was selected. |
| `IDRETRY` | Retry button was selected. |
| `IDYES` | Yes button was selected. |

## Routines

### message_box

```euphoria
function message_box(sequence text, sequence title, object style)
```

Displays a window with a title, message, buttons and an icon, usually known as a message box.

**Parameters:**

- `text`: a sequence, the message to be displayed
- `title`: a sequence, the title the box should have
- `style`: an object which defines which,icon should be displayed, if any, and which buttons will be presented.

**Returns:** An integer, the button which was clicked to close the message box, or 0 on failure.

See [Style Constants] above for a complete list of possible values for `style` and
[Return Value Constants] for the returned value. If `style` is a sequence, its elements will be
or'ed together.

[Return Value Constants]: #return-value-constants
[Style Constants]: #style-constants
