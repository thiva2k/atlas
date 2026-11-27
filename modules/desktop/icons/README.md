# desktop/icons

Installs the `papirus-icon-theme` package when it is missing. Atlas records
only its package intent in `$ATLAS_STATE_DIR/installed/desktop-icons`.

Installing does not change your active icon theme. `update` repeats the
install. `verify` passes when Atlas never installed the package, and fails
only when Atlas installed it and it is now missing. `remove` detaches the
record and leaves the package installed. There is nothing to back up or
restore.

Prerequisites:

- **Installation** currently runs only on Fedora and uses its package manager.
- **Activation** needs the KDE tools `kreadconfig6`, `kwriteconfig6` and
  `/usr/libexec/plasma-changeicons` (from `plasma-workspace`).
- **Deactivation** needs only `kreadconfig6` and `kwriteconfig6`.

Neither needs privileges or a graphical session, and both write only your own
KDE configuration. The module has no Atlas module dependencies.

## Activation (RFC-0030, amended by RFC-0042)

Switching to Papirus-Dark is a separate, explicit step:
`atlasctl activate desktop/icons`.

1. Atlas records your current `kdeglobals [Icons] Theme` value once in
   `$ATLAS_STATE_DIR/activated/desktop-icons`.
2. It runs `plasma-changeicons Papirus-Dark`. The change may apply live in a
   running Plasma session (running applications may not react), or at your
   next login.

The tool also removes the icon cache file `icon-cache.kcache` under your cache
directory, so icons are reloaded.

`atlasctl deactivate desktop/icons` writes back exactly the recorded name with
`kwriteconfig6`, or deletes the key if none was set before. The restore
applies at your **next login**; running applications may show Papirus-Dark
until then. Install, update and verify never read or change the active icon
theme.

Atlas owns only that activation record and the one key it switches. Your icon
themes and other KDE settings remain yours.

**How the apply runs.** Atlas runs `plasma-changeicons` with
`QT_QPA_PLATFORM=offscreen QT_QPA_OFFSCREEN_NO_GLX=1` for that one command
only.

- This avoids the Qt abort that would otherwise happen when no display is
  available.
- Your session bus, display and other settings are passed through unchanged.
- Platform-theme and input-method plugins selected by your session still
  load. This is not a guarantee against crashes or GPU access; a crash is
  reported as a failed apply.

### Read refusals

Atlas records or restores an icon theme name only after it has read that name
reliably. During the **pre-write read**, before any write, activate and
deactivate stop **before changing any setting or record** when any of these
happens:

- the icon-theme read fails;
- the value is empty or spans lines;
- the value starts with `-qmljsdebugger=` or `--qmljsdebugger=`, which KDE's
  writer cannot restore;
- the value is the reserved name `__ATLAS_ABSENT__`;
- the value changes while Atlas confirms that no theme is set;
- a configuration file the read may use cannot be read normally.

**Files checked.** The last check looks at these files, because KDE silently
falls back to another value when one cannot be read:

- `kdeglobals` and `system.kdeglobals` under `XDG_CONFIG_HOME` (default
  `~/.config`);
- the same two files under each `XDG_CONFIG_DIRS` entry (default `/etc/xdg`);
- `/etc/kde5rc`, unless `KDE_SKIP_KDERC` is set.

A failed check means one of these:

- the file is unreadable, is not a regular file, or is a dangling link;
- a directory above it is inaccessible or is not a directory;
- it is reached through an unresolved `..`.

Spaces, accents, `/`, `=` and names that start with `-` are fine.

### Save check

Both `plasma-changeicons` and `kwriteconfig6` can report success without
saving, for example when the directory holding `kdeglobals` is not writable.
After each write, Atlas reads the setting back once. It records `active` or
`inactive` only if the setting reads back exactly as the value Atlas wrote.
If the read fails or shows a different value, or if `plasma-changeicons` or
`kwriteconfig6` itself reports an error, Atlas reports it and keeps its
record:

- an activation stays `activating`, with your recorded prior;
- a deactivation keeps the record unchanged.

The setting itself may already have been written.

### Recovery

- **Pre-write read refusal:** follow the logged guidance, then rerun the same
  command.
  For example, make the named file readable or remove it, fix its parent
  directories, or pick a different icon theme. Atlas never changes file
  permissions or paths itself. Nothing was written, so a retry starts from
  the original state. A read that fails **after** a write is not this case:
  the setting may already have changed, so follow "Save not confirmed".
- **Save not confirmed** (including a failed post-write read or a tool or
  writer error): make sure the directory holding `kdeglobals`
  (normally `~/.config`) is writable and readable, then rerun the same
  command.
  - **Activate** applies again.
  - **Deactivate** with an `active` record behaves as follows:
    - if the setting still shows `Papirus-Dark`, it restores again;
    - if the restore already landed, it marks the record `inactive` without
      writing again;
    - if the setting now shows some other value, it refuses, as for a changed
      icon theme below.
  - **Deactivate** with an interrupted `activating` record retries the
    recorded restore, whatever the setting currently shows.
- **Unusable record:** if the activation record holds a name Atlas cannot
  restore, Atlas refuses and leaves the record untouched. Choose an icon theme
  in System Settings, then delete the record file to disown it.
- **Changed icon theme:** if you changed the icon theme after activation,
  Atlas refuses to overwrite your choice. Deleting the record file is the
  supported way out.

## Limitations

- **Access check.** It covers ordinary file access at one moment. It is not an
  atomic snapshot and does not protect against concurrent edits.
- **Uninstalled themes.** Atlas restores the selected name. If that icon theme
  is no longer installed, KDE falls back to a default theme.
- **System-wide values.** The recorded name is the effective value, which may
  come from a system-wide `kdeglobals`. Restoring it writes the same name as
  your own explicit setting.
- **Save check.** It is one read at one moment. It does not guarantee that the
  file was durably saved or written atomically, and it does not protect
  against concurrent edits.
- **Absent restore.** If a system-wide `kdeglobals` gained an icon theme after
  activation, an "absent" restore cannot read back as absent. Atlas then
  keeps the record. Choose an icon theme yourself and delete the record file
  to disown it.
