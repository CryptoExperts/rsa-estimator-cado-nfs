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

  CFLAGS ? null,
  CXXFLAGS ? null,
  MPI ? null,
  LDFLAGS ? null,
  FLAGS_SIZE ? null,
  BWC_GF2_ARITHMETIC_BACKENDS ? null,
  BWC_GF2_MATMUL_BACKENDS ? null,
  BWC_GFP_ARITHMETIC_BACKENDS ? null,
  BWC_GFP_MATMUL_BACKENDS ? null,
  BWC_EXTRA_BACKENDS ? null,
  VALGRIND ? null,

  #CHECKS_EXPENSIVE
  #TIMEOUT_SCALE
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

  CFLAGS = CFLAGS;
  CXXFLAGS = CXXFLAGS;
  MPI = MPI;
  LDFLAGS = LDFLAGS;
  FLAGS_SIZE = FLAGS_SIZE;
  BWC_GF2_ARITHMETIC_BACKENDS = BWC_GF2_ARITHMETIC_BACKENDS;
  BWC_GF2_MATMUL_BACKENDS = BWC_GF2_MATMUL_BACKENDS;
  BWC_GFP_ARITHMETIC_BACKENDS = BWC_GFP_ARITHMETIC_BACKENDS;
  BWC_GFP_MATMUL_BACKENDS = BWC_GFP_MATMUL_BACKENDS;
  BWC_EXTRA_BACKENDS = BWC_EXTRA_BACKENDS;

  preConfigure= ''
    patchShebangs --build ./scripts/list_modified_files.sh
  '';

  # Some tests require a sysfs to work correctly, however it is not available
  # in the sandbox. Testing can still work inside a nix-shell.
  doCheck=false;

  buildInputs = [
    hwloc fmt gmp mpfr libmpc ecm
    openssh rsync coreutils hostname
    (python3.withPackages (ps: [ ps.flask ps.requests ]))
  ] ++ lib.optionals (cc.isClang or false) [
    llvmPackages.openmp
  ];
}
