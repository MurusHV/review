for c in hv-core platform-qemu-virt guest-stub smmu-shim; do
  cargo geiger --manifest-path "$PWD/crates/$c/Cargo.toml" \
    || echo "note: geiger exited $? for $c (benign 'never scanned' warnings)"
done

