# lunaris-dwm: the patched dwm of Lunaris plus its helper scripts (dwm-shot, dwm-clip, dwm-power, …),
# built from this checkout. Used by flake.nix and by the Lunaris NixOS module (lunaris repo).
#
#   keyboard = "azerty" | "qwerty"   which keys the workspace / screen shortcuts use (make KEYBOARD=…)
#
# The helper scripts get their runtime dependencies appended to PATH (after the system ones, so the
# tools of your system / profile win). Not included on purpose, they come from the system services or
# are your choice: nmcli (NetworkManager), bluetoothctl (BlueZ), wpctl / pactl (PipeWire), quickshell (qs),
# picom, kitty and other terminals, thunar, htop. The Lunaris NixOS module installs all of them.
{
  lib,
  stdenv,
  pkg-config,
  makeWrapper,
  symlinkJoin,
  libX11,
  libXft,
  libXinerama,
  fontconfig,
  freetype,
  fribidi,
  bash,
  python3,
  # runtime dependencies of the scripts
  coreutils,
  findutils,
  gnugrep,
  gnused,
  gawk,
  procps,
  util-linux,
  file,
  getent,
  gnutar,
  gzip,
  xz,
  unzip,
  curl,
  git,
  iproute2,
  libnotify,
  rofi,
  xrandr,
  xprop,
  xwininfo,
  xsetroot,
  setxkbmap,
  xrdb,
  xset,
  xdotool,
  xclip,
  maim,
  flameshot,
  feh,
  ffmpeg,
  i3lock,
  dunst,
  brightnessctl,
  ddcutil,
  clipmenu,
  xcolor,
  xdg-utils,
  autorandr,
  keyboard ? "azerty",
}:

assert lib.assertOneOf "keyboard" keyboard [
  "azerty"
  "qwerty"
];

let
  python = python3.withPackages (ps: [ ps.pillow ]); # dwm-wall draws per-screen wallpapers with Pillow

  runtime = symlinkJoin {
    name = "lunaris-dwm-runtime";
    paths = [
      coreutils
      findutils
      gnugrep
      gnused
      gawk
      procps
      util-linux
      file
      getent
      gnutar
      gzip
      xz
      unzip
      curl
      git
      iproute2
      libnotify
      rofi
      xrandr
      xprop
      xwininfo
      xsetroot
      setxkbmap
      xrdb
      xset
      xdotool
      xclip
      maim
      flameshot
      feh
      ffmpeg
      i3lock
      dunst
      brightnessctl
      ddcutil
      clipmenu
      xcolor
      xdg-utils
      autorandr
      fontconfig
      python
    ];
  };

  # build outputs that are committed in the repo (dwm, *.o) must never reach the build
  src = lib.cleanSourceWith {
    name = "lunaris-dwm-source";
    src = ../.;
    filter =
      path: type:
      let
        base = baseNameOf path;
        rel = lib.removePrefix (toString ../. + "/") (toString path);
      in
      !(
        (type == "regular" && (rel == "dwm" || lib.hasSuffix ".o" base))
        || rel == "nix"
        || rel == "flake.nix"
        || rel == "flake.lock"
        || rel == "result"
        || lib.hasPrefix "result-" rel
        || lib.hasInfix ".bak-" base
      );
  };
in
stdenv.mkDerivation {
  pname = "lunaris-dwm";
  version = "0.12.0";
  inherit src;

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];
  buildInputs = [
    libX11
    libXft
    libXinerama
    fontconfig
    freetype
    fribidi
    # for patchShebangs of the scripts
    bash
    python
  ];

  postPatch = ''
    rm -f dwm *.o
  '';

  makeFlags = [
    "PREFIX=${placeholder "out"}"
    "CC=${stdenv.cc.targetPrefix}cc"
    "KEYBOARD=${keyboard}"
    "FREETYPEINC=${lib.getDev freetype}/include/freetype2"
    "X11INC=${lib.getDev libX11}/include"
    "X11LIB=${lib.getLib libX11}/lib"
  ];

  postInstall = ''
    # helper scripts -> $out/bin (what install.sh links into ~/.local/bin on Arch / Gentoo)
    for f in scripts/*; do
      [ -f "$f" ] && [ -x "$f" ] || continue
      install -Dm755 "$f" "$out/bin/$(basename "$f")"
    done
    # keyboard-layout helper of the bar (install.sh compiles it into ~/.local/bin)
    $CC -O2 -o "$out/bin/xkb-group" scripts/xkb-group.c -lX11

    # scripts: runtime dependencies at the end of PATH (the wrapper keeps the script's own text, so the
    # "usage" lines it prints with sed -n 'N,Mp' "$0" stay right; PIDs stay the same through exec)
    for f in "$out"/bin/*; do
      case $(head -c 2 "$f") in
        '#!') wrapProgram "$f" --suffix PATH : ${runtime}/bin ;;
      esac
    done

    # the default wallpaper (install.sh copies it to ~/Pictures/Wallpapers/mountain-lake.jpg)
    install -Dm644 current.jpg "$out/share/lunaris-dwm/current.jpg"
    echo ${keyboard} > "$out/share/lunaris-dwm/keyboard"
  '';

  passthru = {
    inherit keyboard runtime;
  };

  meta = {
    description = "Lunaris: patched dwm (X11 window manager) and its helper scripts";
    homepage = "https://github.com/shahinabdi/lunaris-dwm";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "dwm";
  };
}
