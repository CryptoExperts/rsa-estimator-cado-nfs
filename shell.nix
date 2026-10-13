let
    pkgs = import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/7993f34ee47e28a3d607a525aadc6c94b73be728.tar.gz") {};
in pkgs.callPackage ./internal.nix {}
