qupath 0.7.1-r1

Purpose:
  Digital pathology and bioimage analysis, headless scripts, OME conversion,
  and the upstream QuPath desktop in a browser.

Usage:
  taf-qupath -- --version
  taf-qupath QuPath script analysis.groovy
  taf-qupath QuPath script --image input.tif analysis.groovy
  taf-qupath QuPath convert-ome input.tif output.ome.tif --compression LZW
  taf-qupath QuPath convert-ome input.tif output.ome.zarr --no-parallelize

Inputs and outputs:
  Supply a local image, a .qpproj project, or a trusted Groovy script.
  Outputs include converted images, saved projects, annotations and measurements.
  Keep input/project files and output folders in the mounted working directory.
  Add --overwrite only when replacing an intended conversion output.

Browser desktop:
  Docker:
    TAFFISH_CONTAINER_BACKEND=docker TAFFISH_DOCKER_RUN_ARGS='-p 127.0.0.1:8765:5801' taf-qupath qupath-gui --host-port 8765 --demo
  Podman:
    TAFFISH_CONTAINER_BACKEND=podman TAFFISH_PODMAN_RUN_ARGS='-p 127.0.0.1:8765:5801' taf-qupath qupath-gui --host-port 8765 --demo
  Apptainer (native Linux):
    TAFFISH_CONTAINER_BACKEND=apptainer taf-qupath qupath-gui --bind-address 127.0.0.1 --port 8765 --host-port 8765 --demo
  Open http://127.0.0.1:8765/vnc.html?autoconnect=1&resize=scale after ready.
  For a remote host: ssh -N -L 8765:127.0.0.1:8765 USER@HOST
  No TLS is provided. Use host loopback/SSH, never a public unprotected port.
  A VNC password is not transport encryption. Prefer --password-file secret.txt.
  Ctrl-C stops the session; keep --log-dir logs when diagnosing a failure.

GUI options:
  --demo                  Open a synthetic image; do not add upstream arguments.
  -- --image input.tif    Open your image instead of --demo.
  -- --project data.qpproj Open a project instead of --demo.
  --state-dir state       Use an existing writable preferences/cache directory.
  --allow-network         Enable online sources; requires --state-dir.
  --geometry 1440x900      Desktop width 1200..3840, height 768..2160.
  --java-xmx 4g           Set the Java heap limit.
  --outdir output         Set working/output directory; default current directory.
  Private temporary state is removed on exit; save projects into your workdir.

Optional CPU engines and models:
  Ordinary image analysis does not require a downloaded deep-learning engine.
  taf-qupath qupath-resources catalog
  mkdir -p qupath-resources
  taf-qupath qupath-resources install --resource pytorch-cpu-linux-amd64-djl-0.41.0 --resource-root "$PWD/qupath-resources" --rights-reviewed --dry-run
  Repeat with --allow-network instead of --dry-run to download explicitly.
  taf-qupath qupath-resources list --resource-root "$PWD/qupath-resources"
  taf-qupath qupath-resources run --resource-root "$PWD/qupath-resources" --engine pytorch-cpu-linux-amd64-djl-0.41.0--2.7.1 -- QuPath script analysis.groovy
  Engine selection is explicit. A model still needs an explicit local script path.
  Repeat install to resume/skip a verified member. Never delete an active lock.
  A bad library fails closed; restore its original bytes or choose a new root.
  Shared roots need a read-only bind; personal/site recipes are in the README.
  Only load trusted JARs, scripts and models, after checking their separate rights.

Immediate notes:
  Linux native package: amd64. Docker/Podman select linux/amd64 automatically.
  Current wrapper arguments need literal shell quotes for spaces/metacharacters:
    taf-qupath QuPath convert-ome '"input with spaces.png"' '"output with spaces.ome.tif"'
  GUI defaults to offline preferences; use backend network isolation when required.
  External extensions and production-model scientific accuracy are separate.
  Upstream option-parse ERROR messages can return exit 0; check logs and outputs.

More help:
  taf-qupath -- --help
  taf-qupath QuPath script --help
  taf-qupath QuPath convert-ome --help
  taf-qupath qupath-gui --help
  taf-qupath qupath-resources --help
  https://github.com/taffish/qupath

Wrapper options:
  taf-qupath --help       Show this usage help.
  taf-qupath --version    Show wrapper version.
  taf-qupath --compile    Print the generated shell without running the tool.
