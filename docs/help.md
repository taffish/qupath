taf-qupath 0.7.0-r1

Purpose:
  Run the official QuPath headless command or browser-accessible desktop GUI.

Usage:
  taf-qupath -- --help
  taf-qupath QuPath script [OPTIONS] [SCRIPT]
  taf-qupath QuPath convert-ome [OPTIONS] INPUT OUTPUT
  taf-qupath qupath-gui [GUI-OPTIONS] [-- QUPATH-ARGS...]
GUI demo without input data:
  TAFFISH_CONTAINER_BACKEND=docker \
  TAFFISH_DOCKER_RUN_ARGS="-p 127.0.0.1:8765:5801" \
  taf-qupath qupath-gui --host-port 8765 --demo

  Wait for "QuPath GUI is ready.", then open:
  http://127.0.0.1:8765/vnc.html?autoconnect=1&resize=scale

Open a real image or project:
  TAFFISH_DOCKER_RUN_ARGS="-p 127.0.0.1:8765:5801" \
  taf-qupath qupath-gui --host-port 8765 -- --image slide.svs

  TAFFISH_DOCKER_RUN_ARGS="-p 127.0.0.1:8765:5801" \
  taf-qupath qupath-gui --host-port 8765 -- --project study.qpproj

  Space-containing path: taf-qupath qupath-gui -- --image '"case 01.svs"'

GUI controls:
  --demo             Generate and open a local test image
  --geometry WxH     Set virtual desktop size; default 1440x900
  --host-port PORT   Print the host-side mapped port in the URL
  --password PASS    Require a VNC password
  qupath-gui --help  Show every GUI helper option
  Ctrl-C             Stop QuPath and all GUI service processes

Remote access:
  Keep the server port bound to 127.0.0.1, then tunnel it:
  ssh -N -L 8765:127.0.0.1:8765 user@server

Apptainer:
  It shares the host network namespace and has no Docker-style -p mapping.
  On amd64, bind to 127.0.0.1 and keep --host-port equal to --port; there is
  no Docker/Podman-style amd64 emulation on an arm64 host.

Headless scripting:
  taf-qupath QuPath script analysis.groovy --image slide.svs
  taf-qupath QuPath script --help
  Use a .groovy file; complex inline -c code is wrapper-shell-sensitive.

OME conversion:
  taf-qupath QuPath convert-ome input.svs output.ome.tif
  taf-qupath QuPath convert-ome --help

Upstream identity:
  taf-qupath -- --version
  taf-qupath -- --help

Packaged commands:
  QuPath          Official GUI, script, project, and conversion launcher
  qupath-gui      Xvfb/x11vnc/noVNC desktop-session helper

Inputs and outputs:
  Inputs include microscopy/whole-slide images, .qpproj projects, and Groovy
  scripts. Outputs are written to paths selected by the GUI or CLI command.
  Keep all needed paths in directories visible to the container backend.

Extensions and network:
  Bio-Formats, OpenSlide, OME-Zarr, ImageJ, processing, SVG, training, and DJL
  are included. Optional catalog extensions/models are not and may download.

Platform and resources:
  Native platform is linux/amd64. Docker/Podman on arm64 uses amd64 emulation,
  which may be slower. Whole-slide images can need substantial RAM; the
  launcher uses at most 50% of visible container memory by default.

Security and boundaries:
  Bind noVNC to host 127.0.0.1 as shown. Use --password for any controlled
  non-local exposure. QuPath is for research use, not clinical diagnosis.
  The container has no general browser; open documentation in the host browser.
  A --password value can remain in shell history or runtime process metadata.

Wrapper options:
  taf-qupath --help       Show this TAFFISH help
  taf-qupath --version    Show the TAFFISH wrapper version
  taf-qupath --compile    Print generated wrapper code
  taf-qupath -- --help    Pass option-leading help to QuPath

Documentation:
  https://github.com/taffish/qupath
  https://qupath.readthedocs.io/en/stable/
