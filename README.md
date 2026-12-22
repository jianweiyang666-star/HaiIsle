# 海屿（HaiIsle）

一款纯原生 **macOS** 极简刘海栏 AI 助手状态岛，架构与 `ZhiIsle` 一致：**默认常驻 4 态极简纯白鼠标 Logo + 同款菜单栏矢量图标**，点击鼠标或状态切换时原位召唤 **小海** 专属定制手绘 Q 版彩蛋，无缝融入 Mac 刘海与屏幕顶部边缘。

## ✨ 核心特性

- **4 态极简纯白鼠标 Logo**：`静置`（低调待命）· `活跃`（琥珀发光滚轮 + 无线波纹）· `暂停`（微颤提示 + 珊瑚红心跳点）· `完工`（翠绿滚轮流光 + 双色星芒），搭配高分模板菜单栏鼠标图标。
- **小海专属 32 帧手绘彩蛋小剧场**：点击刘海栏或展开面板中的鼠标即可原位轮播 **7 组 4 帧定制动作**（慢品咖啡、思考亮灯、丝滑滑鼠微操、专注敲码、耳机听歌、伸大懒腰、打盹惊醒）；日常也会随状态智能在左框温和露脸客串。
- **全平台 AI Agent 状态监控**：支持 Antigravity、Codex、Claude Code、WorkBuddy、Cursor、千问办公、OpenCode、Cline / Roo，红/黄/绿三色红绿灯实时同步，按各模型公司官方 Logo 配色展示今日 Token 用量与预算提醒。
- **极致省电低 CPU 架构**：内置无锁高速 ASCII ISO-8601 解析、Codex/Claude 解析结果缓存、自适应分级帧率与异步 `Canvas` 渲染。
- **多端联动**：支持手机/手表推送（Bark / 钉钉 / 飞书 / 企微 / ActivitySmith / PushWard / ntfy / Webhook）与 ESP32 桌面副屏远程审批。

## 🛠 本地编译与运行

需要 macOS 14.0+ 与 Swift 5.9+（Xcode 或 Command Line Tools）：

```bash
./scripts/build_app.sh
open build/HaiIsle.app
```
