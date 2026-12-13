# WGSExtract-v4split

WGS Extract v4 split-package releases (program/reflib/tools/installer tracks, v34 to v44.16, 2022-2026); archived files and final source.

Archive of the original WGS Extract release files, previously hosted on Google Drive and Microsoft OneDrive. Each release below is a GitHub Release whose files can be downloaded directly; the git tag and commit for each release carry the original release date.

**Dates:** GitHub shows the upload date on releases and files, which is not the original date. Use the dates here, in each release's notes, or in [MANIFEST.tsv](MANIFEST.tsv) (original date, size and SHA256 of every file).

Reference genomes shared by all versions are in [WGSExtract-RefGenomes](https://github.com/WGSExtract/WGSExtract-RefGenomes). Releases v1 and v2 are in [WGSExtract-Historical](https://github.com/WGSExtract/WGSExtract-Historical).

## How a release is put together

A v4 release is a set of packages: an **installer** (one per track: Alpha, Beta, Dev), the **program**, **reflib** and **tools**, and on Windows **cygwin64** with its **bioinfo** package, and **msys2** with **bioinfo-msys2**. Each track's `latest-release-<Track>.json` names the exact package versions for that release; the installer reads it and unpacks the packages into `WGSExtractv4/` (cygwin64 bioinfo into `WGSExtractv4/cygwin64/usr/`, msys2 bioinfo into `WGSExtractv4/msys2/`). Not every release was promoted to every track.

- Releases named by date (e.g. `2026-12-13`) hold that release's installer and program packages plus every track's latest-release JSON that pointed to it. Their notes list the full package set per track, with links.
- The shared packages have their own releases (`reflib-*`, `tools-*`, `cygwin64-*`, `msys2-*`) so each has one fixed download URL.
- The git tree at each dated tag is `WGSExtractv4/` from that release's installer and program packages. The other packages are binary release assets only.
- JSONs named `*_from-WGSExtract-Dev.json` were recovered from the [WGSExtract-Dev](https://github.com/WGSExtract/WGSExtract-Dev) history (Jul 2022 to Apr 2024), when the installers read them from there.

Before the split (Alpha v4a-m, Mar-Jul 2022) there was a single package and no tracks: see [WGSExtract-v4](https://github.com/WGSExtract/WGSExtract-v4). Later v5 releases are in [WGSExtract-v5](https://github.com/WGSExtract/WGSExtract-v5).

Download URL pattern:`https://github.com/WGSExtract/WGSExtract-v4split/releases/download/<tag>/<file>`

| Release date | Tag | Files | Size |
|---|---|---:|---:|
| 2026-12-13 | [2026-12-13 - program v44.16; installers Alpha 56, Beta 56, Dev 56; tracks Beta, Alpha, Dev](releases/2026-12-13.md) | 7 | 3.4 MB |
| 2026-10-20 | [2026-10-20 - program v44.15; tracks Beta, Alpha, Dev](releases/2026-10-20.md) | 4 | 3.2 MB |
| 2026-10-16 | [2026-10-16 - program v44.14; installers Alpha 55, Beta 55, Dev 55; tracks Beta, Alpha, Dev](releases/2026-10-16.md) | 7 | 3.4 MB |
| 2026-10-02 | [2026-10-02 - program v44.13; installers Alpha 54, Beta 54, Dev 54; tracks Beta, Alpha, Dev](releases/2026-10-02.md) | 7 | 3.4 MB |
| 2026-08-07 | [2026-08-07 - program v44.12; installers Alpha 53, Beta 53, Dev 53; tracks Beta, Alpha, Dev](releases/2026-08-07.md) | 7 | 4.7 MB |
| 2025-09-19 | [2025-09-19 - program v44.11; installers Alpha 52, Beta 52, Dev 52; tracks Beta, Alpha, Dev](releases/2025-09-19.md) | 7 | 4.6 MB |
| 2024-10-08 | [2024-10-08 - program v44.10; installers Alpha 51, Beta 51, Dev 51; tracks Beta, Alpha, Dev](releases/2024-10-08.md) | 7 | 4.6 MB |
| 2024-09-30 | [2024-09-30 - program v44.9; installers Alpha 50, Beta 50, Dev 50; tracks Beta, Alpha, Dev](releases/2024-09-30.md) | 6 | 235 KB |
| 2024-09-23 | [2024-09-23 - program v44.9; installers Alpha 49, Beta 49, Dev 49; tracks Beta, Alpha, Dev](releases/2024-09-23.md) | 7 | 4.6 MB |
| 2024-06-30 | [2024-06-30 - program v44.8; installers Alpha 48, Beta 48, Dev 48; tracks Beta, Alpha, Dev](releases/2024-06-30.md) | 10 | 4.8 MB |
| 2024-06-24 | [2024-06-24 - program v44.7; installers Alpha 47, Beta 47, Dev 47; tracks Beta, Alpha, Dev](releases/2024-06-24.md) | 7 | 4.6 MB |
| 2024-06-20 | [2024-06-20 - program v44.6; tracks Beta, Alpha, Dev](releases/2024-06-20.md) | 4 | 4.4 MB |
| 2024-06-13 | [2024-06-13 - program v44.5; installers Alpha 46, Beta 46, Dev 46; tracks Beta, Alpha, Dev](releases/2024-06-13.md) | 7 | 4.6 MB |
| 2024-04-16 | [misc](releases/misc.md) | 6 | 1.4 MB |
| 2024-03-30 | [msys2-v1-2024-03-30](releases/msys2-v1-2024-03-30.md) | 4 | 1.38 GB |
| 2024-03-30 | [2024-03-30 - program v44.4; installers Alpha 45, Beta 45, Dev 45; tracks Beta, Alpha, Dev](releases/2024-03-30.md) | 8 | 4.6 MB |
| 2023-11-06 | [reflib-v9-2023-11-06](releases/reflib-v9-2023-11-06.md) | 1 | 243.8 MB |
| 2023-10-30 | [2023-10-30 - program v44.3; installers Alpha 44, Beta 44, Dev 44; tracks Beta, Alpha, Dev](releases/2023-10-30.md) | 13 | 6.6 MB |
| 2023-02-28 | [2023-02-28 - program v44.2; tracks Beta, Alpha](releases/2023-02-28.md) | 7 | 1.9 MB |
| 2023-01-30 | [reflib-v8-2023-01-30](releases/reflib-v8-2023-01-30.md) | 1 | 242.5 MB |
| 2023-01-30 | [2023-01-30 - program v44.1; installers Alpha 43, Beta 43, Dev 43; tracks Beta, Alpha, Dev](releases/2023-01-30.md) | 8 | 2.1 MB |
| 2022-12-07 | [2022-12-07 - program v44; installers Alpha 42, Beta 42, Dev 42; tracks Dev](releases/2022-12-07.md) | 6 | 2.1 MB |
| 2022-12-03 | [2022-12-03 - program v43; installers Dev 41; tracks Dev](releases/2022-12-03.md) | 3 | 2.0 MB |
| 2022-12-02 | [cygwin64-v4-2022-12-02](releases/cygwin64-v4-2022-12-02.md) | 2 | 93.2 MB |
| 2022-11-29 | [2022-11-29 - program v42; tracks Alpha, Dev](releases/2022-11-29.md) | 5 | 5.8 MB |
| 2022-11-06 | [reflib-v7-2022-11-06](releases/reflib-v7-2022-11-06.md) | 1 | 242.5 MB |
| 2022-11-06 | [2022-11-06 - program v41; installers Alpha 40, Beta 40, Dev 40; tracks Beta, Alpha](releases/2022-11-06.md) | 8 | 2.1 MB |
| 2022-11-01 | [reflib-v6-2022-11-01](releases/reflib-v6-2022-11-01.md) | 1 | 242.5 MB |
| 2022-11-01 | [2022-11-01 - program v40; installers Alpha 39, Dev 39; tracks Dev](releases/2022-11-01.md) | 4 | 2.0 MB |
| 2022-10-11 | [tools-v5-2022-10-11](releases/tools-v5-2022-10-11.md) | 1 | 624.2 MB |
| 2022-10-11 | [2022-10-11 - program v39; installers Dev 38; tracks Dev](releases/2022-10-11.md) | 3 | 2.0 MB |
| 2022-08-23 | [2022-08-23 - program v38; installers Alpha 37, Dev 37; tracks Alpha, Dev](releases/2022-08-23.md) | 5 | 2.0 MB |
| 2022-08-17 | [2022-08-17 - program v37; installers Dev 36; tracks Dev](releases/2022-08-17.md) | 3 | 1.9 MB |
| 2022-08-06 | [2022-08-06 - program v36; tracks Dev](releases/2022-08-06.md) | 2 | 1.9 MB |
| 2022-07-31 | [2022-07-31 - program v35; installers Alpha 35, Beta 35, Dev 35; tracks Beta, Alpha, Dev](releases/2022-07-31.md) | 10 | 4.0 MB |
| 2022-07-25 | [2022-07-25 - program v34; installers Alpha 34, Beta 34, Dev 34; tracks Beta, Alpha, Dev](releases/2022-07-25.md) | 8 | 3.9 MB |
| 2022-07-25 | [reflib-v34-2022-07-25](releases/reflib-v34-2022-07-25.md) | 1 | 242.6 MB |
| 2022-07-22 | [2022-07-22 - tracks Beta, Alpha, Dev; release JSON only; packages not archived](releases/2022-07-22.md) | 3 | 4 KB |
| 2022-07-15 | [reflib-v34-2022-07-15](releases/reflib-v34-2022-07-15.md) | 1 | 242.6 MB |
| 2022-07-15 | [2022-07-15 - program v34; installers Dev 34; tracks Beta, Alpha, Dev](releases/2022-07-15.md) | 5 | 1.9 MB |
| 2022-06-29 | [cygwin64-v3-2022-06-29](releases/cygwin64-v3-2022-06-29.md) | 5 | 397.2 MB |
| 2022-06-15 | [cygwin64-v2-2022-06-15](releases/cygwin64-v2-2022-06-15.md) | 3 | 253.7 MB |
| 2022-04-10 | [reflib-v5-2022-04-10](releases/reflib-v5-2022-04-10.md) | 1 | 242.5 MB |
| 2022-03-03 | [tools-v4-2022-03-03](releases/tools-v4-2022-03-03.md) | 1 | 28.1 MB |
| 2021-07-15 | [tools-v1-2021-07-15](releases/tools-v1-2021-07-15.md) | 1 | 28.1 MB |
