# desktop/theme

Installs the Atlas dark KDE color scheme asset at
`$XDG_DATA_HOME/color-schemes/Atlas.colors`.

Installing does not change the active KDE color scheme or overwrite user theme
preferences. `remove` deletes only the unchanged Atlas-owned asset and detaches
the marker.

## Activation (RFC-0029)

Switching to the Atlas scheme is a separate, explicit step:
`atlasctl activate desktop/theme`. Atlas records your current scheme name once in
`$ATLAS_STATE_DIR/activated/desktop-theme`, then applies `Atlas`.
`atlasctl deactivate desktop/theme` restores exactly that name. If no scheme was
set before, it deletes the key instead. Install, update and verify never read or
change the active scheme.

### Read refusals

Atlas only records or restores a scheme name that it has read reliably. Activate
and deactivate stop **before changing any setting or record** when any of these
happens:

- the color-scheme read fails;
- the value is empty, spans lines, contains `/`, or starts with `-`;
- the value is the reserved name `__ATLAS_ABSENT__`;
- the value changes while Atlas confirms that no scheme is set;
- a KDE configuration file the read may use cannot be read normally.

The last check covers `kdeglobals` and `system.kdeglobals` under
`XDG_CONFIG_HOME` (default `~/.config`) and each `XDG_CONFIG_DIRS` entry (default
`/etc/xdg`). It also covers `/etc/kde5rc` unless `KDE_SKIP_KDERC` is set. Atlas
checks these because KDE can silently fall back to another value when a file
cannot be read. A failed check means the file is unreadable, is not a regular
file, is a dangling link, or sits below a directory that is inaccessible, is not
a directory, or is reached through an unresolved `..`.

Spaces, accents and other punctuation in scheme names are fine.

### Recovery

- **Read refusal:** follow the logged guidance, then rerun the same command.
  For example, make the named file readable or remove it, fix its parent
  directories, or pick a different scheme. Atlas never changes file
  permissions or paths itself. Nothing was written, so a retry starts from the
  original recorded state.
- **Unusable record:** if the activation record holds a scheme name Atlas cannot
  restore, Atlas refuses and leaves the record untouched. Choose a scheme in
  System Settings, then delete the record file to disown it.
- **Changed scheme or missing prior scheme:** if you changed the scheme after
  activation, or the recorded scheme no longer exists, Atlas refuses to
  overwrite your choice. Deleting the record file is the supported way out.

## Limitations

The access check covers ordinary file access only. It is not an atomic snapshot
and does not protect against concurrent edits. Atlas restores the selected scheme
name, not every derived color value in `kdeglobals`.
