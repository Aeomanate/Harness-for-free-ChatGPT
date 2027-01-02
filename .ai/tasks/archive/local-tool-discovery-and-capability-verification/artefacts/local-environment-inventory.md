# Local environment inventory

**Captured:** 2026-12-28  
**Environment:** Debian GNU/Linux 13.3 (trixie), x86_64  
**Scope:** Relevant tools visible to the current ChatGPT execution container. This is an observation of one session, not a promise about later sessions or hosted CI runners.

## Installed tools and version evidence

For entries other than Chromium and Playwright, the checks establish executable presence and version response. Their task-specific build, test, conversion or media operations were not smoke-tested in this session.

| Capability | Executable path | Version | Verification |
|---|---|---|---|
| Shell | `/usr/bin/bash` | Bash 5.2.37 | Version command |
| Version control | `/usr/bin/git` | Git 2.47.3 | Version command |
| Browser | `/usr/bin/chromium` | Chromium 144.0.7559.96 | Launched by Playwright; loaded a page and read its title and body |
| Browser automation | `/opt/pyvenv/bin/playwright` | Playwright 1.57.0 | Python Playwright API launched the system Chromium successfully |
| JavaScript runtime | `/opt/nvm/versions/node/v22.16.0/bin/node` | Node.js 22.16.0 | Version command |
| JavaScript package manager | `/opt/nvm/versions/node/v22.16.0/bin/npm` | npm 10.9.2 | Version command |
| Python runtime | `/opt/pyvenv/bin/python3` | Python 3.13.5 | Version command; Playwright import succeeded |
| Python test runner | `/opt/pyvenv/bin/pytest` | pytest 9.0.2 | Version command |
| JSON processing | `/usr/bin/jq` | jq 1.7 | Version command |
| Fast text search | `/usr/bin/rg` | ripgrep 14.1.1 | Version command |
| C compiler | `/usr/bin/gcc` | GCC 14.2.0 | Version command |
| C++ compiler | `/usr/bin/g++` | GCC 14.2.0 | Version command |
| C/C++ compiler | `/usr/local/swift/usr/bin/clang` | Clang 17.0.0 | Version command |
| Go | `/usr/local/go/bin/go` | Go 1.23.2 | Version command |
| Ruby | `/usr/bin/ruby` | Ruby 3.3.8 | Version command |
| Java | `/usr/bin/java` | OpenJDK 21.0.12.1 | Version command |
| Build system | `/usr/bin/cmake` | CMake 3.31.6 | Version command |
| Build tool | `/usr/bin/ninja` | Ninja 1.12.1 | Version command |
| Build tool | `/usr/bin/make` | GNU Make 4.4.1 | Version command |
| Media processing | `/usr/bin/ffmpeg` | FFmpeg 7.1.5 | Version command |
| Image processing | `/opt/imagemagick/bin/magick` | ImageMagick 7.1.2 | Version command |
| Document conversion | `/usr/bin/pandoc` | Pandoc 3.1.11.1 | Version command |
| Office documents | `/usr/bin/libreoffice` | LibreOffice 25.2.3.2 | Version command |

Additional available utilities include `curl`, `wget`, `openssl`, `perl`, `find`, `grep`, `sed`, `awk`, `tar`, `zip`, `unzip`, `gzip`, `xz`, `sha256sum` and `realpath`.

## Browser runtime evidence

The following probe used the installed Python Playwright package and explicitly selected `/usr/bin/chromium`:

```sh
python3 -c 'from playwright.sync_api import sync_playwright; p=sync_playwright().start(); b=p.chromium.launch(headless=True, executable_path="/usr/bin/chromium", args=["--no-sandbox", "--disable-dev-shm-usage"]); page=b.new_page(); page.set_content("<html><title>local-browser-probe</title><body>ok</body></html>"); print("PASS browser="+b.version+" title="+page.title()+" body="+page.locator("body").inner_text()); b.close(); p.stop()'
```

Result:

```text
PASS browser=144.0.7559.96 title=local-browser-probe body=ok
```

The Playwright CLI managed-browser listing reported a missing cache metadata path at `/home/oai/.cache/ms-playwright/.links`. The system Chromium executable remained available and the explicit Playwright launch passed. Therefore, the managed-browser cache is unavailable while system-browser automation is runtime-verified.

A direct headless Chromium CLI dump probe timed out in this container and printed D-Bus connection diagnostics. The successful Playwright launch is the positive runtime evidence for browser automation in this environment.

## Checked candidates not found

The following common executables were absent from the inspected PATH: `gh`, `google-chrome`, `firefox`, `docker`, `podman`, `dotnet`, `sqlite3` and `yq`. This is a bounded candidate check, not an exhaustive inventory of every installed package.

## Practical conclusion

Use `/usr/bin/chromium` through Playwright with an explicit executable path for browser tests in this environment. Git, Bash, Node.js, Python, pytest, compilers, build tools, document conversion and media/image utilities are also available locally. Check the current session again before relying on any of these tools in later work.
