基于 HarmonyOS ArkTS 开发的数字华容道游戏，支持多阶棋盘、自适应布局和自由流转。
功能特性：
多阶难度：2x2 ~ 8x8 共 7 种棋盘，滑块快速切换
自适应界面：手机、平板、折叠屏自动适配，无需滚动
计时与步数：首次操作开始计时，实时显示步数和用时
点击反馈：数字块点击缩放动画
自由流转：支持跨设备迁移游戏状态（需登录同一华为账号）
运行环境：
DevEco Studio 5.0+
HarmonyOS SDK API 12+
设备：手机、平板、折叠屏
项目结构：
entry/src/main/ets/
├── entryability/EntryAbility.ets   # 应用入口（含流转逻辑）
└── pages/Index.ets                 # 主游戏界面
