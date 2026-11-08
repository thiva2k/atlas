# desktop/cursor

Installs the `adwaita-cursor-theme` package when it is missing. Atlas records
only its package intent in `$ATLAS_STATE_DIR/installed/desktop-cursor`.

Installing does not change your active cursor. `update` repeats the install.
`verify` passes when Atlas never installed the package, and fails only when
Atlas installed it and it is now missing. `remove` detaches the record and
leaves the package installed. There is nothing to back up or restore.

Prerequisites: installation currently runs only on Fedora and uses its package
manager. Activation needs the KDE tools `kreadconfig6` and `kwriteconfig6`,
needs no privileges, and writes only your own KDE configuration. The module
has no Atlas module dependencies.

## Activation (RFC-0030)

Switching to the Adwaita cursor is a separate, explicit step:
`atlasctl activate desktop/cursor`. Atlas records your current
`kcminputrc [Mouse] cursorTheme` value once in
`$ATLAS_STATE_DIR/activated/desktop-cursor`, then writes `Adwaita`.
`atlasctl deactivate desktop/cursor` writes back exactly the recorded name, or
deletes the key if none was set before. Both changes apply at your **next
login**. Install, update and verify never read or change the active cursor.

Atlas owns only that activation record and the one key it switches. Your
cursor themes and other mouse settings remain yours.

### Read refusals

Atlas records or restores a cursor theme name only after it has read that name
reliably. Activate and deactivate stop **before changing any setting or
record** when any of these happens:

- the cursor-theme read fails;
- the value is empty or spans lines;
- the value starts with `-qmljsdebugger=` or `--qmljsdebugger=`, which KDE's
  writer cannot restore;
- the value is the reserved name `__ATLAS_ABSENT__`;
- the value changes while Atlas confirms that no theme is set;
- a `kcminputrc` file the read may use cannot be read normally.

The last check looks at `kcminputrc` under `XDG_CONFIG_HOME` (default
`~/.config`) and under each `XDG_CONFIG_DIRS` entry (default `/etc/xdg`). Atlas
checks these because KDE silently falls back to another value when such a file
cannot be read. A failed check means one of these:

- the file is unreadable, is not a regular file, or is a dangling link;
- a directory above it is inaccessible or is not a directory;
- it is reached through an unresolved `..`.

Spaces, accents, `/`, `=` and names that start with `-` are fine.

### Save check

KDE's `kwriteconfig6` can report success without saving, for example when
the directory holding `kcminputrc` is not writable. After each write, Atlas
reads the setting back once. It records `active` or `inactive` only if the
setting reads back as the value Atlas wrote. If the read fails or shows a
different value, Atlas reports it and keeps its record:

- an activation stays `activating`, with your recorded prior;
- a deactivation keeps the record unchanged.

The setting itself may already have been written.

### Recovery

- **Read refusal:** follow the logged guidance, then rerun the same command.
  For example, make the named file readable or remove it, fix its parent
  directories, or pick a different cursor theme. Atlas never changes file
  permissions or paths itself. Nothing was written, so a retry starts from
  the original state.
- **Save not confirmed:** make sure the directory holding `kcminputrc`
  (normally `~/.config`) is writable and readable, then rerun the same
  command.
  - **Activate** writes again.
  - **Deactivate** with an `active` record behaves as follows:
    - if the setting still shows `Adwaita`, it restores again;
    - if the restore already landed, it marks the record `inactive` without
      writing again;
    - if the setting now shows some other value, it refuses, as for a changed
      cursor below.
  - **Deactivate** with an interrupted `activating` record retries the
    recorded restore, whatever the setting currently shows.
- **Unusable record:** if the activation record holds a name Atlas cannot
  restore, Atlas refuses and leaves the record untouched. Choose a cursor in
  System Settings, then delete the record file to disown it.
- **Changed cursor:** if you changed the cursor after activation, Atlas
  refuses to overwrite your choice. Deleting the record file is the supported
  way out.

## Limitations

- The access check covers ordinary file access at one moment. It is not an
  atomic snapshot and does not protect against concurrent edits.
- Atlas restores the selected name. If that cursor theme is no longer
  installed, KDE falls back to a default cursor.
- The recorded name is the effective value, which may come from a system-wide
  `kcminputrc`.
- The save check is one read at one moment. It does not guarantee that the
  file was durably saved or written atomically, and it does not protect
  against concurrent edits.
- If a system-wide `kcminputrc` gained a cursor theme after activation, an
  "absent" restore cannot read back as absent. Atlas then keeps the record.
  Choose a cursor yourself and delete the record file to disown it.
