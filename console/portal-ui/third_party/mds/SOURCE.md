# mds (MinIO Design System) v0.6.0 — vendored copy

The original repository (github.com/minio/mds) no longer exists.
This started as a snapshot of commit f66cf711b5e7d65250e81a9fcc9f588aa081b7fc
("Release v0.6.0 (#360)", 2023-06-11), the exact commit pinned by portal-ui/yarn.lock.
Recovered from the public fork https://github.com/chainguard-forks/mds (also present in
opens3/mds and buckit-io/mds). License: AGPL-3.0-or-later (see LICENSE).

The prebuilt dist/ is used directly; src/ is kept so the library can be patched and
rebuilt (yarn build, rollup) if needed.

## mini3 changes

- `src/components/ApplicationLogo/Logos/Mini3/Mini3.tsx`: mini3 logo; every "console"
  logo variant now renders it (`ApplicationLogo.tsx`).
- `src/global/themes.ts`: "ocean teal" brand colours (sidebar, primary buttons, logo accent).

After changing `src/`, rebuild `dist/` (it is what the console uses):

    cd console/portal-ui/third_party/mds
    npx --yes yarn@1.22.22 install --frozen-lockfile
    npx --yes yarn@1.22.22 build

then reinstall it in the console (`./build.sh --ui` does this).
