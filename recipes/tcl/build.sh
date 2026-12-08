PKG_CODE="SSTtcl"
VERSION="8.6.17"
URL="https://prdownloads.sourceforge.net/tcl/tcl${VERSION}-src.tar.gz"
SHA256="a3903371efcce8a405c5c245d029e9f6850258a60fa3761c4d58995610949b31"

build_tcl() {
    banner "Building: tcl ${VERSION}"
    local dest="${STAGING}/tcl"
    rm -rf "$dest" "${WORK}/tcl${VERSION}"

    ensure_deps tcl

    download "${URL}" "${SOURCES}/tcl${VERSION}-src.tar.gz"
    verify_sha256 "${SOURCES}/tcl${VERSION}-src.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/tcl${VERSION}-src.tar.gz"

    cd "${WORK}/tcl${VERSION}/unix"

    # IN6_ARE_ADDR_EQUAL is now provided by libsolcompat's override headers

    log "  Configuring tcl..."
    source_sst_cache
    ./configure \
        --prefix="${PREFIX}" \
        --host="${TARGET}" \
        --build="$(gcc -dumpmachine)" \
        --enable-threads \
        --enable-shared \
        --disable-static \
        CC="${CC}" \
        CXX="${CXX}" \
        CPPFLAGS="${COMMON_CPPFLAGS}" \
        CFLAGS="${COMMON_CFLAGS}" \
        LDFLAGS="${COMMON_LDFLAGS}" \
        LIBS="${COMMON_LIBS}" \
        > "${LOGS}/tcl-configure.log" 2>&1 \
    || { log "  tcl configure FAILED:"; tail -30 "${LOGS}/tcl-configure.log"; return 1; }

    log "  Building tcl..."
    # -j1 turned tcl into a 6h serial build under x86_64-on-ARM64 docker
    # emulation (vs ~3 min for tk); tcl 8.6 has no parallel-make races.
    logged_make "${LOGS}/tcl-make.log" -j"${NPROC}"

    log "  Installing tcl..."
    logged_make "${LOGS}/tcl-install.log" install DESTDIR="${dest}"

    # Stage headers and libs for Tk and tcl-tls
    cp -rP "${dest}${PREFIX}/lib"/libtcl*.* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -rP "${dest}${PREFIX}/lib"/tclConfig.sh "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -r  "${dest}${PREFIX}/include"/* "${SYSROOT}${PREFIX}/include/" 2>/dev/null || true
    mkdir -p "${SYSROOT}${PREFIX}/lib/pkgconfig"
    cp "${dest}${PREFIX}/lib/pkgconfig"/tcl.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/tcl"
}
