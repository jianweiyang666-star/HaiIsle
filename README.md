# 海屿（HaiIsle）

一款纯原生 **macOS** 极简刘海栏 AI 助手状态岛，架构与 `ZhiIsle` 一致：**全套采用 16-bit 复古独立游戏像素画风**——默认常驻 **4 态像素无线鼠标 Logo** + 同款斜角鼠标菜单栏图标，点击鼠标或状态切换时原位召唤 **像素小海** 专属 32 帧彩蛋小剧场，无缝融入 Mac 刘海与屏幕顶部边缘。

## ✨ 核心特性

- **4 态 16-bit 像素鼠标 Logo**：`静置`（像素休眠 `zZ`）· `活跃`（琥珀发光滚轮 + 像素指针光标）· `暂停`（微颤提示 + 珊瑚红 `!` 徽章）· `完工`（翠绿像素对勾 + 暖金星芒），搭配同款斜角鼠标模板菜单栏图标。
- **像素小海 32 帧专属彩蛋小剧场**：忠实还原小海像素头像特征（深蓝黑炸毛刘海、无眼镜松弛半眯眼、深蓝灰卫衣 + 海天蓝灰长裤），点击鼠标即可原位轮播 **7 组 4 帧 16-bit 像素动作**（慢品咖啡、思考亮灯、丝滑滑鼠、像素键盘敲码、耳机听歌、伸大懒腰、打盹惊醒）。
- **全平台 AI Agent 状态监控**：支持 Antigravity、Codex、Claude Code、WorkBuddy、Cursor、千问办公、OpenCode、Cline / Roo，红/黄/绿三色红绿灯实时同步，按各模型公司官方 Logo 配色展示今日 Token 用量与预算提醒。
- **极致省电低 CPU 架构**：内置无锁高速 ASCII ISO-8601 解析、Codex/Claude 解析结果缓存、自适应分级帧率与异步 `Canvas` 渲染。
- **多端联动**：支持手机/手表推送（Bark / 钉钉 / 飞书 / 企微 / ActivitySmith / PushWard / ntfy / Webhook）与 ESP32 桌面副屏远程审批。

## 🛠 本地编译与运行

需要 macOS 14.0+ 与 Swift 5.9+（Xcode 或 Command Line Tools）：

```bash
./scripts/build_app.sh
open build/HaiIsle.app
```
