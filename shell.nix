{ pkgs ? import <nixpkgs> {} }:

pkgs.mkShell {
  nativeBuildInputs = [
    pkgs.cmake
    pkgs.perl
    pkgs.bc
    (pkgs.python3.withPackages (ps: [ ps.flask ps.requests ]))
  ] ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    pkgs.hostname
  ];

  buildInputs = [
    pkgs.hwloc
    pkgs.fmt
    pkgs.gmp
    pkgs.mpfr
    pkgs.libmpc
    pkgs.ecm
  ] ++ pkgs.lib.optionals pkgs.stdenv.cc.isClang [
    pkgs.llvmPackages.openmp
  ];
}
