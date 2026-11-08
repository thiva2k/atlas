# Independent Plymouth layout review

Date: 2026-11-08. Baseline: `a0d7826`.

What this change does: The Atlas theme keeps unlock text inside the screen by
using framebuffer height and measured text height. A shared layout function
positions the prompt above the tallest entry/message row. The README explains
that updating theme files does not rebuild the boot image.

Looks good. Ship this repair as a local reviewed checkpoint.

## Connected review

Applied `ponytail-review` to the complete production diff, connected theme
callbacks and animation, module lifecycle and activation hooks, README, tests,
source-arithmetic adapter and private validation helpers. Expected load is the
existing single Plymouth event loop and a serial local validation run. No
concrete must-fix or should-fix finding remains in this scoped change.

The helper measures the actual text images, reserves an empty entry row, places
the prompt above the tallest lower image, and clamps negative origins when a
screen cannot fit the text. Callbacks update heights before layout and clear
matching heights with their sprites. Masking, colors, Z order, horizontal shake,
artwork and the existing shared bullet/message row remain unchanged. No engine,
ownership, package, activation or platform-support behavior changes.

The accepted asset boundary in RFC-0024 covers this correction; RFC-0024b/c remain
Proposed. The README correctly separates installed-file verification from an
initramfs rebuild and actual encrypted boot.

A scoped gstack checklist supplement checked gate integrity, shell injection and
conditional effects. Tests were not weakened after observed RED, new arithmetic
checks include planted failures, and coordinate evidence is distinguished from
native rendering. This is not a completed full gstack release review or a new
whole-repository audit.

## Independently checked evidence

The unchanged theme produced the predicted **16 passes and 7 failures** in
isolated RED. The final isolated suite produced **2,623 passes and 0 failures**,
including all 23 focused Plymouth assertions. Tests and the arithmetic adapter
are unchanged between RED and GREEN. The complete GREEN log ends with
`FULL_SUITE_EXIT=0` and hashes to
`57721c72ac7ce3301d82f1120739f362ba8129bec01314ae5dd2e8ac3b7bdccf`.

Independently inspected all six saved native states at each actual window size
1920x600, 1920x768 and 1920x1080. The real Plymouth client returned exactly the
synthetic input `atlas`; the daemon, Xvfb and operational client commands exited
zero. Initial readiness pings returned one before readiness in the 600/1080
runs, then succeeded; these are expected startup observations, not failed
callback commands. The PTY collector reached EOF without errors or truncation,
with 23,892 / 23,891 / 23,902 bytes respectively. Logs show the Atlas script
loaded and executed; no script syntax/application failure was found. Missing
optional default/vconsole configuration was handled by the private environment.

Decoded all 18 PNGs independently. Image hashes match their recorded capture
events, sizes match actual window geometry, and every image is fully opaque.
The following are visible pixel bounds, not inferred image-object dimensions:

| Framebuffer height | Prompt Y bounds | Five masked glyphs Y bounds | Message Y bounds |
| --- | --- | --- | --- |
| 600 | 525–541 | 570–575 | 566–582 |
| 768 | 693–709 | 738–743 | 734–750 |
| 1080 | 1005–1021 | 1050–1055 | 1046–1062 |

For each size, the masthead crop is pixel-identical across all six states. The
prompt crop is identical across empty, masked, message and hidden-message
states. Masked entry contains exactly five separated glyph-column groups.
Hiding the message restores the masked-entry crop exactly. Normal before/after
states contain no prompt or entry pixels. All observed text remains inside the
framebuffer. The existing message/bullet overlap policy is preserved, not
claimed as a new layout feature.

Early image-display-tool presentations appeared incomplete despite unchanged
file hashes. Independent raw PNG decoding by both reviewers corrected that
interpretation. No production change was made in response to that misleading
presentation, and the additional r4 framebuffer diagnostic was not executed.

Private native result receipts, under
`.local/state/atlas/ponytail-plymouth-fix-20261104/preview-<height>-r3/`, hash to:

- 600: `3b3a0f2dd10811ec11dc4245e4c40dc1040e5e08ad754d5053716e4f713a6261`
- 768: `39beeaa33fdb0fd0fc0f6a73b5d5a1bc113abb48f559a211c1caced46b50a21f`
- 1080: `86e4e1123c31fde02e9402f1d7c36ad9ad6b629f419b732137800fece807eb5b`

## Safety and limits

The unit suite used mocked package/desktop operations and private source/state.
Native validation used isolated devices, network, processes, HOME/XDG paths,
configuration, display and synthetic input, with no host session or boot changes.
The initial Xvfb GPU-driver crash was stopped and its discovery path isolated.
The host's systemd-coredump recorded that crash and KDE DrKonqi processing
started; whether a desktop notification was displayed is unconfirmed. The later
daemon stall was repaired by draining its private PTY. Host crash reporting was
never disabled. Both corrections received fresh review before
execution, and their failure artifacts remain separate from successful evidence.

The final theme SHA-256 is
`41797723fcd2c90dcf6e649ba2296026b9887d23ba77d8f598cf4ae82408fee1`;
README SHA-256 is
`e7f77c188d701e73a8cfd2fb8307d54e46d1b1baf2955fe9355909340a7fa67d`.
The reviewer made no production changes and ran no native workload; execution
was root-owned. This report includes read-only artifact and pixel verification.

Verdict: Ship the scoped repair as a meaningful local checkpoint. Whole-audit
finding 4's coordinate and isolated rendered-interaction checks are satisfied.
Not checked: encrypted boot, DRM/KMS, initramfs propagation, arbitrary long or
oversized text, multihead/mode changes, exact distro/module qualification and the
full cross-distro release milestone. Publication remains pending user review.
