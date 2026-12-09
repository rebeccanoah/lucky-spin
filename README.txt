Lucky Spin / 幸运转盘

在 Godot 4 项目管理器导入 project.godot，等素材导入后按 F5。
标题页可以切换中文和英文。箭头键选奖，Enter 确认，也可以点屏幕按钮。
Import project.godot in Godot 4 and press F5. Choose English or 中文 on the title screen.
Use the arrow keys to select a prize and Enter to confirm, or use the console buttons.

以下背景可用 PNG、JPG 或 WebP，建议 1920×1080，文件放到 backgrounds/。
Optional backgrounds in backgrounds/ (PNG, JPG or WebP, ideally 1920×1080):
title.png, street.jpg, street-day1.png, street-day2.png, street-day3.png, wheel.jpg
标题页、街角和转盘页各自读取对应背景。第一天街角只作为开场背景。

当前文件是 Godot 源工程。发布用可执行文件需要在 Godot 中导出。

街角默认使用 backgrounds/street.jpg，可用每日背景覆盖。深夜节目图为 backgrounds/late-night.webp，按 16:9 居中裁切铺满。
The street uses backgrounds/street.jpg by default, with optional day-specific overrides. The late-night background is center-cropped to fill 16:9.
