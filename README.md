# taf-qupath

[QuPath](https://qupath.github.io/) 0.7.1 for digital pathology and bioimage
analysis: the complete official Linux application, headless Groovy scripts,
OME-TIFF/OME-Zarr conversion, and its native JavaFX desktop through noVNC.

Package: `qupath 0.7.1-r1`; command: `taf-qupath`; native platform:
`linux/amd64`. TAFFISH packaging is Apache-2.0; QuPath is GPL-3.0-or-later.
No upstream analysis or scoring code is modified.

## Install and command-line use

```sh
taf update
taf install qupath 0.7.1-r1
taf-qupath --help
taf-qupath -- --version
taf-qupath QuPath script analysis.groovy
taf-qupath QuPath script --image input.tif analysis.groovy
taf-qupath QuPath convert-ome input.tif output.ome.tif --compression LZW
taf-qupath QuPath convert-ome input.tif output.ome.zarr --no-parallelize
```

Name `QuPath` explicitly before upstream subcommands. The wrapper's
`-- --help` shows upstream help; `--help` shows concise usage for this package.
Use a trusted script file rather than a complicated inline Groovy expression.
Project scripts need upstream `--save` when their changes should be persisted.

Upstream 0.7.1 logs invalid command-line options as `ERROR` but can still exit
with status 0. Do not treat that status alone as proof of a valid command:
check diagnostics and expected output files. Missing input and refused
conversion overwrite do return nonzero. This packaging preserves that behavior.

The current TAFFISH command boundary needs **literal shell quoting** for paths
containing spaces or metacharacters, in addition to the outer shell's quoting:

```sh
taf-qupath QuPath convert-ome '"input with spaces.png"' '"output with spaces.ome.tif"'
taf-qupath QuPath script '"analysis with spaces.groovy"'
```

These examples assume filenames without embedded double quotes or shell
expansion characters. For arbitrary names, use a Groovy script and a safe
working-directory alias; do not interpolate untrusted names into shell code.

## Browser desktop

Docker:

```sh
TAFFISH_CONTAINER_BACKEND=docker \
TAFFISH_DOCKER_RUN_ARGS='-p 127.0.0.1:8765:5801' \
taf-qupath qupath-gui --host-port 8765 --demo
```

Podman:

```sh
TAFFISH_CONTAINER_BACKEND=podman \
TAFFISH_PODMAN_RUN_ARGS='-p 127.0.0.1:8765:5801' \
taf-qupath qupath-gui --host-port 8765 --demo
```

Apptainer on a native Linux host uses the host network, not `-p`:

```sh
TAFFISH_CONTAINER_BACKEND=apptainer \
taf-qupath qupath-gui --bind-address 127.0.0.1 \
  --port 8765 --host-port 8765 --demo
```

Wait for `qupath-gui: ready;`, then open
[the local desktop](http://127.0.0.1:8765/vnc.html?autoconnect=1&resize=scale).
For a remote host, forward that same host port before opening the local URL:

```sh
ssh -N -L 8765:127.0.0.1:8765 USER@HOST
```

No TLS is provided. Publish only to host loopback and use SSH for remote access.
A VNC password is authentication, **not encryption**. Prefer
`--password-file secret.txt` over a password in command history; keep that
file private and readable only by you. Never expose an unauthenticated session
on a public interface.
The desktop can reveal image names, paths, annotations and project metadata;
share access only with authorized viewers.

Press Ctrl-C in the launching terminal, or close the main QuPath window, to
stop. The helper supervises QuPath, Xvfb, Openbox, x11vnc and websockify.
Only a confirmed cleanup prints `stopped; owned`; cleanup failures retain
diagnostics and return failure. Use `--log-dir logs` to retain component logs.
Do not delete session directories or lock files while their process is active.

Replace `--demo` with an upstream image or project argument after `--`:

```sh
taf-qupath qupath-gui --host-port 8765 -- --image slide.svs
taf-qupath qupath-gui --host-port 8765 -- --project study.qpproj
taf-qupath qupath-gui --host-port 8765 -- --image '"slides/case 01.svs"'
```

Keep the appropriate backend port settings from the examples above.
`--demo` generates a synthetic image offline; it cannot be combined with
upstream image/project arguments. The desktop defaults to 1440×900; use
`--geometry` within 1200×768 to 3840×2160 and noVNC scaling for a narrow window.

## Inputs, outputs and persistent state

Run in a mounted working directory containing inputs and writable output
locations. Inputs include microscopy/whole-slide images, `.qpproj` projects
and Groovy scripts. Outputs include saved projects, annotations, measurements,
viewer exports and converted images. Proprietary formats require representative
data validation; reader availability alone does not establish scientific fidelity.

By default GUI preferences, caches and temporary files are session-private and
removed on exit. Save work into the mounted working directory, not the temporary
home. For persistent preferences/cache, first create an existing writable directory:

```sh
mkdir -p qupath-state
taf-qupath qupath-gui --state-dir qupath-state --host-port 8765 -- --image slide.svs
```

Use the port settings above. `--state-dir` persists Java preferences and cache;
QuPath's configurable **user directory** for extensions/scripts is separate.
Select a mounted directory in Preferences if those should persist.
The helper never deletes your explicit state directory.

GUI online sources are opt-in with `--allow-network --state-dir qupath-state`.
Default offline preferences suppress implicit update/download operations, but
are not a security sandbox: use backend network isolation when required.
Only load trusted JARs, Groovy scripts and models.

The GUI defaults to `--java-xmx 4g`; increase it within the backend's memory
limit for large slides. This option controls the helper's Java heap settings.
Standalone `QuPath` retains the official launcher defaults.
Rendering uses software OpenGL; no GPU inference profile is promised.

## Optional engines and shared model resources

Normal image viewing, scripting and classical analysis need **no downloaded
deep-learning engine**. The official bundle includes the DJL extension and Java
interfaces, but not CPU native engines or scientific models.

`qupath-resources` provides explicit, versioned installation and whole-library
verification. Nothing is selected or downloaded automatically. Bundled recipes:

| Exact recipe ID | Engine | Download / installed payload |
| --- | --- | --- |
| `pytorch-cpu-linux-amd64-djl-0.41.0` | PyTorch 2.7.1 CPU | about 116 / 452 MB |
| `tensorflow-cpu-linux-amd64-djl-0.41.0` | TensorFlow 2.16.1 CPU | about 149 / 632 MB |

Decimal MB; allow space for both the download cache and installed payload,
plus the default 1 GiB reserve. These payloads are **not embedded in the image**.
An engine is not a trained model, and a model is not supplied by selecting it.
Use a personal path such as `$PWD/qupath-resources`, or a site path such as
`/srv/qupath-resources`. An administrator prepares the shared copy once;
ordinary users bind that same copy read-only rather than installing duplicates.

```sh
taf-qupath qupath-resources catalog
mkdir -p qupath-resources
taf-qupath qupath-resources install --resource pytorch-cpu-linux-amd64-djl-0.41.0 --resource-root "$PWD/qupath-resources" --rights-reviewed --dry-run
taf-qupath qupath-resources install --resource pytorch-cpu-linux-amd64-djl-0.41.0 --resource-root "$PWD/qupath-resources" --rights-reviewed --allow-network
taf-qupath qupath-resources list --resource-root "$PWD/qupath-resources"
taf-qupath qupath-resources run --resource-root "$PWD/qupath-resources" --engine pytorch-cpu-linux-amd64-djl-0.41.0--2.7.1 -- QuPath script analysis.groovy
```

These examples assume the working-directory path contains no spaces or shell
metacharacters. Otherwise use the literal-quote convention above.
Resource roots must already exist and be absolute. An administrator owns
installation; consumers need only read/traverse permission. The installer
publishes directories as 0755 and files as 0644 after size/hash checks.
`--rights-reviewed` records your acknowledgement, not a license grant.

To reuse a shared library, explicitly bind it read-only. Docker example:

```sh
TAFFISH_CONTAINER_BACKEND=docker \
TAFFISH_DOCKER_RUN_ARGS='-v /srv/qupath-resources:/resources:ro' \
taf-qupath qupath-resources run --resource-root /resources \
  --engine pytorch-cpu-linux-amd64-djl-0.41.0--2.7.1 -- QuPath script analysis.groovy
```

For Podman use `TAFFISH_PODMAN_RUN_ARGS` and the same bind; for Apptainer use
`TAFFISH_APPTAINER_RUN_ARGS='--bind /srv/qupath-resources:/resources:ro'`.
There is no implicit home/system discovery or fallback library.
When site policy disables Apptainer's automatic bind paths, explicit online
preparation may also require `--bind /etc/resolv.conf:/etc/resolv.conf:ro` in
`TAFFISH_APPTAINER_RUN_ARGS` for DNS. Keep certificate verification enabled;
offline runs need no DNS or network access.
`run` verifies **every installed member** before starting the selected engine,
then sets its upstream native-library path. It does not rewrite scientific
arguments or choose a model. Supply the prepared model's path in your script;
`--model recipe-id--version` additionally verifies your explicit selection.
Shared `run` is offline and rejects GUI `--allow-network`.

### Local files, site recipes and recovery

For offline preparation, obtain the exact recipe files in advance and replace
`--allow-network` with `--source-dir /absolute/source-directory`.
For bundled engine recipes, source filenames are the recipe's `name` fields;
their contents are the pinned compressed acquisition bytes, not unpacked files.

To register your own already acquired model, prepare a JSON spec:

```json
{
  "id": "my-reviewed-model",
  "version": "1",
  "source": "https://provider.example/model",
  "binding": {"kind": "model", "format": "torchscript"},
  "files": [{"name": "model.pt", "url": "https://provider.example/model.pt"}]
}
```

The example URL is a placeholder, not a download service. Pin reviewed local
bytes and an actual license/permission notice, then install the resulting recipe:

```sh
taf-qupath qupath-resources pin --spec model-spec.json --source-dir "$PWD/acquired-model" --license-file MODEL-LICENSE.txt --rights-reviewed > model-recipe.json
taf-qupath qupath-resources install --recipe model-recipe.json --source-dir "$PWD/acquired-model" --resource-root "$PWD/qupath-resources" --rights-reviewed
```

A locally computed checksum establishes repeatable identity, not provider
authenticity. Model formats are recorded, not converted; archives are stored
as opaque files, never automatically extracted or executed.
The helper does not turn incompatible models into QuPath-compatible models.

Repeat the same install to resume a verified partial download or reuse a complete
member. A pinned ID cannot be replaced by different bytes. New revisions require
a new ID/version. A corrupt member causes existing installs, new installs and
`run` to fail, without deleting prior members or old staging recovery directories.
Restore the exact original bytes/permissions from a trusted backup, or prepare
a new clean root. Do not delete `.install.lock`: its persistent inode uses a
kernel lock, released when the process exits. Unknown/unsafe control entries
fail explicitly. File locking and atomic no-replace publication are required;
unsupported shared filesystems must be prepared on a supported local filesystem
and copied intact while idle.

## Scope, licensing and provenance

The image retains the official runtime, Bio-Formats, OpenSlide, OME-Zarr, ImageJ,
Groovy, processing, SVG, training and DJL components, bundled JRE/Javadocs and
dependency notices. The separate extension catalog (including InstanSeg,
WSInfer, StarDist, OMERO and Py4J) is **not installed wholesale**. These are
independently versioned applications/integrations with their own requirements;
installing a CPU engine does not install such an extension.

QuPath's GPL does not license every model, image, remote service or native-engine
dependency. PyTorch, TensorFlow, DJL and their transitive components retain their
own terms. Check the recorded notices and provider terms before downloading,
commercial use or cross-user sharing. Model licenses may be more restrictive.
The packaging provides mechanisms, not authorization to redistribute data.

Runtime provenance:
`/usr/share/qupath-taffish/source.txt` and
`/usr/share/qupath-taffish/debian-packages.tsv`.
Corresponding official source:
`/usr/share/qupath-source/qupath-v0.7.1-source.tar.gz`.
Upstream notices remain in `/opt/QuPath/lib/app/` and its `licenses/` directory.

The official Linux runtime is x86-64. Docker/Podman on another architecture
request amd64 emulation, which is slower and is not native ARM64 support.
Native host drag-and-drop is not equivalent to browser desktop access.
External documentation links should be opened in the host browser if a desktop
browser is unavailable. QuPath is a research application, not a medical
diagnostic device; validate methods and outputs for your study.

## Local checkout (maintainers)

Short commands can use `taf run -b docker QuPath --version`. In TAFFISH 0.12.0,
the audited long-running `taf run` path buffered startup messages and returned
1 after Ctrl-C, although the owned session was cleaned. Use the generated
wrapper for interactive development instead; installed users use `taf-qupath`.

```sh
taf build
TAFFISH_CONTAINER_BACKEND=docker \
TAFFISH_DOCKER_RUN_ARGS='-p 127.0.0.1:8765:5801' \
./target/taf-qupath-v0.7.1-r1 qupath-gui --host-port 8765 --demo
```

The installed/generated wrapper path is separately tested for immediate
startup output, Ctrl-C/TERM status and cleanup. Do not infer those semantics
from a successful short `taf run`.

## Citation and upstream help

Bankhead P, Loughrey MB, Fernandez JA, et al. QuPath: Open source software for
digital pathology image analysis. *Scientific Reports* 7, 16878 (2017).
[DOI: 10.1038/s41598-017-17204-5](https://doi.org/10.1038/s41598-017-17204-5).

[QuPath manual](https://qupath.readthedocs.io/en/stable/) ·
[Upstream 0.7.1 release](https://github.com/qupath/qupath/releases/tag/v0.7.1)
