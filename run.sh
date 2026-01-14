docker run --rm -it \
  -v "$PWD":/src \
  ghcr.io/crytic/echidna/echidna:latest \
  bash -lc 'solc-select install 0.8.22 >/dev/null 2>&1 || true; \
            solc-select use 0.8.22; \
            cd /src; \
            exec bash'