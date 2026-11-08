# Plymouth unlock layout repair

Status: **Implemented, validated and accepted for a local checkpoint.**
Date: 2026-11-08. Committed baseline: `a0d7826`.

Whole-code audit finding 4 identified an unlock prompt below the screen: on a
768px framebuffer, the shipped artwork-relative positions start the prompt at
848px and bullets/messages at 888px. This prevents a newcomer from seeing the
disk-unlock interaction even though the theme files pass lifecycle verification.

The candidate places interactive text using the actual framebuffer height and
each text image's measured height. It leaves 16px below bullets/messages and
20px between the prompt and the tallest lower row. A measured empty-entry row
keeps the prompt stable when the first masked character appears. Callbacks
record and clear heights with their sprites; one shared helper places them.
Negative origins clamp to zero as best effort when a text block cannot fit.

The change is limited to the owned theme asset and its README, with regression
tests and private test isolation. Artwork, animation, masking, colors, package
behavior, ownership markers and activation remain unchanged. It fits accepted
RFC-0024's asset boundary; RFC-0024b/c remain Proposed. Updating installed assets
does not rebuild the boot image, and repeating an already-active activation does
not rebuild it either; the README documents the separate initramfs refresh.

## Completed evidence

Independent review accepted the tests before root executed RED against unchanged
production. The isolated run produced **16 passed / 7 expected failures**:

- All 13 existing lifecycle assertions passed.
- Six coordinate matrices at heights 480, 600, 768, 1080, 1440 and 2160 failed,
  along with the negative-origin clamp case.
- The 1080p reference placement and planted old-offset/missing-wiring controls
  passed. The matrices include bounds, bottom margin and row separation; failure
  does not mean every tested viewport has the same clipping symptom.

The adapter evaluates the production layout arithmetic with synthetic measured
heights (12, 20, 32, 64 and 128px) and guards callback wiring. This is coordinate
evidence, not execution of Plymouth callbacks or a rendering test. All three test
files remain unchanged from RED. Root owns subsequent validation execution.

The 409-file RED snapshot manifest SHA-256 is
`8b2c34fe8eac15de64c457ee94509c270267338ef4a6478df12d43397e49f36b`.
The focused log SHA-256 is
`da3ced7f65e4fd4346393a7cba708ce20aedd8312b33458cddae777718ce42dc`.
Private evidence is under
`.local/state/atlas/ponytail-plymouth-fix-20261104/red-r1/`.
The focused run is terminal, exit 1; the enclosure probe passed. The outer
sandbox's initial netlink denial was resolved by approved escalation while
retaining private Bubblewrap namespaces, HOME/XDG paths, synthetic Git state and
mocked package/system operations. No host desktop session was used.

The matching Fedora 44 RPM was authenticated and its X11 renderer extracted in
the reviewed offline enclosure. No package was installed; the renderer was
subsequently loaded in the isolated previews described below. The private
`acquisition-r1/extracted.json` records these exact pins:

- Fedora key: `36F612DCF27F7D1A48A835E4DBFCF71C6D9F90A6`.
- RPM SHA-256: `cd18677a4b60d6546e1a146805149604f57f56e4ebfbb1ebb2a9a9312bf4e1fd`.
- Renderer SHA-256: `a059f3dfe3005710b8e7f1fc3ba66b072956d540f9cf6920723e19c41fe60151`.

Fresh independent connected review accepted the implementation, tests and GREEN
freezer. After a passing isolation probe, root's full isolated GREEN completed
with **2,623 passed / 0 failed** and `FULL_SUITE_EXIT=0`, including all 10 new layout
assertions. Recursive shell syntax and all module contract checks passed. The
unit-test process is terminal; no unit workload remains live.

The 409-file GREEN snapshot manifest SHA-256 is
`58b08d715a55f7dd6fe34755c4997ac9cbd7d853c1e7d7cacfe20900dd628054`.
The `green-r1/full-suite-r1.log` SHA-256 is
`57721c72ac7ce3301d82f1120739f362ba8129bec01314ae5dd2e8ac3b7bdccf`.

## Native rendering and preview corrections

The native enclosure probe passed, but the first 600px attempt failed before
Plymouth launched. Xvfb reported a segmentation fault in the NVIDIA EGL stack,
then aborted with return code -6; the preview command exited 1. Private artifacts
`preview-600-r1/xvfb.stderr` and `preview-600-r1/result.json` record the failure and
`callbacks_completed=false`. That attempt never loaded the renderer. GREEN
remains 2,623/0.

Root stopped the initial attempts and informed the user. The r1 abort was not
contained by the preview isolation, because crash handling is host-wide: the
host's systemd-coredump recorded the r1 crash and KDE DrKonqi processing
started. Whether a desktop crash notification was displayed is not confirmed.
Host crash reporting was not changed. Reviewed r2 graphics isolation then passed
its probe and an Xvfb-only check: GLX was absent, no GPU driver mappings were
found and Xvfb exited cleanly. Host crash records show no later Xvfb crash.

The r2 600px attempt launched Plymouth and produced a visible empty-entry prompt
in `preview-600-r2/empty.png`. It captured states through the message, but the
sequence was incomplete: hide-message timed out after 8 seconds, and the
controller recorded `callbacks_completed=false` and exited 1. Pixel analysis
confirms the artwork is present and identical across all four existing r2 images;
the timeout does not imply damaged captures. It cleaned up all
children; the daemon required SIGKILL after its TERM timeout, while Xvfb exited
0. No new crash stack was reported and no process remains live.

The reviewed r3 controller drained PTY output and completed the 600px callback
sequence with `callbacks_completed=true`, exit 0. It captured 23,892 PTY bytes
with EOF, no error and no truncation; the daemon and Xvfb both exited 0. The stall
was resolved without raising timeouts or changing production, consistent with
the earlier PTY-backpressure hypothesis.

Initial presentation of the r3 images led to a mistaken damage-only/missing-content
inference. Both reviewers independently repeated raw-PNG pixel analysis and
corrected it: all six captures retain identical, present masthead artwork; active
prompt pixels match at y=525..541, five masked glyphs occupy y=570..575 and message
pixels occupy y=566..582. Hiding the message restores the masked state, and normal
states clear the prompt and entry. The earlier rendering-defect inference is
retracted; it came from image presentation, not missing pixels in the artifacts.

The completed r3 matrix covers actual 1920px-wide X11 windows at 600, 768 and
1080px heights. Each run completed the callback sequence and exited 0; all ask
clients, Plymouth and Xvfb exited 0. No workload or process handle remains live.
Root checked the raw PNGs; independent decoded-PNG review verified all six states
at all three heights: identical artwork, identical active prompts, exactly five
masked glyphs, exact lower-row restoration after hiding the message and clear
normal states. The only nonzero operational setup responses were expected initial
daemon-readiness pings at 600/1080px; the completed callback commands succeeded.

| Window height | Prompt pixel rows | Masked/hidden bottom | Message bottom | Normal prompt/entry pixels |
| --- | --- | --- | --- | --- |
| 600 | 525–541 | 575 | 582 | 0 |
| 768 | 693–709 | 743 | 750 | 0 |
| 1080 | 1005–1021 | 1055 | 1062 | 0 |

These are observed non-background pixel bounds, not the full Image.Text image
rectangle used by layout arithmetic. Evidence is in `preview-{600,768,1080}-r3/`
under the private evidence root. It includes blank entry, five synthetic masked
characters, the message, hiding the message and returning to normal. The unused
r4 capture variant was never executed; no production or test change was needed.
Callback completion alone was not treated as sufficient without rendered pixels.

## Recommendation and limits

Root accepted the independently reviewed evidence: close finding 4 and make a
meaningful local commit as thiva2k. Publication remains pending the user's
milestone review. The next module-local audit repair is Plymouth's unchecked
prior-default-theme read (the Plymouth portion of finding 6); it needs its own
design, tests-first reproduction and review under RFC-0032 before implementation.

The existing shared bullet/message row remains; arbitrary long text, oversized
text blocks, multihead and dynamic mode changes are not newly qualified. These
isolated software-X11 results do not establish encrypted-boot behavior, initramfs
propagation or an exact distro/module support tuple. No host theme or boot
configuration was changed. No new commit, publication or milestone completion
is claimed by this report.
