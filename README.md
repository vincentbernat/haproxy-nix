# HAProxy for Nix

This repository provides all supported versions of HAProxy for Nixpkgs.

> [!CAUTION]
> Please do not use it for production. This repository is a proof of concept to
> show how Nix tooling enable a self-maintained repository for all supported
> versions of HAProxy.

In the commands below, all uses of `.#` can be replaced by
`github:vincentbernat/haproxy-nix#` instead of working from a checkout of this
directory.

## Binary cache

Packages for x86-64 and ARM64 Linux are available on Cachix. Add this to `nix.conf`:

```ini
extra-substituters = https://haproxy-nix.cachix.org
extra-trusted-public-keys = haproxy-nix.cachix.org-1:qOfg/bWUrJGVDEqBC4V+vx5hi5phllBjBExhW1dqfmY=
```

Or use it directly in your `flake.nix`:

```nix
{
  nixConfig = {
    extra-substituters = [ "https://haproxy-nix.cachix.org" ];
    extra-trusted-public-keys = [
      "haproxy-nix.cachix.org-1:qOfg/bWUrJGVDEqBC4V+vx5hi5phllBjBExhW1dqfmY="
    ];
  };

  inputs.haproxy-nix.url = "github:vincentbernat/haproxy-nix";

  outputs =
    { self, haproxy-nix }:
    {
      packages.x86_64-linux.default = haproxy-nix.packages.x86_64-linux.haproxy;
    };
}
```

Nix asks for a confirmation before using these settings. You also need to be a
trusted user of the Nix daemon. Do not override the `nixpkgs` input of
`haproxy-nix` if you want to rely on the cache.

## Overlay

The overlay replaces `haproxy` in nixpkgs and adds a package for each supported
branch, like `haproxy_3_2`:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    haproxy-nix.url = "github:vincentbernat/haproxy-nix";
    haproxy-nix.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { nixpkgs, haproxy-nix, ... }:
    let
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        overlays = [ haproxy-nix.overlays.default ];
      };
    in
    {
      packages.x86_64-linux.default = pkgs.haproxy_3_2;
    };
}
```

## Backports

We just need to override the nixpkgs input.

```console
$ nix run --override-input nixpkgs nixpkgs/nixos-26.05 .# -- -v
HAProxy version 3.4.11-d76dac1 2026/12/23 - https://haproxy.org/
Status: long-term supported branch - will stop receiving fixes around Q2 2031.
Known bugs: http://www.haproxy.org/bugs/bugs-3.4.11.html
Running on: Linux 7.3.11+deb14-amd64 #1 SMP PREEMPT_DYNAMIC Debian 7.3.11-1 (2026-12-23) x86_64
```

## Use AWS-LC

The recipe has an option to select the TLS library.

```console
$ nix run .#haproxy.aws-lc -- -vv | grep 'SSL library version'
Built with SSL library version : OpenSSL 1.1.1 (compatible; AWS-LC 5.16.0)
Running on SSL library version : AWS-LC 5.16.0
```

## Multiple versions

Each supported branch has its own package. `haproxy` is an alias for
the latest LTS version.

```console
$ nix run .#haproxy_2_8 -- -v
HAProxy version 2.8.35-6a97b7a 2026/12/23 - https://haproxy.org/
Status: long-term supported branch - will stop receiving fixes around Q2 2028.
Known bugs: http://www.haproxy.org/bugs/bugs-2.8.35.html
Running on: Linux 7.3.11+deb14-amd64 #1 SMP PREEMPT_DYNAMIC Debian 7.3.11-1 (2026-12-23) x86_64
```

The versions are in `versions.json`. To update this file:

```console
$ ./update.py
```

## Cross-compilation

Possible too!

```console
$ nix run .#pkgsCross.aarch64-multiplatform.haproxy_3_2 -- -v
HAProxy version 3.2.31-75b34d3 2026/12/23 - https://haproxy.org/
Status: long-term supported branch - will stop receiving fixes around Q2 2030.
Known bugs: http://www.haproxy.org/bugs/bugs-3.2.31.html
Running on: Linux 7.3.11+deb14-amd64 #1 SMP PREEMPT_DYNAMIC Debian 7.3.11-1 (2026-12-23) aarch64
```
