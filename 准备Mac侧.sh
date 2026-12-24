#!/bin/bash
# ============================================================
#  自动记账 · Mac 侧一键准备脚本
#  作用：在 Mac 上装好 iloader（官方首选侧载工具），并做环境自检
#  用法：双击运行，或终端执行  bash 准备Mac侧.sh
# ============================================================

set -u
cd "$(dirname "$0")"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; BLUE='\033[0;34m'; NC='\033[0m'
ok()   { printf "${GREEN}✅ %s${NC}\n" "$1"; }
warn() { printf "${YELLOW}⚠️  %s${NC}\n" "$1"; }
err()  { printf "${RED}❌ %s${NC}\n" "$1"; }
info() { printf "${BLUE}   %s${NC}\n" "$1"; }

echo ""
echo "═══════════════════════════════════════════════"
echo " 自动记账 · Mac 侧准备"
echo "═══════════════════════════════════════════════"
echo ""

# ---------- 1. iloader 是否已安装 ----------
ILOADER="/Applications/iloader.app"
if [ -d "$ILOADER" ]; then
    ok "iloader 已安装：$ILOADER"
    VER=$(defaults read "$ILOADER/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "?")
    info "版本：$VER"
else
    warn "iloader 未安装，开始下载…"
    VER="2.4.5"
    SHA="248a6aab7d4815664d893af28bd1e191dadb7a0f0d4742e36eba019cfda7da47"
    DMG="$PWD/iloader-darwin-universal.dmg"

    # 公司网络下 GitHub Release 直链会超时，优先用代理通道
    URLS=(
      "https://ghproxy.net/https://github.com/nab138/iloader/releases/download/v$VER/iloader-darwin-universal.dmg"
      "https://gh-proxy.com/https://github.com/nab138/iloader/releases/download/v$VER/iloader-darwin-universal.dmg"
      "https://github.com/nab138/iloader/releases/download/v$VER/iloader-darwin-universal.dmg"
    )
    for u in "${URLS[@]}"; do
        info "尝试：${u:0:58}…"
        curl -sSL --max-time 300 -C - -o "$DMG" "$u" && [ -f "$DMG" ] && break
    done

    if [ ! -f "$DMG" ]; then
        err "下载失败。请手动访问 https://github.com/nab138/iloader/releases 下载"
        exit 1
    fi

    ACTUAL=$(shasum -a 256 "$DMG" | cut -d' ' -f1)
    if [ "$ACTUAL" != "$SHA" ]; then
        err "SHA-256 校验失败！"
        info "期望：$SHA"
        info "实际：$ACTUAL"
        rm -f "$DMG"
        exit 1
    fi
    ok "SHA-256 校验通过（与 Homebrew 官方 cask 值一致）"

    MP=$(hdiutil attach -nobrowse -readonly "$DMG" 2>/dev/null | grep -oE "/Volumes/[^ ]+" | head -1)
    [ -z "$MP" ] && { err "挂载失败"; exit 1; }
    cp -R "$MP/iloader.app" /Applications/
    hdiutil detach "$MP" >/dev/null 2>&1
    rm -f "$DMG"
    ok "已安装到 /Applications/iloader.app"
fi

# ---------- 2. 代码签名有效性 ----------
if codesign --verify --deep --strict "$ILOADER" 2>/dev/null; then
    ok "代码签名有效（Gatekeeper 通过）"
else
    warn "代码签名校验未通过，若启动被拦：右键 → 打开 → 再点「打开」"
fi

# ---------- 3. iPhone 是否通过 USB 连上 ----------
echo ""
UDID=$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /physical/ {print $3}' | head -1)
if [ -n "$UDID" ]; then
    ok "检测到 iPhone：$UDID"
    DEVNAME=$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /physical/ {print $1}' | head -1)
    info "名称：$DEVNAME"
else
    warn "未检测到通过 USB 连接的 iPhone"
    info "请插上数据线、解锁手机，并在弹窗里点「信任」"
fi

# ---------- 4. 开发者证书 ----------
echo ""
if security find-identity -v -p codesigning 2>/dev/null | grep -q "Apple Development"; then
    ok "Apple Development 证书就绪"
    security find-identity -v -p codesigning 2>/dev/null | sed 's/^/   /'
else
    warn "没有 Apple Development 证书（不影响 iloader 路线，它自己会申请证书）"
fi

# ---------- 5. 网络可达性 ----------
echo ""
echo "── 网络自检 ──"
check_url() {
    local name="$1" url="$2"
    local code
    code=$(curl -sSL --max-time 20 -o /dev/null -w "%{http_code}" "$url" 2>/dev/null)
    if [ "$code" = "200" ]; then
        ok "$name → HTTP $code"
    else
        warn "$name → HTTP ${code:-超时}"
    fi
}
check_url "SideStore Release  " "https://github.com/SideStore/SideStore/releases/latest/download/SideStore.ipa"
check_url "source.json        " "https://github.com/sc-SCheng/autoledger-source/releases/download/v1.0/source.json"
check_url "Loopback.conf      " "https://github.com/sc-SCheng/autoledger-source/releases/download/v1.0/Loopback.conf"
check_url "jsDelivr 镜像       " "https://cdn.jsdelivr.net/gh/FrizzleM/siboot@main/ashell/install.sh"

# ---------- 6. 启动 iloader ----------
echo ""
echo "═══════════════════════════════════════════════"
echo " 接下来在 iloader 里做 4 件事："
echo "═══════════════════════════════════════════════"
cat <<'TXT'
  1. 左侧设备区选中你的 iPhone（iPhone Air / iOS 27.2.1）
  2. 用开发者账号登录：1506793276@qq.com
     （不是英区那个 2641777293@qq.com —— 那个只用于装 WireGuard/a-Shell）
     若 Anisette 报错，设置里换服务器：
        https://new.ani.sidestore.io
        https://ani3.stikstore.app
        https://ani2.stikstore.app
  3. 点「Install SideStore（稳定版）」，三步进度走完
     （下载 → 签名安装 → 自动写入 pairing file）
     全程别拔线、别锁屏
  4. 手机上：设置 › 通用 › VPN 与设备管理 › 信任你的账号
             设置 › 隐私与安全性 › 开发者模式（已开则跳过）
             打开 SideStore → 登录 → 「我的 App」点 SideStore 右侧
             的「7 DAYS」手动刷新一次

  然后在 SideStore 里添加源并装「自动记账」：
     https://github.com/sc-SCheng/autoledger-source/releases/download/v1.0/source.json

  ✅ 做完这一步，SideStore 以后每 7 天在手机上自动续签，
     不再需要电脑、不需要 Xcode。
TXT

echo ""
read -r -p "现在打开 iloader 吗？(y/N) " ans
if [ "$(echo "$ans" | tr '[:upper:]' '[:lower:]')" = "y" ]; then
    open -a "$ILOADER"
    ok "iloader 已启动"
else
    info "稍后手动打开：/Applications/iloader.app"
fi
echo ""
