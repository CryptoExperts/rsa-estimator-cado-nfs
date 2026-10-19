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
  openssh, rsync, gzip,

  makeWrapper,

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
  #VALGRIND
  #CHECKS_EXPENSIVE
  #TIMEOUT_SCALE
  ...}:
let runtimeLookedUpBins = [openssh rsync gzip coreutils hostname]; in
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
    makeWrapper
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


  postInstall = ''
    wrapProgram $out/bin/cado-nfs.py \
        --set PATH ${lib.makeBinPath runtimeLookedUpBins}

    wrapProgram $out/bin/cado-nfs-client.py \
        --set PATH ${lib.makeBinPath runtimeLookedUpBins}

    patchShebangs --host $out/lib
  ''; # We need to patchShebangs in lib too, because we install scripts there.

  # Some tests require a sysfs to work correctly, however it is not available
  # in the sandbox. Testing can still work inside a nix-shell.
  doCheck=false;

  buildInputs = [
    hwloc fmt gmp mpfr libmpc ecm perl
    (python3.withPackages (ps: [ ps.flask ps.requests ]))
  ] ++ runtimeLookedUpBins
    ++ lib.optionals (cc.isClang or false) [ llvmPackages.openmp ];
}
