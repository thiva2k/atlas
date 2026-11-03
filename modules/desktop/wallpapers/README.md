# desktop/wallpapers

Installs a curated Atlas SVG wallpaper collection under
`$XDG_DATA_HOME/backgrounds/atlas` (default `~/.local/share/backgrounds/atlas`).

Installation does not change the active wallpaper. The separate, opt-in
`atlasctl activate desktop/wallpapers` command selects the Atlas primary image;
`atlasctl deactivate desktop/wallpapers` restores the recorded per-desktop choices.

## Ownership and lifecycle

Following RFC-0021, Atlas manages only `atlas-gradient.svg`, `atlas-grid.svg` and
`atlas-orbit.svg`, as recorded by its wallpaper install marker at
`$ATLAS_STATE_DIR/installed/desktop-wallpapers`. Other files in the shared directory
remain untouched, including PNGs, other SVGs, subdirectories and links. There are
no package dependencies or network downloads; the SVGs ship with Atlas. The module
retains its Fedora installation gate; this repair does not qualify a distro release.

First install, or reinstall after detach, still refuses an existing collection
directory without current ownership. It does not adopt a directory created by
another module. Install wallpapers before another module creates that shared
directory. Removal may leave it behind to preserve siblings; a later unowned
reinstall will refuse it too. Preserve any remaining contents before resolving
that directory conflict; do not delete shared files merely to bypass the guard.

An explicit managed update or reinstall replaces these three regular SVG files
with the shipped versions, including repairing modified bytes. Keep your own
images at other filenames. Check/verify report changed or missing managed files;
verify succeeds before installation and after detach. Remove refuses changed
managed files, skips files already absent, and removes the directory only when
empty. It does not change wallpaper selection or activation state; deactivate
first if the Atlas image is selected.

Publication is atomic per file, not for the whole collection: all files are staged
first, and the marker remains `installing` during replacement. A failed replacement
returns failure; retry install/update to finish repair. If removal fails after
deleting some unchanged files, ownership is retained: retry removal to finish, or
reinstall to reconstruct the collection. Unrelated siblings remain untouched
throughout. This implements RFC-0021's ownership boundary without deleting shared
contents; no historical asset hashes or automatic rollback are claimed. Removal
compares against the currently shipped assets, so an older collection may need an
explicit update before removal.

New files have mode 644 and a newly created collection directory has mode 755.
Existing shared-directory permissions are preserved. Symlink/non-directory
substitutions at the collection directory or its `backgrounds` parent, and
symlink/non-regular substitutions at owned file paths, cause refusal. Replacement
uses new inodes, preserving other hardlinks to an old file. The configured XDG data
root is the user's chosen storage location. Backup and restore are no-ops because
the collection is reconstructable from the checkout.

## Activation and recovery

Activation requires an installed collection, a readable Plasma appletsrc and
`kreadconfig6`/`kwriteconfig6`. The installed marker alone is insufficient: all three
owned SVGs must be regular files matching the shipped assets before activation
records or changes settings. Repair missing/changed files with
`atlasctl update desktop/wallpapers`; resolve symlink/path conflicts first.
Only single-image wallpaper desktops are supported;
slideshow, colour and third-party wallpaper plugins are refused before switching.
Following RFC-0029/RFC-0033, each desktop's original Image value is recorded once
in `$ATLAS_STATE_DIR/activated/desktop-wallpapers`, including an absent key.
An unreadable appletsrc, failed enumeration or tool-reported read failure stops
the operation before state or settings change. KConfig can return a default with
a successful status for some unavailable entries; these preflight checks do not
prove every internal read succeeded or guard concurrent configuration changes.
Values containing LF/CR line breaks cannot be represented by the existing escrow
and are refused.

A resumed activation refuses a changed desktop-ID set before applying anything,
preserving the original priors. Deactivation restores recorded desktops
individually, skips values already restored or desktops no longer present, and
retains the escrow if a restore fails. A different user-selected image under active
state refuses the whole restore before writes. Review the recorded choices before
using the documented disown path: delete the activation record to release the
transition, losing its automatic restore information.

Deactivation never calls the all-monitor wallpaper apply tool: successful
restoration applies at next login. This preserves RFC-0033's exact per-desktop
recovery when monitors have different priors or restoration is retried. Optional
live apply remains available during activation after successful preflight;
concurrent desktop-topology changes after that preflight are outside this
snapshot-based guarantee. No user service, privileged operation or automatic
desktop restart is introduced. Accepted RFC texts remain unchanged; these notes
describe the module-local ownership and recovery repair.
