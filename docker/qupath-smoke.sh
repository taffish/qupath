#!/bin/sh
set -eu

mode="${1:-}"

identity() {
    command -v QuPath >/dev/null
    command -v qupath-gui >/dev/null
    command -v Xvfb >/dev/null
    command -v x11vnc >/dev/null
    command -v xdotool >/dev/null
    command -v websockify >/dev/null
    command -v dbus-run-session >/dev/null
    command -v timeout >/dev/null
    test "$(dpkg --print-architecture)" = amd64
    version="$(QuPath --version 2>&1)"
    printf '%s\n' "$version" | grep -F 'QuPath v0.7.0' >/dev/null
    printf '%s\n' "$version" | grep -F 'Latest commit tag: "04ccfa4"' >/dev/null
    QuPath --help 2>&1 | grep -F 'convert-ome' >/dev/null
    QuPath script --help 2>&1 | grep -F 'Runs script for a given image or project.' >/dev/null
    QuPath convert-ome --help 2>&1 | grep -F 'Converts an input image to OME-TIFF or OME-Zarr.' >/dev/null
    qupath-gui --help | grep -F 'QuPath desktop application through noVNC' >/dev/null
    test -s /opt/QuPath/lib/app/qupath-extension-bioformats-0.7.0.jar
    test -s /opt/QuPath/lib/app/qupath-extension-openslide-0.7.0.jar
    test -s /opt/QuPath/lib/app/qupath-extension-djl-0.4.2.jar
    test -s /opt/QuPath/lib/app/qupath-extension-training-0.1.0.jar
    test -s /opt/QuPath/lib/app/LICENSE
    test -s /opt/QuPath/lib/app/licenses/THIRD-PARTY.txt
    test -s /usr/share/qupath-source/qupath-v0.7.0-source.tar.gz
    echo '5cd23875aa49a90d652726ddca0d06338c67084a005e453c39f0d7125623448e  /usr/share/qupath-source/qupath-v0.7.0-source.tar.gz' | sha256sum -c - >/dev/null
    grep -Fx 'upstream_commit=04ccfa4fb7d43e9b566393e08e83690b72248d44' \
      /usr/share/qupath-taffish/source.txt >/dev/null
    grep -Fx 'architecture=amd64' /usr/share/qupath-taffish/source.txt >/dev/null
    ! ldd /opt/QuPath/bin/QuPath | grep -F 'not found'
}

core() {
    tmp="/tmp/taf-qupath-core-$$"
    trap 'rm -rf "$tmp"' 0 1 2 3
    mkdir -p "$tmp/home"
    HOME="$tmp/home" QuPath script -a "$tmp/input.png" -c \
      'def img=new java.awt.image.BufferedImage(512,384,java.awt.image.BufferedImage.TYPE_INT_RGB); def g=img.createGraphics(); g.setColor(java.awt.Color.WHITE); g.fillRect(0,0,512,384); g.setColor(java.awt.Color.RED); g.fillOval(64,64,180,180); g.setColor(java.awt.Color.BLUE); g.fillRect(280,96,150,190); g.dispose(); javax.imageio.ImageIO.write(img,"PNG",new File(args[0])); println("QUPATH_SCRIPT_OK")' \
      >"$tmp/script.log" 2>&1
    grep -Fx 'QUPATH_SCRIPT_OK' "$tmp/script.log" >/dev/null
    test -s "$tmp/input.png"
    HOME="$tmp/home" QuPath script --image "$tmp/input.png" -c \
      'println("IMAGE_SIZE=" + getCurrentServer().getWidth() + "x" + getCurrentServer().getHeight())' \
      >"$tmp/image-script.log" 2>&1
    grep -Fx 'IMAGE_SIZE=512x384' "$tmp/image-script.log" >/dev/null
    HOME="$tmp/home" QuPath convert-ome "$tmp/input.png" "$tmp/output.ome.tif" \
      --overwrite --no-parallelize --tile-size 128 --compression LZW \
      >"$tmp/convert.log" 2>&1
    test -s "$tmp/output.ome.tif"
    magic="$(od -An -tx1 -N4 "$tmp/output.ome.tif" | tr -d ' \n')"
    case "$magic" in 49492a00|4d4d002a) ;; *) echo "unexpected TIFF magic: $magic" >&2; exit 1 ;; esac
    grep -F 'written in' "$tmp/convert.log" >/dev/null
}

gui() {
    tmp="/tmp/taf-qupath-gui-$$"
    mkdir -p "$tmp"
    pid=
    trap 'test -z "$pid" || kill "$pid" 2>/dev/null || true; rm -rf "$tmp"' 0 1 2 3
    qupath-gui --demo --geometry 900x700 \
      --startup-timeout 90 >"$tmp/session.log" 2>&1 &
    pid=$!
    i=0
    until grep -F 'QuPath GUI is starting.' "$tmp/session.log" >/dev/null; do
        kill -0 "$pid" 2>/dev/null || { cat "$tmp/session.log" >&2; exit 1; }
        i=$((i + 1))
        [ "$i" -lt 3 ] || {
            echo 'QuPath GUI starting marker was not visible within 3 seconds' >&2
            cat "$tmp/session.log" >&2
            exit 1
        }
        sleep 1
    done
    grep -F 'Open this URL after mapping the container port to the host:' "$tmp/session.log" >/dev/null
    grep -F 'ssh -N -L 5801:127.0.0.1:5801 user@server' "$tmp/session.log" >/dev/null
    grep -F 'Press Ctrl-C to stop this GUI session.' "$tmp/session.log" >/dev/null
    grep -F 'Internal session logs:' "$tmp/session.log" >/dev/null
    i=0
    until curl -fsS http://127.0.0.1:5801/vnc.html >/dev/null 2>&1 \
      && grep -F 'QuPath GUI is ready.' "$tmp/session.log" >/dev/null; do
        kill -0 "$pid" 2>/dev/null || { cat "$tmp/session.log" >&2; exit 1; }
        i=$((i + 1))
        [ "$i" -lt 110 ] || { cat "$tmp/session.log" >&2; exit 1; }
        sleep 1
    done
    grep -F 'http://127.0.0.1:5801/vnc.html?autoconnect=1&resize=scale' "$tmp/session.log" >/dev/null
    runtime_log_dir="$(awk '/Internal session logs:/{getline; gsub(/^[[:space:]]+/, ""); print; exit}' "$tmp/session.log")"
    test -d "$runtime_log_dir"
    grep -F 'Listen on 0.0.0.0:5801' "$runtime_log_dir/novnc.log" >/dev/null
    pgrep -x twm >/dev/null
    ! xdotool search --onlyvisible --name 'Set image type' >/dev/null 2>&1
    starting_line="$(grep -n -m 1 -F 'QuPath GUI is starting.' "$tmp/session.log" | cut -d: -f1)"
    ready_line="$(grep -n -m 1 -F 'QuPath GUI is ready.' "$tmp/session.log" | cut -d: -f1)"
    [ "$starting_line" -lt "$ready_line" ]
    kill -TERM "$pid"
    status=0
    wait "$pid" || status=$?
    pid=
    test "$status" -eq 143
    grep -F 'Stopping QuPath GUI (TERM).' "$tmp/session.log" >/dev/null
    ! find "$runtime_log_dir" -maxdepth 1 -name 'hs_err_pid*.log' -print -quit | grep .
    test ! -S /tmp/.X11-unix/X1
    ! pgrep -f '/opt/QuPath' >/dev/null
}

gui_interrupt() {
    tmp="/tmp/taf-qupath-gui-interrupt-$$"
    trap 'rm -rf "$tmp"' 0 1 2 3
    mkdir -p "$tmp/bin"
    cat >"$tmp/bin/curl" <<'EOF'
#!/bin/sh
sleep 30
exit 1
EOF
    chmod 0755 "$tmp/bin/curl"
    status=0
    PATH="$tmp/bin:$PATH" timeout --preserve-status --signal=INT --kill-after=8 2 \
      qupath-gui --bind-address 127.0.0.1 --port 5819 --vnc-port 5919 \
        --display :19 --geometry 900x700 --startup-timeout 90 \
        >"$tmp/session.log" 2>&1 || status=$?
    test "$status" -eq 130
    grep -F 'QuPath GUI is starting.' "$tmp/session.log" >/dev/null
    ! grep -F 'QuPath GUI is ready.' "$tmp/session.log" >/dev/null
    grep -F 'Stopping QuPath GUI (Ctrl-C).' "$tmp/session.log" >/dev/null
    runtime_log_dir="$(awk '/Internal session logs:/{getline; gsub(/^[[:space:]]+/, ""); print; exit}' "$tmp/session.log")"
    test -d "$runtime_log_dir"
    ! find "$runtime_log_dir" -maxdepth 1 -name 'hs_err_pid*.log' -print -quit | grep .
    test ! -S /tmp/.X11-unix/X19
    ! pgrep -f '/opt/QuPath' >/dev/null
}

errors() {
    tmp="/tmp/taf-qupath-errors-$$"
    trap 'rm -rf "$tmp"' 0 1 2 3
    mkdir -p "$tmp"
    status=0
    qupath-gui --unknown >"$tmp/unknown.log" 2>&1 || status=$?
    test "$status" -eq 2
    grep -F 'unknown helper option' "$tmp/unknown.log" >/dev/null
    status=0
    qupath-gui --geometry invalid >"$tmp/geometry.log" 2>&1 || status=$?
    test "$status" -eq 2
    grep -F 'must look like 1440x900' "$tmp/geometry.log" >/dev/null
    status=0
    qupath-gui --port >"$tmp/port-missing.log" 2>&1 || status=$?
    test "$status" -eq 2
    grep -F 'missing value for --port' "$tmp/port-missing.log" >/dev/null
    status=0
    qupath-gui --port 0 >"$tmp/port-zero.log" 2>&1 || status=$?
    test "$status" -eq 2
    grep -F -- '--port must be a positive integer' "$tmp/port-zero.log" >/dev/null
    status=0
    qupath-gui --port 65536 >"$tmp/port-range.log" 2>&1 || status=$?
    test "$status" -eq 2
    grep -F -- '--port must be at most 65535' "$tmp/port-range.log" >/dev/null
    status=0
    qupath-gui --demo -- --image missing.svs >"$tmp/demo-args.log" 2>&1 || status=$?
    test "$status" -eq 2
    grep -F -- '--demo cannot be combined' "$tmp/demo-args.log" >/dev/null
}

case "$mode" in
    buildtime|identity) identity ;;
    core) core ;;
    gui) gui ;;
    gui-interrupt) gui_interrupt ;;
    errors) errors ;;
    *) echo 'usage: qupath-smoke {buildtime|identity|core|gui|gui-interrupt|errors}' >&2; exit 2 ;;
esac
