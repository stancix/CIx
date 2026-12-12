# CIx
A few continuous integration scripts.

---

## Release

`0.4.7`
| [GitHub](https://github.com/stancix/CIx/releases/tag/0.4.7)
| [Key](https://stanprojects.github.io/src/main/res/stanprojects_release.pub)

### Build and Install

```
./assemble.sh --build_variant 'release' \
 && ./src/test/bash/checks.sh --build_variant 'release' \
 && mkdir '/opt/CIx-0.4.7/' \
 && tar -xf './build/tar/CIx-0.4.7.tar.gz' -C '/opt/CIx-0.4.7/'
```

### Download and Install

```
TMP_PATH="$(mktemp)" \
 && curl -m 32 -f -L 'https://github.com/stancix/CIx/releases/download/0.4.7/CIx-0.4.7.tar.gz' -o "${TMP_PATH}" \
 && mkdir '/opt/CIx-0.4.7/' \
 && tar -xf "${TMP_PATH}" -C '/opt/CIx-0.4.7/' && rm "${TMP_PATH}"
```

---

## Unstable

`0.5.6-UNSTABLE`
| [GitHub](https://github.com/stancix/CIx/releases/tag/0.5.6-UNSTABLE)
| [Key](https://stanprojects.github.io/src/main/res/stanprojects_debug.pub)

### Build and Install

```
./assemble.sh --build_variant 'unstable' \
 && ./src/test/bash/checks.sh --build_variant 'unstable' \
 && mkdir '/opt/CIx-0.5.6-UNSTABLE/' \
 && tar -xf './build/tar/CIx-0.5.6-UNSTABLE.tar.gz' -C '/opt/CIx-0.5.6-UNSTABLE/'
```

### Download and Install

```
TMP_PATH="$(mktemp)" \
 && curl -m 32 -f -L 'https://github.com/stancix/CIx/releases/download/0.5.6-UNSTABLE/CIx-0.5.6-UNSTABLE.tar.gz' -o "${TMP_PATH}" \
 && mkdir '/opt/CIx-0.5.6-UNSTABLE/' \
 && tar -xf "${TMP_PATH}" -C '/opt/CIx-0.5.6-UNSTABLE/' && rm "${TMP_PATH}"
```

---
