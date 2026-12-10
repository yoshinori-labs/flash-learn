# Flash Learn

Flash Learn 是面向手机的碎片化外语学习应用。V0.0.2 支持从 iPhone 主屏幕启动，也可离线学习。

## iPhone 测试

用 Safari 打开 [Flash Learn 测试站](https://yoshinori-labs.github.io/flash-learn/)，在分享菜单选择「添加到主屏幕」。若系统显示「作为网页 App 打开」选项，请将它打开。

从主屏幕图标首次联网打开，等学习页完整显示后，再断网退出并重新打开，以检查独立窗口和离线启动。学习记录保存在当前访问环境中。从 localhost 换到 HTTPS 测试站时会在新地址建立记录。

## 本地运行

使用 Node.js 24 和 pnpm 11。

```sh
pnpm install
pnpm dev
```

在电脑浏览器打开 [http://localhost:5173/](http://localhost:5173/)。

```sh
pnpm typecheck
pnpm build
pnpm preview
```

使用 [http://localhost:4173/](http://localhost:4173/) 验证生产版 PWA。开发服务器直接提供源码，离线缓存只在生产构建中注册。

## 部署与更新

GitHub Pages 使用 GitHub Actions 发布。推送到 `main` 后，工作流检查 TypeScript、构建并部署 `dist/`。构建会为整套页面资源生成带版本和校验值的离线缓存清单。新缓存完整后才启用，已打开的页面在本地保存操作完成后刷新。学习数据仍由 IndexedDB 独立保存。

## 项目结构

- `src/words.json` 保存带稳定 ID 的初始词库。
- `src/learning.ts` 实现独立于界面和存储的学习规则。
- `src/storage.ts` 使用 IndexedDB 保存已学会词汇 ID、当前分类和本轮队列。
- `src/main.tsx` 提供学习、分类和已学会页面。

记录保存在当前浏览器及访问源中。请用同一浏览器和地址打开应用以继续学习。

见 [需求说明](docs/REQUIREMENTS.md) 和 [更新记录](CHANGELOG.md)。
