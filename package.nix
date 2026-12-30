{
  # Use the latest LTS by default. LTS versions have an even minor number.
  branch ? lib.last (
    lib.naturalSort (
      lib.filter (branch: lib.mod (lib.toInt (lib.versions.minor branch)) 2 == 0) (
        lib.attrNames (lib.importJSON ./versions.json)
      )
    )
  ),
  useLua ? true,
  usePcre ? true,
  withPrometheusExporter ? true,
  sslLibrary ? "openssl",
  stdenv,
  lib,
  bashNonInteractive,
  callPackage,
  curl,
  fetchpatch2,
  fetchurl,
  nixosTests,
  python3,
  socat,
  zlib,
  libxcrypt,
  aws-lc,
  libressl,
  openssl,
  lua5_4,
  lua5_5,
  pcre2,
}:

assert lib.assertOneOf "sslLibrary" sslLibrary [
  "aws-lc"
  "libressl"
  "openssl"
];
let
  release = (lib.importJSON ./versions.json).${branch};
  sslPkgs = {
    inherit
      libressl
      openssl
      ;
    aws-lc = aws-lc.override {
      # HAProxy wants to link against -lssl and -lcrypto
      withOpenSSLShim = true;
      # HAProxy gets confused with symbol prefixing enabled
      symbolPrefix = null;
    };
  };
  sslPkg = sslPkgs.${sslLibrary};
  lua = if lib.versionAtLeast branch "3.2" then lua5_5 else lua5_4;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "haproxy";
  inherit (release) version;

  src = fetchurl {
    url = "https://www.haproxy.org/download/${lib.versions.majorMinor finalAttrs.version}/src/haproxy-${finalAttrs.version}.tar.gz";
    inherit (release) hash;
  };

  strictDeps = true;

  buildInputs = [
    bashNonInteractive
    sslPkg
    zlib
    libxcrypt
  ]
  ++ lib.optional useLua lua
  ++ lib.optional usePcre pcre2;

  # TODO: make it work on bsd as well
  makeFlags = [
    "PREFIX=${placeholder "out"}"
    (
      "TARGET="
      + (
        if stdenv.hostPlatform.isSunOS then
          "solaris"
        else if stdenv.hostPlatform.isLinux then
          "linux-glibc"
        else if stdenv.hostPlatform.isDarwin then
          "osx"
        else if stdenv.hostPlatform.isFreeBSD then
          "freebsd"
        else if stdenv.hostPlatform.isOpenBSD then
          "openbsd"
        else if stdenv.hostPlatform.isNetBSD then
          "netbsd"
        else
          "generic"
      )
    )
  ];

  buildFlags = [
    "USE_ZLIB=yes"
    "USE_OPENSSL=yes"
    "SSL_INC=${lib.getDev sslPkg}/include"
    "SSL_LIB=${lib.getDev sslPkg}/lib"
  ]
  # HAProxy 2.6 does not support QUIC with OpenSSL.
  ++ lib.optionals (sslLibrary != "openssl" || lib.versionAtLeast branch "2.8") [
    "USE_QUIC=yes"
  ]
  ++ lib.optionals (sslLibrary == "aws-lc") [
    "USE_OPENSSL_AWSLC=true"
  ]
  ++
    lib.optionals
      (
        sslLibrary == "openssl"
        && lib.versionAtLeast branch "2.8"
        && (lib.versionOlder openssl.version "3.5.2" || lib.versionOlder branch "3.2")
      )
      [
        "USE_QUIC_OPENSSL_COMPAT=yes"
      ]
  ++ lib.optionals usePcre [
    "USE_PCRE2=yes"
    "USE_PCRE2_JIT=yes"
  ]
  ++ lib.optionals useLua [
    "USE_LUA=yes"
    "LUA_LIB_NAME=lua"
    "LUA_LIB=${lua}/lib"
    "LUA_INC=${lua}/include"
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    "USE_GETADDRINFO=1"
  ]
  ++ lib.optionals withPrometheusExporter [
    "USE_PROMEX=yes"
  ]
  ++ [ "CC=${stdenv.cc.targetPrefix}cc" ];

  enableParallelBuilding = true;

  doCheck = stdenv.hostPlatform.isLinux;
  nativeCheckInputs = [
    (callPackage ./vtest.nix { })
    curl
    openssl
    python3
    socat
  ];
  checkPhase = ''
    runHook preCheck
    patchShebangs scripts reg-tests

    # Patch /bin/true in tests (not available in Nix)
    find reg-tests -name '*.vtc' -exec sed -i "s,/bin/true,$(type -P true),g" {} +
    # There is no /etc/resolv.conf in the sandbox, so no default resolver.
    sed -i '/resp.body ~ ".*haproxy_resolver/d' reg-tests/contrib/prometheus.vtc

    # Run tests in parallel, then retry the failed ones one by one.
    export REGTESTS_TYPES=default,bug,devel
    if ! make reg-tests -- --j $NIX_BUILD_CORES 2>&1 | tee reg-tests.log; then
      failed=$(sed -n 's/.* TEST \(.*\.vtc\) FAILED .*/\1/p' reg-tests.log | sort -u | tr '\n' ' ')
      [ -n "$failed" ]
      make reg-tests REG_TEST_FILES="$failed"
    fi

    runHook postCheck
  '';

  passthru = {
    tests.haproxy = nixosTests.haproxy;
    updateScript = ./update.py;
  }
  // lib.optionalAttrs (lib.versionAtLeast branch "3.0") {
    aws-lc = callPackage ./package.nix {
      inherit branch;
      sslLibrary = "aws-lc";
    };
  };

  meta = {
    changelog = "https://www.haproxy.org/download/${lib.versions.majorMinor finalAttrs.version}/src/CHANGELOG";
    description = "Reliable, high performance TCP/HTTP load balancer";
    homepage = "https://haproxy.org";
    license = with lib.licenses; [
      gpl2Plus
      lgpl21Only
    ];
    longDescription = ''
      HAProxy is a free, very fast and reliable solution offering high
      availability, load balancing, and proxying for TCP and HTTP-based
      applications. It is particularly suited for web sites crawling under very
      high loads while needing persistence or Layer7 processing. Supporting
      tens of thousands of connections is clearly realistic with todays
      hardware.
    '';
    maintainers = with lib.maintainers; [
      vifino
      vincentbernat
    ];
    platforms = lib.platforms.unix;
    mainProgram = "haproxy";
  };
})
