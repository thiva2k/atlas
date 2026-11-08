# desktop/plymouth

Installs the Atlas Plymouth theme and its script-plugin dependency. Installation
and update replace Atlas-owned theme assets; activation is a separate operation.

The unlock prompt, masked entry and messages use the screen height and measured
text height to stay above the bottom edge when the text block fits. The prompt
reserves space above the entry/message row, including while the entry is empty.
Very long text and screens too small for the text block can still clip.

Updating theme files does not refresh the copy used during boot. If Atlas is
already your chosen boot theme, an explicit initramfs rebuild is needed for the
change to appear at boot (for example, `sudo plymouth-set-default-theme -R atlas`
on Fedora). Repeating Atlas activation when it is already active does not rebuild
the initramfs. Theme verification checks installed files and the plugin, not the
boot image or a successful disk unlock.

Activation and deactivation refuse a failed or invalid default-theme read before
changing settings or the activation record. Correct the read/configuration error
and retry; the saved prior remains intact. A restorable theme name uses ASCII
letters, digits, dots, underscores or hyphens; `.`, `..`, `default` and names
starting with `-` are refused. Invalid saved priors are also refused without
rewriting the record, so inspect and correct the recorded prior before retrying.
