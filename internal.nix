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
  openssh, rsync,
  ...}:

stdenvNoCC.mkDerivation {
  pname = "cado-nfs";
  version = "3.0.0";

  src = builtins.fetchGit ./.;

  nativeBuildInputs = [
    cmake
    git
    perl
    bc
    hostname
  ] ++ lib.optionals useNixCC [ cc ];

  preConfigure=''
    patchShebangs --build ./scripts/list_modified_files.sh
  '';

  buildInputs = [
    hwloc fmt gmp mpfr libmpc ecm
    openssh rsync coreutils hostname
    (python3.withPackages (ps: [ ps.flask ps.requests ]))
  ] ++ lib.optionals (cc.isClang or false) [
    llvmPackages.openmp
  ];
}
