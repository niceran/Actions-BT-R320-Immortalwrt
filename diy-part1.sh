#!/bin/bash
#
# diy-part1.sh — Pre-feed-update customizations
#
# This script runs BEFORE ./scripts/feeds update/install
# It modifies feeds.conf.default and other pre-build settings.

# Replace Golang source with a more reliable mirror
sed -i '/golang/d' feeds.conf.default
echo 'src-git golang https://github.com/orgx2812/golang' >> feeds.conf.default

# Vantage LuCI theme (stable release; supports OpenWrt/ImmortalWrt 24.10).
# Pinned to v1.3.0 so builds stay reproducible.
grep -q '^src-git vantage ' feeds.conf.default || \
  echo 'src-git vantage https://github.com/anothaDev/luci-theme-vantage.git;v1.3.0' >> feeds.conf.default

# NetWiz - minimalist network setup wizard (pinned to the version declared
# in its Makefile: v1.7.5). The repo root contains the luci-app-netwiz
# package directory, so it works as a normal src-git feed.
grep -q '^src-git netwiz ' feeds.conf.default || \
  echo 'src-git netwiz https://github.com/huchd0/luci-app-netwiz.git;v1.7.5' >> feeds.conf.default
