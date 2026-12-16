{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  wrapGAppsHook4,
  makeWrapper,
  gtk4,
  libadwaita,
  opus,
  dbus,
  pulseaudio,
}:

rustPlatform.buildRustPackage rec {
  pname = "yumic-server";
  version = "1.0.3";

  src = fetchFromGitHub {
    owner = "Excez0";
    repo = "yumic-server";
    rev = "v${version}";
    hash = "sha256-GmGoy9Ecf3OWTnW8SmlIWfmKELaQtTUwr0ydesI5RJI=";
  };

  cargoLock.lockFile = ./Cargo.lock;

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook4
    makeWrapper
  ];

  buildInputs = [
    gtk4
    libadwaita
    opus
    dbus
  ];

  # YuMic shells out to `pactl` to create the virtual microphone.
  postInstall = ''
    install -Dm644 assets/yumic.desktop $out/share/applications/yumic.desktop
    install -Dm644 assets/yumic.svg $out/share/icons/hicolor/scalable/apps/yumic.svg
    wrapProgram $out/bin/yumic-server \
      --prefix PATH : ${lib.makeBinPath [ pulseaudio ]}
  '';

  meta = with lib; {
    description = "Native Linux client for WO Mic with a virtual microphone";
    homepage = "https://github.com/Excez0/yumic-server";
    license = licenses.mit;
    mainProgram = "yumic-server";
    platforms = platforms.linux;
  };
}
