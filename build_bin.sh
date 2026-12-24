#!/bin/bash

mkdir -p ./build
rm -rf ./build/
#mkdir -p ./dist/bin
#rm -rf ./dist/bin

BUILD_DIST_DIR=${BUILD_DIST_DIR:-./dist/bin}
mkdir -p "$BUILD_DIST_DIR"

uv run pyinstaller --clean --onefile --distpath $BUILD_DIST_DIR --workpath ./build --specpath ./build \
  --name arcon-cli \
  ./src/cli.py

uv run pyinstaller --clean --onefile --distpath $BUILD_DIST_DIR --workpath ./build --specpath ./build \
  --name arcon-srv \
  --copy-metadata fastmcp \
  --collect-submodules arcon.inventory.item \
  --collect-data arcon.inventory.item \
  --collect-submodules arcon.plugin.apps.inventory \
  --collect-data arcon.plugin.apps.inventory \
  --collect-submodules arcon.plugin.containers.inventory \
  --collect-data arcon.plugin.containers.inventory \
  ./src/server.py

uv run pyinstaller --clean --onefile --distpath $BUILD_DIST_DIR --workpath ./build --specpath ./build \
  --name arcon-mcp \
  --copy-metadata fastmcp \
  ./src/mcp_server.py
