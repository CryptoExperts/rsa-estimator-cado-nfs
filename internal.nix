{ stdenv,
  coreutils,
  useNixCC ? !stdenv.hostPlatform.isDarwin,
  cc ? stdenv.cc,
  llvmPackages,
  stdenvNoCC,
  lib,
  cmake, hostname,
  perl,
  python3,
  bc,
  git,
  hwloc, fmt, gmp, mpfr, libmpc, ecm, 
  openssh, busybox, rsync,
  ...}:

stdenvNoCC.mkDerivation {
  pname = "cado-nfs";
  version = "3.0.0";

  src = builtins.fetchGit ./.;

  nativeBuildInputs = [
    coreutils
    cmake
    git
    perl
    bc
    hostname
  ] ++ lib.optionals useNixCC [ cc ];

  buildInputs = [
    hwloc fmt gmp mpfr libmpc ecm
    openssh rsync
    (python3.withPackages (ps: [ ps.flask ps.requests ]))
  ] ++ lib.optionals (cc.isClang or false) [
    llvmPackages.openmp
  ];
}
