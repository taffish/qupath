# taf-qupath

`taf-qupath` packages [QuPath](https://github.com/qupath/qupath) 0.7.0 for
digital pathology and bioimage analysis. It preserves the complete official
Linux application, including the bundled Java runtime, Bio-Formats,
OpenSlide, OME-Zarr, ImageJ, Groovy scripting, processing, SVG, training, and
DJL components.

The app exposes two complementary surfaces:

- the official `QuPath` command for headless Groovy scripts, projects, images,
  and OME-TIFF/OME-Zarr conversion;
- `qupath-gui`, which runs the native JavaFX desktop application through
  Xvfb, x11vnc, and noVNC for access from a host browser.

Package identity:

- name: `qupath`
- command: `taf-qupath`
- version: `0.7.0-r1`
- TAFFISH packaging license: Apache-2.0
- upstream license: GPL-3.0-or-later
- native platform: `linux/amd64`

## Scope

Included upstream functions cover interactive whole-slide viewing and
annotation, brightfield and fluorescence analysis, object and pixel
classification, project workflows, Groovy batch scripting, and image export.
The command line additionally provides `script` and `convert-ome`.

The official release also contains its core reader and analysis extensions.
QuPath's separate extension catalog is not preinstalled wholesale: optional
extensions and model files have their own versions, licenses, downloads, and
hardware requirements. Install only extensions you trust into a persistent
user directory.

## Installation

```sh
taf update
taf install qupath
```

Install the exact release with:

```sh
taf install qupath 0.7.0-r1
```

## GUI Quick Start Without Data

The built-in demo generates a local PNG, opens it in QuPath, and requires no
network or test dataset. It uses an isolated, temporary QuPath preference root
so the demo opens directly without changing the user's persistent preferences:

```sh
TAFFISH_CONTAINER_BACKEND=docker \
TAFFISH_DOCKER_RUN_ARGS="-p 127.0.0.1:8765:5801" \
taf-qupath qupath-gui --host-port 8765 --demo
```

Wait for `QuPath GUI is ready.`, then open:

```text
http://127.0.0.1:8765/vnc.html?autoconnect=1&resize=scale
```

Press Ctrl-C in the launching terminal to stop the whole GUI session. The
helper prints a stopping confirmation and cleans up QuPath, noVNC, x11vnc,
twm, and Xvfb.

Podman uses the corresponding runtime variable:

```sh
TAFFISH_CONTAINER_BACKEND=podman \
TAFFISH_PODMAN_RUN_ARGS="-p 127.0.0.1:8765:5801" \
taf-qupath qupath-gui --host-port 8765 --demo
```

## Open Real Images and Projects

Run from a directory in which the input path is available to the container.
Pass upstream QuPath arguments after the helper's `--` boundary:

```sh
TAFFISH_DOCKER_RUN_ARGS="-p 127.0.0.1:8765:5801" \
taf-qupath qupath-gui --host-port 8765 -- --image slide.svs
```

Open a QuPath project:

```sh
TAFFISH_DOCKER_RUN_ARGS="-p 127.0.0.1:8765:5801" \
taf-qupath qupath-gui --host-port 8765 -- --project study.qpproj
```

If a different host port is mapped, set `--host-port` to that host-side port;
`--port` is the noVNC port inside the container. See all helper options with:

```sh
taf-qupath qupath-gui --help
```

With the current generated wrapper, a GUI image or project path containing
spaces needs the documented literal-quote form so the inner command boundary
receives one argument:

```sh
taf-qupath qupath-gui -- --image '"slides/case 01.svs"'
```

For a remote machine, keep the published port on remote localhost and tunnel
it before opening the URL locally:

```sh
ssh -N -L 8765:127.0.0.1:8765 user@server
```

The default VNC session has no password because examples bind it only to
`127.0.0.1`. Use `--password` if the session crosses an access-controlled
network boundary; do not publish an unauthenticated noVNC port broadly. A
password passed as a command-line argument can remain in shell history or
runtime process metadata, so prefer localhost plus SSH tunneling for sensitive
work and follow site policy for credential handling.

Apptainer shares the host network namespace and does not use Docker-style
`-p` port publishing. On a native amd64 host, bind explicitly to loopback and
keep the displayed host port equal to the listening port:

```sh
taf-qupath qupath-gui --bind-address 127.0.0.1 --port 5801 \
  --host-port 5801 --demo
```

Apptainer does not provide the Docker/Podman amd64-emulation compatibility
path on an arm64 host; use an amd64 execution environment. Port conflicts,
firewall rules, and remote SSH access remain site responsibilities.

## Command Line and Batch Use

Show upstream identity and help through the default command:

```sh
taf-qupath -- --version
taf-qupath -- --help
```

For upstream subcommands, explicitly name `QuPath` so TAFFISH command mode does
not interpret `script` or `convert-ome` as another container executable:

```sh
taf-qupath QuPath script analysis.groovy --image slide.svs
taf-qupath QuPath convert-ome input.svs output.ome.tif
```

Use a `.groovy` file for non-trivial code. Complex inline `-c` expressions can
contain whitespace, quotes, and shell metacharacters that are not guaranteed
to survive every generated-wrapper shell boundary unchanged; this is a
wrapper argument boundary, not a missing QuPath scripting feature.

Useful upstream help:

```sh
taf-qupath QuPath script --help
taf-qupath QuPath convert-ome --help
```

`script` does not save project data unless requested with upstream `--save`.
`convert-ome` writes `.ome.tif`/`.ome.tiff` or `.ome.zarr`, refuses an existing
output by default, and supports crop, series, z/timepoint, tiling, pyramid, and
compression options.

## Inputs, Outputs, and Persistence

Common inputs include whole-slide images, ordinary microscopy images, QuPath
`.qpproj` projects, and Groovy scripts. Reader availability and metadata
quality depend on the file format and producer; verify important proprietary
formats with representative files.

Projects, annotations, measurements, rendered images, OME exports, and script
outputs are written where directed by QuPath. Keep input and output paths in a
host directory made visible by the selected TAFFISH backend.

QuPath's configurable user directory contains optional extensions, scripts,
styles, colormaps, and logs. For persistent optional extensions, mount a host
directory, for example `-v "$PWD/qupath-user:/qupath-user"`, and select
`/qupath-user` as the QuPath user directory in Preferences. Java preferences
are separate from that directory and persist only when the container home is
persisted by the runtime configuration.

## Container Contents and Provenance

The image retains the official `QuPath-v0.7.0-Linux.tar.xz` application without
removing its JRE, application JARs, Javadocs, or dependency licenses. Runtime
GUI packages add Xvfb, twm, x11vnc, noVNC, websockify, D-Bus, fonts, and the
GTK/X11 libraries required by JavaFX.

Provenance is recorded at:

```text
/usr/share/qupath-taffish/source.txt
/usr/share/qupath-taffish/debian-packages.tsv
```

The corresponding upstream v0.7.0 source archive is included at:

```text
/usr/share/qupath-source/qupath-v0.7.0-source.tar.gz
```

Upstream and third-party license materials remain under
`/opt/QuPath/lib/app/` and `/opt/QuPath/lib/app/licenses/`.

## Platform and Resource Notes

The official v0.7.0 Linux launcher, bundled JRE, JavaFX JARs, and native image
libraries are x86-64. The app therefore declares native `linux/amd64` only.
On Apple Silicon or another arm64 Docker/Podman host, the wrapper requests
`--platform linux/amd64`; this is emulation, not native arm64 support, and GUI
startup or intensive analysis may be slower.

QuPath can be memory-intensive on whole-slide images. Its official launcher
limits the JVM to 50% of visible container memory. Adjust container memory at
the backend level when working with large images. The packaged GUI uses
software OpenGL for portable noVNC operation; GPU/model-specific DJL workflows
may need additional upstream extensions, models, and runtime configuration.

## Boundaries

- QuPath is an upstream research application and is not a medical diagnostic
  device; validate methods, parameters, and outputs for the intended study.
- `--quiet` is used by `qupath-gui` to suppress first-run/update dialogs and
  automatic update checks. Manual extension and update operations can use the
  network when the container is allowed network access.
- The container does not embed a general web browser. Open documentation links
  in the host browser if Java's desktop-link action is unavailable remotely.
- noVNC provides pixels, keyboard, and pointer access; native drag-and-drop
  from the host desktop is not equivalent to a local QuPath installation.
- Automated smoke tests cover identity, bundled components, real Groovy image
  handling, OME-TIFF conversion, modal-free demo GUI readiness, and signal
  cleanup. Desktop QA also covers a real zoom interaction and current-viewer
  PNG export. It does not replace visual review or scientific validation on
  production slides.

## License and Citation

TAFFISH packaging files use Apache-2.0. QuPath remains GPL-3.0-or-later and its
bundled dependencies keep their respective terms and notices.

For scientific use, cite:

> Bankhead P, Loughrey MB, Fernandez JA, et al. QuPath: Open source software
> for digital pathology image analysis. Scientific Reports 7, 16878 (2017).

DOI: [10.1038/s41598-017-17204-5](https://doi.org/10.1038/s41598-017-17204-5)
