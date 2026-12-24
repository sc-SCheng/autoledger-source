# 自动记账 · SideStore 自建源

本仓库是「自动记账」iOS 应用的 SideStore / AltStore 源。

## 添加源

在 SideStore 的 **Sources → +** 里填：

    https://cdn.jsdelivr.net/gh/sc-SCheng/autoledger-source@main/source.json

> 用 jsDelivr 而不是 raw.githubusercontent.com：国内网络下 raw 经常超时，jsDelivr 稳定在 1 秒左右。

## 文件

- `source.json` — 源清单
- `AutoLedger-unsigned.ipa` — 安装包（未签名，由 SideStore 用你的 Apple ID 重签）

## 说明

- 应用 100% 离线运行，不联网、不上传任何数据。
- 免费 Apple 账号每周最多 10 个 App ID、同时最多 3 个 App（含 SideStore 自己）。
- 换版本时替换 IPA 并更新 `source.json` 里的 `sha256` / `size`。
