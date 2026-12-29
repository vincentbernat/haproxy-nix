{
  lib,
  stdenv,
  fetchgit,
  python3,
  pcre2,
  zlib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "vtest";
  version = "2.1";

  src = fetchgit {
    url = "https://code.vinyl-cache.org/vtest/VTest2.git";
    tag = "VTest2-${finalAttrs.version}";
    hash = "sha256-reyF9/wHPoG/ljRQPCgLlxxm0xwpPf9rTrsyz8f9gUY=";
  };

  postPatch = ''
    substituteInPlace src/vtc_main.c --replace-fail /bin/rm rm
  '';

  strictDeps = true;
  nativeBuildInputs = [ python3 ];
  buildInputs = [
    pcre2
    zlib
  ];

  makeFlags = [ "FLAGS=-O2" ];
  buildFlags = [ "vtest" ];

  enableParallelBuilding = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 vtest -t $out/bin
    runHook postInstall
  '';

  meta = {
    description = "Test program for HTTP clients, servers and proxies";
    homepage = "https://code.vinyl-cache.org/vtest/VTest2";
    license = lib.licenses.bsd2;
    platforms = lib.platforms.unix;
    mainProgram = "vtest";
  };
})
